-- The own position on the instance map (F-290, UI/DungeonMapPlayer.lua) with a simulated ns.PosTrack: who wants it and
-- when; the point in class colour with its circle and wedge, gliding, pale; the switches, the question of the first
-- time; following and its end; the floor; the status line and the next boss; nothing asked for with the setting off.
local V, M, R, T = NS.DungeonMapView, NS.DungeonMapPlayer, NS.Runs, NS.Theme
local S = T.DMAP
local function near(a, b, eps) return math.abs(a - b) < (eps or 1e-6) end

local keep = { data = NS.Data("DUNGEON_MAPS"), killed = R.Killed }
local thanes
for _, e in ipairs(NS.DUNGEON_FACTS.list) do if e.key == "thanes" then thanes = e end end
thanes.maps, thanes.enc = nil, { 11, 12, 13, 14 }
-- two floors beside each other in the world, 2 pixels a yard; boss 1 has no spot, 2 on the first, 3 on the second
NS.DUNGEON_MAPS = {
    [3065] = {
        f = { { "Halle", 400, 200, "500:0:0:400:200:0", 2, 100, 200, -5, 5 }, { "Tiefe", 400, 200, "501:0:0:400:200:0", 2, 100, 200, 20, 30 } },
        b = { { 1, 50, 50, "thanes", 2 }, { 2, 50, 50, "thanes", 3 } },
        e = { 1, 10, 10 },
    },
    [389] = { f = { { "", 400, 200, "502:0:0:400:200:0" } } },
}
local KILLED = { [1] = true }
R.Killed = function(k, i) return k == "thanes" and KILLED[i] == true end

-- the fake: state, place and who asked
local P = { wants = {}, calls = 0, st = "acquire" }
NS.PosTrack = P
function P.Supported() return not P.missing end
function P.Want(owner, on) P.wants[owner] = on P.calls = P.calls + 1 end
function P.State() return P.st, P.why end
function P.Fix() return P.fix end
local function solve(x, y, z, more)
    P.st, P.why = "track", nil
    P.fix = { x = x, y = y, z = z or 0, inst = 3065, r = 3, live = true }
    for k, v in pairs(more or {}) do P.fix[k] = v end
    STUB.clock = (STUB.clock or 0) + 1
    NS.Fire("POS_FIX", P.fix)
end
local function state(st, why) P.st, P.why = st, why NS.Fire("POS_STATE", st, why) end

STUB.class = "PRIEST"
local function enter(name, kind, id)
    STUB.instance = { name = name, type = kind, id = id }
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD")
end
enter("Halle der Thane", "party", 3065)
local function view(owner, opts)
    local v = V.New(UIParent, opts)
    v:Show()
    v.clip.GetWidth, v.clip.GetHeight = function() return 400 end, function() return 200 end
    return v, M.Attach(v, owner, v)
end
local v, a = view("journal", { bar = true, chips = true })
local switched = 0
a.OnSwitches = function() switched = switched + 1 end
V.Show(v, "thanes", 1)

---------------------------------------------------------------------------
-- off by default: the switch is offered, nothing wanted, the view's own hint
---------------------------------------------------------------------------
assert(NS.Get("dungeonmap.live") == false and not a.on and not P.wants.journal and not a.ticker:IsShown())
assert(a.live:IsShown() and not a.live.on and not a.follow:IsShown() and switched >= 1)
assert(v.status == nil and M.StatusOf(a) == nil)

-- the first time it asks; no: stays off, yes: on and never asked again
a.live:Click()
assert(AmisiaConfirmFrame:IsShown() and AmisiaConfirmFrame.text:GetText():find("verfolgte Ziel", 1, true))
AmisiaConfirmFrame.cancel:Click()
assert(not NS.Get("dungeonmap.live") and not NS.DungeonMapWindow.State().asked)
a.live:Click()
AmisiaConfirmFrame.ok:Click()
assert(NS.Get("dungeonmap.live") and NS.DungeonMapWindow.State().asked and P.wants.journal == true and a.ticker:IsShown())
a.live:Click()
assert(not NS.Get("dungeonmap.live") and P.wants.journal == false and not a.ticker:IsShown())
a.live:Click()
assert(NS.Get("dungeonmap.live") and not AmisiaConfirmFrame:IsShown(), "asked once")
assert(a.live.on and a.follow:IsShown() and a.follow.on and not v.follow, "follow is wished, nothing to follow yet")
assert(v.hint:GetText() == "Suche Position ...")

---------------------------------------------------------------------------
-- the point: world (fx - py/s, fy - px/s) -> pixels, the circle, the wedge, the colour
---------------------------------------------------------------------------
solve(50, 150, 0, { yaw = 0.5 })
assert(a.floor == 1 and v.follow)
M.Tick(a, 0.016)
assert(v.player and near(v.player.x, 100) and near(v.player.y, 100) and near(v.player.r, 6) and near(v.player.turn, 0.5))
local c = RAID_CLASS_COLORS.PRIEST
assert(v.me.dot.vertexColor[1] == c.r and v.me.wedge:IsShown() and v.me:GetAlpha() == 1)
-- gliding: not at once there, soon enough; a jump is taken at once
solve(50, 146, 0, { hx = 0, hy = -1 })
M.Tick(a, S.GLIDE / 4)
assert(v.player.x > 100.5 and v.player.x < 107, "on the way: " .. v.player.x)
for _ = 1, 60 do M.Tick(a, 0.016) end
assert(near(v.player.x, 108, 0.1) and near(v.player.turn, -math.pi / 2, 0.05), "arrived, the wedge the way walked")
local drawn = 0
local set = V.SetPlayer
V.SetPlayer = function(...) drawn = drawn + 1 return set(...) end
for _ = 1, 10 do M.Tick(a, 0.016) end
assert(drawn == 0, "standing still draws nothing")
V.SetPlayer = set
solve(50, 60)
M.Tick(a, 0.016)
assert(near(v.player.x, 280) and v.player.turn == nil, "a teleport at once; no direction, no wedge")
-- the tooltip, pale
local tip
local addLine = GameTooltip.AddLine
GameTooltip.AddLine = function(_, t) tip = t end
v.me.scripts.OnEnter(v.me)
assert(tip == "Deine Position (auf etwa 3 m)", tip)
P.fix.live, P.fix.yaw = false, 1
state("lost")
M.Tick(a, 0.016)
assert(v.me:GetAlpha() == S.PALE and not v.me.wedge:IsShown() and v.hint:GetText() == "Suche Position ...")
v.me.scripts.OnEnter(v.me)
assert(tip == "Letzte bekannte Position", tip)
GameTooltip.AddLine = addLine

---------------------------------------------------------------------------
-- the status line
---------------------------------------------------------------------------
for _, s in ipairs({ { "combat", nil, "Im Kampf pausiert" }, { "paused", "map", "Pausiert, solange die Weltkarte offen ist" },
    { "yield", "busy", "Ein anderes Addon nutzt die Verfolgung" }, { "yield", "choice", "Suche Position ..." },
    { "closed", "secret", "Das Spiel zeigt deine Position hier nicht." } }) do
    state(s[1], s[2])
    assert(v.hint:GetText() == s[3], s[1] .. ": " .. tostring(v.hint:GetText()))
end
-- 40 yards east of boss 2 (pixel 200, 100 = west 100): the bar's next boss with the way
solve(50, 60)
local name2, name3 = thanes.order[2], thanes.order[3]
assert(v.hint:GetText() == "Nächster Boss: " .. name2 .. " · 40 m", v.hint:GetText())
assert(NS.DungeonBar.Bosses("thanes")[2].next and V.NextBoss("thanes").i == 2)
-- strictly in order: boss 1 alive has no spot, so only its name
KILLED = {}
solve(50, 60)
assert(v.hint:GetText() == "Nächster Boss: " .. thanes.order[1])
KILLED = { true, true }
solve(50, 60)
assert(v.hint:GetText() == "Nächster Boss: " .. name3 .. " · andere Ebene")
NS.Set("dungeonmap.next", false)
assert(v.hint:GetText() == "Position: an")
NS.Set("dungeonmap.next", true)
KILLED = { true, true, true, true }
solve(50, 60)
assert(v.hint:GetText() == "Position: an", "all killed")

---------------------------------------------------------------------------
-- following: the floor by itself (after PosFloor's three in a row), ended by an arrow, back by the switch
---------------------------------------------------------------------------
solve(50, 60, 25) solve(50, 60, 25)
assert(v.floor == 1)
solve(50, 60, 25)
assert(a.floor == 2 and v.floor == 2 and v.follow, "with the player to the other floor")
M.Tick(a, 0.016)
assert(v.me:IsShown())
v.zoom = 4
V.Layout(v)
M.Tick(a, 0.016) a.again = true M.Tick(a, 0.016)
assert(near(v.ox + 280 * v.scale, 200, 1) and near(v.oy + 100 * v.scale, 100, 1), "centred: " .. v.ox)
v.prev:Click()
assert(v.floor == 1 and not v.follow and not a.wish and not a.follow.on and NS.Get("dungeonmap.follow"), "an arrow ends it")
M.Tick(a, 0.016)
assert(not v.me:IsShown() and v.hint:GetText() == "Du bist auf Ebene 2", "no point on a floor not stood on")
solve(50, 60, 25)
assert(v.floor == 1, "it stays where the player looks")
a.follow:Click()
assert(v.floor == 2 and v.follow and a.follow.on)
a.follow:Click()
assert(not v.follow and NS.Get("dungeonmap.follow") == false)
NS.Set("dungeonmap.follow", true)
assert(v.follow and a.follow.on, "the setting too")

---------------------------------------------------------------------------
-- two views: each its own point; an owner wants while one of its views is in sight
---------------------------------------------------------------------------
local m, b = view("mini", { bar = true, small = true })
V.Show(m, "thanes", 1)
assert(P.wants.mini and m.floor == 2 and b.floor == 2, "the place known already counts at once")
local j2, c2 = view("journal", { bar = true })
V.Show(j2, "thanes")
j2:Hide()
assert(P.wants.journal == true, "the other page's map is still in sight")
v:Hide()
assert(P.wants.journal == true, "a page's refresh hides and shows its parts: a frame later it counts")
v:Show()
STUB.tick(0.01)
assert(P.wants.journal == true)
v:Hide()
STUB.tick(0.01)
assert(P.wants.journal == false and P.wants.mini == true and not a.ticker:IsShown() and not c2.on)
v:Show()
assert(P.wants.journal == true)
j2.key = nil

-- another dungeon on the map: nothing wanted, no point, the switch as its map allows
V.Show(v, "rfc")
assert(not a.on and P.wants.journal == false and not v.me:IsShown() and not v.follow and a.wish and v.status == nil)
assert(not a.live:IsShown() and not a.follow:IsShown(), "a map without its place in the world: no switch")
enter("Der Flammenschlund", "party", 389)
V.Show(v, "rfc")
assert(not a.on and v.hint:GetText() == "Für diese Karte kennt Amisia keine Koordinaten.")
assert(P.wants.mini == false, "outside of the instance the small map shows")
-- a client without the functions
enter("Halle der Thane", "party", 3065)
V.Show(v, "thanes")
assert(a.on and a.live:IsShown())
P.missing = true
M.Refresh()
assert(not a.on and not a.live:IsShown() and v.status == nil)
P.missing = nil

NS.DUNGEON_MAPS, R.Killed = keep.data, keep.killed
print("dungeon map player ok")
