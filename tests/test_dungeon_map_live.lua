-- The own position end to end (F-290, F-291): the pages, the small window, DungeonMapPlayer, PosFloor and the real
-- PosTrack and PosSolve with the simulated camera. The point stands at the simulated place in pixels of its floor; every
-- way to leave the map gives the player's quest back.
local sim = dofile(ADDON_DIR .. "/../tests/pos_sim.lua")
local P, V, M, MW, PF, K = NS.PosTrack, NS.DungeonMapView, NS.DungeonMapPlayer, NS.DungeonMapWindow, NS.PosFloor, NS.Theme.POS
local ms = 0
NS.PosSolve.clock = function() ms = ms + 0.08 return ms end
local nodes = {}
for id, text in pairs(NS.Data("NAV_ANCHORS")) do
    local x, y, z = text:match("^([^:]+):([^:]+):([^:]+)")
    nodes[id] = { id = id, xw = tonumber(x), yw = tonumber(y), zw = tonumber(z) }
end
local T = STUB.navigation({ nodes = nodes, screen = sim.Screen })
STUB.faction = "Horde"
STUB.waypoint.superTracked = false
STUB.questsActive[77], STUB.questWatched[77] = true, true
local OUT = { name = "Durotar", type = "none", id = 1 }
local function enter(inst, kind)
    STUB.instance = OUT
    STUB.fire("PLAYER_LEAVING_WORLD")
    if inst then STUB.instance = { name = "x", type = kind or "party", id = inst } end
    STUB.fire("PLAYER_ENTERING_WORLD", false, false)
end
-- the client's IsVisible looks at the parents, and a hidden parent runs OnHide of what was in sight; the stub does neither
local views = {}
local function visible(f)
    while f and f ~= UIParent do
        if f.vis == false then return false end   -- nil: never hidden, as the client shows a new frame
        f = f.parent
    end
    return true
end
local function real(v)
    views[#views + 1] = v
    v.IsVisible = visible
end
local function change(fn)
    local was = {}
    for i, v in ipairs(views) do was[i] = v:IsVisible() end
    fn()
    for i, v in ipairs(views) do
        local now = v:IsVisible()
        if now ~= was[i] then v.scripts[now and "OnShow" or "OnHide"](v) end
    end
    STUB.tick(0.01)
end
local function frames(seconds)
    for _ = 1, seconds * 60 do
        STUB.frame(1 / 60, P.frame)
        for _, v in ipairs(views) do
            local a = M.Of(v)
            if v:IsVisible() and a.ticker:IsShown() then a.ticker.scripts.OnUpdate(a.ticker, 1 / 60) end
        end
    end
end
local function untilTrack()
    local t = STUB.clock
    while P.State() ~= "track" do
        if STUB.clock - t >= 5 then error("no place, but " .. P.State() .. " " .. tostring(select(2, P.State())), 2) end
        frames(1 / 60)
    end
    frames(1)
end
-- our flight master is gone, the quest leads, nothing runs
local function back(what)
    assert(not T.pin and T.quest == 77 and T.order[#T.order] == 0, what .. ": the quest is back")
    assert(not P.frame:IsShown() and AmisiaDB.posState == nil and STUB.arrow[2] == 1, what .. ": nothing runs")
    for _, v in ipairs(views) do assert(not v:IsVisible() or not M.Of(v).ticker:IsShown(), what .. ": no ticker") end
end
-- the point on view v lies within yards of the camera's player on floor i
local function at(v, i, most, what)
    local fl = v.tileMap.floors[i]
    local x, y = PF.ToFloor(fl, STUB.cam.x, STUB.cam.y)
    assert(v.player and v.floor == i and v.me:IsShown(), what .. ": a point on floor " .. i)
    local d = math.sqrt((v.player.x - x) ^ 2 + (v.player.y - y) ^ 2) / fl.s
    assert(d < most, what .. ": " .. d .. " yards off")
end

-- Ragefire Chasm: the page, the switch, the question, the point
enter(389)
STUB.cam = sim.Camera({ x = 0.8, y = -8.2, z = -15, yaw = 2.5, pitch = 0.5, zoom = 15, noise = 0.2, seed = 3 })
C_SuperTrack.SetSuperTrackedQuestID(77)
T.calls = {}
NS.ShowDungeon("rfc", "map")
local main, page = AmisiaFrame, NS.PageFrame("dungeons").mapView
real(page)
M.Refresh()
frames(1)
assert(#T.calls == 0 and not P.frame:IsShown(), "off: nothing of the client is touched")
local a = M.Of(page)
assert(a.live:IsShown() and not a.follow:IsShown())
a.live:Click()
assert(AmisiaConfirmFrame:IsShown() and #T.calls == 0)
AmisiaConfirmFrame.cancel:Click()
assert(not NS.Get("dungeonmap.live") and P.State() == "off")
a.live:Click()
AmisiaConfirmFrame.ok:Click()
assert(NS.Get("dungeonmap.live") == true and P.State() == "acquire" and page.hint:GetText() == "Suche Position ...")
untilTrack()
at(page, 1, 4, "the page")
assert(page.hint:GetText():find("Nächster Boss", 1, true), page.hint:GetText())

-- both viewers; the last one gives back
change(function() MW.Show() end)
real(AmisiaDungeonMap.map)
M.Refresh()
local small = AmisiaDungeonMap.map
frames(0.5)
at(small, 1, 4, "the small map")
at(page, 1, 4, "the page beside it")
change(function() main:Hide() end)
frames(0.2)
assert(P.State() == "track" and T.pin, "the small map still looks")
change(MW.Hide)
back("both closed")

-- every way to leave the page's map
local function reopen()
    change(function() NS.ShowDungeon("rfc", "map") end)
    untilTrack()
    assert(T.pin)
end
reopen()
NS.Refresh()
frames(0.5)
assert(P.State() == "track", "a refresh of the page goes on measuring")
at(page, 1, 4, "after a refresh")
change(function() NS.ShowDungeon("rfc", "bosses") end)
back("another part")
reopen()
change(function() NS.ShowPage("overview") end)
back("another page")
reopen()
change(function() main:Hide() end)
back("the window closed")
reopen()
change(function() NS.ShowDungeon("deadmines", "map") end)
back("another dungeon's map")
assert(not page.player and page.hint:GetText() ~= "Suche Position ...")
reopen()
NS.Set("dungeonmap.live", false)
back("switched off")
NS.Set("dungeonmap.live", true)
untilTrack()
enter(nil)
back("left the instance")
assert(not page.player and P.Fix() == nil)

-- closed in a fight, opened again, closed: nothing is called until it ends, then the quest is back
enter(389)
untilTrack()
STUB.combat = true
STUB.fire("PLAYER_REGEN_DISABLED")
local calls = #T.calls
frames(0.5)
assert(page.hint:GetText() == "Im Kampf pausiert" and page.me:IsShown() and page.me:GetAlpha() == NS.Theme.DMAP.PALE)
NS.Refresh()
change(function() main:Hide() end)
change(function() NS.ShowDungeon("rfc", "map") end)
change(function() main:Hide() end)
frames(1)
assert(#T.calls == calls and T.hot == 0 and T.pin, "no call in the fight")
STUB.combat = nil
STUB.fire("PLAYER_REGEN_ENABLED")
frames(2)
back("closed in the fight")

-- Gnomeregan: from the upper floor to the lower one; the map follows, the point stands right on both
enter(90)
STUB.cam = sim.Camera({ x = -332, y = -2, z = -150, yaw = 1, pitch = 0.5, zoom = 10, noise = 0.2, seed = 4 })
change(function() NS.ShowDungeon("gnomer", "map") end)
untilTrack()
at(page, 1, 5, "Gnomeregan")
local tm, spot = page.tileMap, nil
for _, s in ipairs(tm.spots) do if s.floor == 2 then spot = s end end
local two = tm.floors[2]
local x, y = PF.ToWorld(two, spot.x / 100 * two.w, spot.y / 100 * two.h)
STUB.cam.x, STUB.cam.y, STUB.cam.z = x, y, -100
P._reset()
M.Refresh()
P.Want("journal", true)
untilTrack()
at(page, 2, 5, "Gnomeregan's other floor")

-- the game's drawn maps tell a floor by its bosses and ways (F-321): where one floor has some near and the other not, it is
-- that one, also against the floor shown, but not for a moment only
do
    local drawn = V.TileMap("gnomer")
    local s = drawn.spots[#drawn.spots]
    local fl = drawn.floors[s.floor]
    local wx, wy = PF.ToWorld(fl, s.x / 100 * fl.w, s.y / 100 * fl.h)
    local memo, i = {}, nil
    for n = 1, 3 do
        i = PF.Pick(drawn, wx, wy, nil, 1, memo)
        assert((i == s.floor) == (n == 3), "the third time in a row")
    end
end

-- two floors over each other whose heights nobody knows (the tiles of Shadowfang Keep): the map asks until one is chosen
enter(33)
NS.Set("dungeonmap.style", "game")
local keep, where = V.TileMap("sfk"), nil
for _, s in ipairs(keep.spots) do
    local fl = keep.floors[s.floor]
    local wx, wy = PF.ToWorld(fl, s.x / 100 * fl.w, s.y / 100 * fl.h)
    local i, cands, unsure = PF.Pick(keep, wx, wy, 80, nil, {})
    if not where and #cands == 2 then
        assert(unsure and i == cands[1])
        where = { x = wx, y = wy, first = i, other = cands[2] }
    end
end
STUB.cam = sim.Camera({ x = where.x, y = where.y, z = 80, yaw = 3, pitch = 0.5, zoom = 10, noise = 0.1, seed = 4 })
change(function() NS.ShowDungeon("sfk", "map") end)
untilTrack()
local function asks() return page.hint:GetText():find("Wähle deine mit den Pfeilen", 1, true) ~= nil end
assert(asks(), page.hint:GetText())
while page.floor ~= where.other do page[page.floor < where.other and "next" or "prev"]:Click() end
frames(1)
assert(not asks(), page.hint:GetText())
at(page, where.other, 5, "the floor the player chose")

NS.Set("dungeonmap.style", "drawn")
-- the Scarlet Monastery's wings share a map: the next boss only of the one stood in
enter(189)
STUB.cam = sim.Camera({ x = 1688.99, y = 1053.48, z = 18.7, yaw = 3, pitch = 0.5, zoom = 10, noise = 0.2, seed = 4 })
local bar = NS.DungeonBar.Here
NS.DungeonBar.Here = function() return "smgy", true, { "smgy", "smlib", "smarm", "smcath" } end
change(function() NS.ShowDungeon("smgy", "map") end)
untilTrack()
at(page, 1, 5, "the graveyard")
assert(page.hint:GetText():find("Nächster Boss", 1, true))
change(function() NS.ShowDungeon("smlib", "map") end)
frames(1)
assert(P.State() == "track" and not page.hint:GetText():find("Nächster Boss", 1, true), page.hint:GetText())
NS.DungeonBar.Here = bar

-- the self-test beside an open map when the client logs out: the quest stays the followed one
enter(389)
STUB.cam = sim.Camera({ x = 0.8, y = -8.2, z = -15, yaw = 2.5, pitch = 0.5, zoom = 15, noise = 0.2, seed = 3 })
change(function() NS.ShowDungeon("rfc", "map") end)
untilTrack()
assert(NS.PosDiag.Start())
frames(1)
STUB.fire("PLAYER_LOGOUT")
assert(not T.pin and T.quest == 77 and AmisiaDB.posState == nil, "logged out in the middle of the test")
change(function() main:Hide() end)
enter(nil)
