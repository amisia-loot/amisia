-- Gear/PosTrack.lua (F-290, D-218): the own position in an instance, with the simulated camera (tests/pos_sim.lua) and
-- the stub's super tracking and navigation marker (STUB.navigation). The states; the player's followed target lent and
-- given back; another choice; no call in combat; what closes the feature; /reload; and a walk through Ragefire Chasm
-- frame by frame, with the camera level and steep, still and turning, one and two frames behind.
local sim = dofile(ADDON_DIR .. "/../tests/pos_sim.lua")
local P, K = NS.PosTrack, NS.Theme.POS
local TAXI = 2
local nodes = {}
for id, text in pairs(NS.Data("NAV_ANCHORS")) do
    local x, y, z = text:match("^([^:]+):([^:]+):([^:]+)")
    nodes[id] = { id = id, xw = tonumber(x), yw = tonumber(y), zw = tonumber(z) }
end
-- the solver's clock: every look at it is 0.08 ms later, so a search takes several frames as in the game
local ms = 0
NS.PosSolve.clock = function() ms = ms + 0.08 return ms end

local RFC = { name = "Ragefireabgrund", type = "party", id = 389 }
local OUT = { name = "Orgrimmar", type = "none", id = 1 }
local T, cam, states, events

-- A fresh login standing at the entrance of Ragefire Chasm, camera at pitch degrees down; nobody looks yet.
local function fresh(o)
    o = o or {}
    STUB.combat, STUB.moving, STUB.dead, STUB.secretNav, STUB.restricted, STUB.chatLock = nil, nil, nil, nil, nil, nil
    STUB.instance, STUB.faction = RFC, "Horde"
    STUB.nav.valid = true
    WorldMapFrame:Hide()
    GameTooltip:Hide()
    STUB.waypoint.superTracked, STUB.waypoint.point = false, nil
    STUB.cam = nil
    T = STUB.navigation({ nodes = nodes, screen = sim.Screen, delay = o.delay or 1 })
    P.OnEvent = nil
    AmisiaDB.settings.dungeonmap = { live = o.live ~= false }
    P._reset()
    AmisiaDB.posState = nil
    T.calls, T.reads = {}, 0
    cam = sim.Camera({ x = 0.8, y = -8.2, z = -15, yaw = o.yaw or 2.5, pitch = math.rad(o.pitch or 20), zoom = o.zoom or 15,
        noise = o.noise or 0.2, seed = o.seed or 5 })
    STUB.cam = cam
    states, events = {}, {}
    P.OnEvent = function(_, word, a, b)
        events[word] = (events[word] or 0) + 1
        if word == "state" then states[#states + 1] = a .. (b and ":" .. b or "") end
    end
end
local function frames(seconds, fps)
    for _ = 1, math.floor(seconds * (fps or 60) + 0.5) do STUB.frame(1 / (fps or 60), P.frame) end
end
-- frames until the state is st; the seconds it took
local function untilState(st, most)
    local t = STUB.clock
    while P.State() ~= st do
        assert(STUB.clock - t < (most or 5), ("%s not reached in %s s, but %s %s"):format(st, most or 5, tostring(P.State()),
            table.concat(states, " ")))
        STUB.frame(1 / 60, P.frame)
    end
    return STUB.clock - t
end
local function off() -- the place told against the true one
    local f = P.Fix()
    return math.sqrt((f.x - cam.x) ^ 2 + (f.y - cam.y) ^ 2)
end
local function changes() return #T.calls end
local function pinned() return T.pin and T.pin[1] == TAXI and T.pin[2] or nil end
local function top() return T.order[#T.order] end
local function track(st, ...) C_SuperTrack[st](...) end   -- the player (or another addon) chooses

---------------------------------------------------------------------------
-- From the first look to the place, at rest and back
---------------------------------------------------------------------------
assert(P.Supported() == false, "the stub's client without the functions: not supported")
assert(select(2, P.Supported()) == "api")
fresh()
assert(P.Supported() == true)
assert(P.State() == "idle" and not P.frame:IsShown(), "nobody looks: no frame runs")
assert(P.Want("stranger", true) == nil and P.State() == "idle", "an unknown viewer counts for nothing")
frames(1)
assert(changes() == 0 and T.reads == 0, "and nothing of the client is touched")
P.Want("journal", true)
assert(P.State() == "acquire" and P.frame:IsShown() and P.Fix() == nil)
assert(STUB.arrow[1] == 0 and STUB.arrow[2] == 0, "the client's arrow is hidden")
local took = untilState("track", 2)
assert(off() < 4 and P.Fix().live and P.Fix().inst == 389 and P.Fix().r >= 1, "the place, after " .. took)
assert(P.Counts().solves >= 1 and P.Session().inst == 389 and P.Geo().h == K.REF_H)
-- at most one switch per 1/30 s
assert(T.sets <= took * 30 + 2, T.sets .. " switches in " .. took)
frames(2)
assert(P.Session().rest, "standing with a good place: rest")
assert(off() < 1.5 and math.abs(NS.PosSolve.Wrap(P.Fix().yaw - cam.yaw)) < 0.02, "place and direction " .. off())
local n, fixes = changes(), 0
NS.Listen("POS_FIX", function(f) fixes = fixes + 1 assert(f.live and f.x) end)
frames(3)
assert(changes() == n and P.State() == "track" and fixes >= 10, "at rest no call changes the tracking, the place stays fresh")
-- the camera turns while the player stands: measured again, the place stays
for _ = 1, 30 do cam.yaw = cam.yaw + 0.03 STUB.frame(1 / 60, P.frame) end
assert(changes() > n, "awake")
frames(5)
assert(P.State() == "track" and off() < 2 and P.Session().rest, "the place after a turn of the camera " .. off())
assert(math.abs(NS.PosSolve.Wrap(P.Fix().yaw - cam.yaw)) < 0.02, "and its direction")
-- the last viewer closes
P.Want("mini", true)
P.Want("journal", false)
assert(P.State() == "track", "one viewer is left")
P.Want("mini", false)
assert(P.State() == "idle" and not P.frame:IsShown() and not pinned() and AmisiaDB.posState == nil, "all closed")
assert(STUB.arrow[1] == 0.6 and STUB.arrow[2] == 1, "the arrow is back")
assert(P.Fix() and not P.Fix().live, "the last place, no longer live")
assert(table.concat(states, " ") == "acquire track idle", table.concat(states, " "))

-- the setting off: no call at all; only the self-test runs without it
fresh({ live = false })
P.Want("journal", true)
frames(2)
assert(P.State() == "off" and select(2, P.State()) == "setting" and changes() == 0 and T.reads == 0 and not P.frame:IsShown())
P.Want("test", true)
untilState("track")
P.Want("test", false)
assert(P.State() == "off" and not pinned() and P.Fix() == nil)
-- switched on and off while the map is open
AmisiaDB.settings.dungeonmap.live = true
NS.Fire("SETTING", "dungeonmap.live", true)
assert(P.State() == "acquire")
AmisiaDB.settings.dungeonmap.live = false
NS.Fire("SETTING", "dungeonmap.live", false)
assert(P.State() == "off" and not pinned())

---------------------------------------------------------------------------
-- The player's followed target
---------------------------------------------------------------------------
local function give(setup, check, what)
    fresh()
    setup()
    T.calls = {}
    local lead = top()
    P.Want("journal", true)
    untilState("track")
    assert(pinned() and AmisiaDB.posState.borrowed == pinned() and AmisiaDB.posState.v == 1, what)
    P.Want("journal", false)
    assert(not pinned() or what == "flight master", what .. ": our flight master is gone")
    assert(top() == lead, what .. " leads again")
    check()
    assert(P.Counts().returned == 1 and AmisiaDB.posState == nil)
end
STUB.questsActive[77], STUB.questsActive[78] = true, true
local function quest() STUB.questWatched[77] = true track("SetSuperTrackedQuestID", 77) end
local function waypoint()
    STUB.waypoint.point = { uiMapID = 1, position = { x = 0.5, y = 0.5 } }
    track("SetSuperTrackedUserWaypoint", true)
end
give(quest, function() assert(T.quest == 77) end, "quest")
give(waypoint, function() assert(STUB.waypoint.superTracked) end, "waypoint")
give(function() track("SetSuperTrackedMapPin", 0, 1234) end, function() assert(T.pin[1] == 0 and T.pin[2] == 1234) end, "area pin")
give(function() track("SetSuperTrackedMapPin", TAXI, 23) end, function() assert(T.pin[2] == 23) end, "flight master")
give(function() track("SetSuperTrackedContent", 3, 99) end, function() assert(T.content[2] == 99) end, "content")
give(function() track("SetSuperTrackedVignette", "Vignette-1") end, function() assert(T.vignette == "Vignette-1") end, "vignette")
-- several at once: the one that led leads again
give(function() quest() waypoint() end, function() assert(T.quest == 77 and STUB.waypoint.superTracked) end, "waypoint over quest")
give(function() waypoint() quest() end, function() assert(T.quest == 77 and STUB.waypoint.superTracked) end, "quest over waypoint")
give(function() end, function() assert(not T.quest and not STUB.waypoint.superTracked) end, "nothing")

-- Note and GiveBack on their own: everything gone meanwhile comes back in the order of the client, the leading last
fresh()
quest() waypoint() track("SetSuperTrackedVignette", "Vignette-2") track("SetSuperTrackedUserWaypoint", true)
local saved = P.Note()
assert(saved.kind == 1 and saved.quest == 77 and saved.waypoint and saved.vignette == "Vignette-2" and not saved.pinID)
track("ClearAllSuperTracked")
T.calls = {}
assert(P.GiveBack(saved))
assert(T.calls[#T.calls].fn == "SetSuperTrackedUserWaypoint" and #T.calls == 3 and top() == 1, "the leading one last")
-- a secret among them: no note
STUB.secret[77] = true
assert(P.Note() == nil, "a secret target is never noted")
STUB.secret[77] = nil

-- what the client does itself: a quest turned in, let go or left the log is not followed again, a new one is
local function upkeep(act, want, what, start)
    fresh()
    if start ~= false then quest() end
    P.Want("journal", true)
    untilState("track")
    act()
    P.Want("journal", false)
    assert(T.quest == want, what .. ": " .. tostring(T.quest))
    assert(want or top() == nil, what)
end
upkeep(function() STUB.fire("QUEST_TURNED_IN", 77) end, nil, "turned in")
upkeep(function() STUB.fire("QUEST_WATCH_LIST_CHANGED", 77, false) end, nil, "no longer watched")
upkeep(function() STUB.questWatched[77] = nil end, nil, "no longer watched, without the event")
upkeep(function() STUB.questsActive[77] = nil end, nil, "left the log")
STUB.questsActive[77] = true
upkeep(function() STUB.fire("QUEST_ACCEPTED", 78) end, 77, "a new quest beside a followed one")
upkeep(function() STUB.fire("QUEST_ACCEPTED", 78) end, 78, "a new quest and nothing followed", false)

-- a client where a map pin never leads: the others stand back while it is measured, and come back
fresh()
T.outrank = true
quest()
P.Want("journal", true)
untilState("track", 4)
assert(events.outranked == 1)
P.Want("journal", false)
assert(T.quest == 77 and not pinned() and top() == 0)

---------------------------------------------------------------------------
-- Somebody else chooses
---------------------------------------------------------------------------
for what, choose in pairs({ quest = quest, waypoint = waypoint, pin = function() track("SetSuperTrackedMapPin", 0, 55) end,
    ["other flight master"] = function() track("SetSuperTrackedMapPin", TAXI, 2) end,
    ["old quest again"] = function() track("SetSuperTrackedQuestID", 78) end }) do
    fresh()
    if what == "old quest again" then STUB.questWatched[78] = true track("SetSuperTrackedQuestID", 78) end
    P.Want("journal", true)
    untilState("track")
    choose()
    assert(P.State() == "yield" and select(2, P.State()) == "choice", what)
    local lead, calls = top(), changes()
    assert(STUB.arrow[2] == 1 and AmisiaDB.posState == nil, what .. ": the arrow shows the new choice")
    assert(T.pin == nil or T.pin[2] == 55 or T.pin[2] == 2, what .. ": ours is gone, the choice stays")
    frames(4.5)
    assert(changes() == calls and top() == lead and P.State() == "yield", what .. ": nothing overwritten")
    frames(1)
    assert(P.State() ~= "yield", what .. ": measured again after 5 s")
    P.Want("journal", false)
    assert(top() == lead, what .. " comes back, it is the player's choice now")
end
-- three times within a minute: a minute's rest
fresh()
P.Want("journal", true)
for i = 1, 3 do
    untilState("acquire", 6)
    frames(0.3)
    track("SetSuperTrackedMapPin", 0, 100 + i)
end
assert(P.State() == "yield" and select(2, P.State()) == "busy")
n = changes()
frames(55, 10)
assert(changes() == n and P.State() == "yield" and T.pin[2] == 103)
frames(6, 10)
assert(P.State() ~= "yield")
-- everything let go of is nobody's choice: it goes on
fresh()
quest()
P.Want("journal", true)
untilState("track")
track("ClearAllSuperTracked")
frames(1)
assert(P.State() == "track" and P.Counts().cleared >= 1 and not P.Counts().foreign)

---------------------------------------------------------------------------
-- Combat and the lockdown
---------------------------------------------------------------------------
for what, lock in pairs({ fight = function(on) STUB.combat = on end, encounter = function(on) STUB.restricted = on end,
    lockdown = function(on) STUB.chatLock = on end }) do
    fresh({ pitch = 35 })
    quest()
    P.Want("journal", true)
    untilState("track")
    local held = pinned()
    lock(true)
    if what == "fight" then STUB.fire("PLAYER_REGEN_DISABLED") end
    local calls, reads = changes(), T.reads
    frames(3)
    assert(changes() == calls and T.reads == reads and T.hot == 0, what .. ": no call of C_SuperTrack")
    assert(P.State() == "combat" and not P.Fix().live and pinned() == held, what .. ": the last place, pale")
    assert(STUB.arrow[2] == 0, what .. ": the arrow stays hidden")
    cam.x, cam.y, cam.yaw = cam.x - 25, cam.y - 10, cam.yaw + 2
    lock(nil)
    if what == "fight" then STUB.fire("PLAYER_REGEN_ENABLED") end
    frames(0.1)
    assert(P.State() == "acquire", what)
    untilState("track", 2)
    assert(off() < 5, what .. ": found again where the fight ended " .. off())
    -- closed in the fight: given back after it
    lock(true)
    if what == "fight" then STUB.fire("PLAYER_REGEN_DISABLED") end
    calls = changes()
    P.Want("journal", false)
    frames(1)
    assert(changes() == calls and pinned() and P.frame:IsShown(), what .. ": the target waits")
    assert(P.GiveBack({ quest = 77 }) == false and changes() == calls, "GiveBack itself does nothing either")
    lock(nil)
    if what == "fight" then STUB.fire("PLAYER_REGEN_ENABLED") end
    frames(1.5)
    assert(T.quest == 77 and top() == 0 and not pinned() and not P.frame:IsShown() and T.hot == 0, what .. ": back")
end
-- PLAYER_REGEN_DISABLED comes before InCombatLockdown says so; a map opened in combat waits
fresh()
P.Want("journal", true)
untilState("track")
STUB.fire("PLAYER_REGEN_DISABLED")
n = changes()
frames(0.5)
assert(changes() == n and P.State() == "combat")
fresh()
STUB.combat = true
P.Want("journal", true)
frames(1)
assert(P.State() == "combat" and changes() == 0 and T.hot == 0 and P.Fix() == nil)
STUB.combat = nil
untilState("track")

---------------------------------------------------------------------------
-- The world map and tooltips
---------------------------------------------------------------------------
fresh()
quest()
P.Want("journal", true)
untilState("track")
WorldMapFrame:Show()
n = changes()
frames(2)
assert(P.State() == "paused" and select(2, P.State()) == "map" and changes() == n, "the map is open: no switch")
WorldMapFrame:Hide()
frames(1.5)
assert(P.State() == "track" and changes() > n)
WorldMapFrame:Show()
n = changes()
P.Want("journal", false)
frames(1)
assert(changes() == n and pinned(), "nothing given back under the open map")
WorldMapFrame:Hide()
frames(0.1)
assert(T.quest == 77 and top() == 0 and not pinned() and STUB.arrow[2] == 1, "given back once it closed")
-- a quest chosen on the open map stays
P.Want("journal", true)
untilState("track")
WorldMapFrame:Show()
frames(0.1)
STUB.questWatched[78] = true
track("SetSuperTrackedQuestID", 78)
frames(0.1)
WorldMapFrame:Hide()
frames(0.1)
assert(T.quest == 78 and P.State() == "yield" and not pinned())
-- a tooltip: no switch
fresh()
P.Want("journal", true)
frames(0.2)
GameTooltip:Show()
frames(0.1)
n = changes()
frames(1)
assert(changes() == n and P.State() == "paused" and select(2, P.State()) == "tooltip")
GameTooltip:Hide()
untilState("track", 3)

---------------------------------------------------------------------------
-- Leaving, death, logout, /reload
---------------------------------------------------------------------------
fresh()
quest()
P.Want("journal", true)
untilState("track")
STUB.instance = OUT
STUB.fire("PLAYER_LEAVING_WORLD")
assert(T.quest == 77 and top() == 0 and not pinned(), "left: given back")
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
assert(P.State() == "idle" and select(2, P.State()) == "place" and P.Fix() == nil and not P.frame:IsShown(), "outside nothing runs")
STUB.instance = RFC
STUB.fire("PLAYER_ENTERING_WORLD", false, false)
untilState("track")
STUB.dead = true
frames(0.5)
assert(P.State() == "idle" and select(2, P.State()) == "dead" and not pinned())
STUB.dead = nil
untilState("track")
STUB.instance = { name = "Warsongschlucht", type = "pvp", id = 489 }
frames(0.5)
assert(P.State() == "idle" and not pinned())

fresh()
quest()
P.Want("journal", true)
untilState("track")
STUB.fire("PLAYER_LOGOUT")
assert(T.quest == 77 and top() == 0 and not pinned() and AmisiaDB.posState == nil, "logged out: given back")

-- a /reload in combat: the flight master stays, the next login gives the target back
local function reload(after)
    fresh()
    quest()
    P.Want("journal", true)
    untilState("track")
    STUB.combat = true
    STUB.fire("PLAYER_LOGOUT")
    local db = AmisiaDB.posState
    assert(pinned() and db.borrowed == pinned() and db.saved.quest == 77 and db.saved.kind == 0 and T.hot == 0)
    local pin = T.pin
    P._reset()
    STUB.combat = nil
    AmisiaDB.posState, T.pin, T.quest, T.order = db, pin, nil, { 6 }
    if after then after() end
    STUB.fire("PLAYER_ENTERING_WORLD", false, true)
    n = changes()
    frames(K.LOGIN_WAIT - 0.5)
    assert(changes() == n and AmisiaDB.posState, "not at once")
    frames(1)
    assert(AmisiaDB.posState == nil and not P.frame:IsShown())
end
reload()
assert(T.quest == 77 and not pinned(), "the quest is followed again")
reload(function() T.pin, T.order, STUB.waypoint.superTracked = nil, { 1 }, true end)
assert(T.quest == nil and STUB.waypoint.superTracked and top() == 1, "another choice since: it stays")
for _, junk in ipairs({ "x", { v = 2 }, { v = 1, borrowed = "a" }, { v = 1, borrowed = 23, saved = 5 } }) do
    AmisiaDB.posState = junk
    STUB.fire("PLAYER_ENTERING_WORLD", false, true)
    frames(4)
    assert(AmisiaDB.posState == nil)
end

---------------------------------------------------------------------------
-- What closes it
---------------------------------------------------------------------------
local function closes(reason, setup, most, what)
    fresh()
    quest()
    STUB.messages = {}
    P.Want("journal", true)
    setup()
    untilState("closed", most)
    assert(select(2, P.State()) == reason, what .. ": " .. tostring(select(2, P.State())))
    assert(T.quest == 77 and not pinned() and P.Fix() == nil and not P.frame:IsShown(), what .. ": given back, nothing runs")
    assert(#STUB.messages == 1 and STUB.messages[1]:find("Das Spiel zeigt deine Position hier nicht.", 1, true), what)
    n = changes()
    P.Want("journal", false)
    P.Want("journal", true)
    STUB.fire("PLAYER_ENTERING_WORLD", false, false)
    frames(1)
    assert(P.State() == "closed" and changes() == n and #STUB.messages == 1, what .. ": until the next login, said once")
end
closes("secret", function() STUB.secretNav = true end, 1, "a secret marker")
closes("marker", function() STUB.cam = nil end, 25, "no marker at all")
closes("refused", function() for id in pairs(nodes) do T.refuse[id] = true end end, 40, "no flight master taken")
local start = NS.PosSolve.Start
closes("solver", function() NS.PosSolve.Start = function() return { error = "x", done = true } end end, 2, "an error of the solver")
NS.PosSolve.Start = start
-- a hidden zoom or field of view would put the place yards off without a word
local zoom, cvar = GetCameraZoom, GetCVar
closes("secret", function() GetCameraZoom = function() return 0.987654321 end end, 2, "a secret zoom")
closes("secret", function() GetCVar = function() return 0.987654321 end end, 2, "a secret field of view")
GetCameraZoom, GetCVar = zoom, cvar
-- the call itself fails: no call in every frame, the feature closes
local tries = 0
closes("refused", function()
    C_SuperTrack.SetSuperTrackedMapPin = function() tries = tries + 1 error("no") end
end, 5, "a call that fails")
assert(tries <= K.ANCHORS * 2 + 2, tries .. " calls that failed")
-- some refused: others step in
fresh()
T.refuse[23], T.refuse[11], T.refuse[22] = true, true, true
P.Want("journal", true)
untilState("track", 4)
assert(P.Session().anchors == K.ANCHORS)
-- a function missing
fresh()
local get = C_Navigation.GetFrame
C_Navigation.GetFrame = nil
P.Want("journal", true)
assert(P.State() == "off" and select(2, P.State()) == "api" and changes() == 0)
C_Navigation.GetFrame = get

---------------------------------------------------------------------------
-- No place is better than a wrong one
---------------------------------------------------------------------------
-- nothing of the marker on the screen: pale after 3 s, a rest after 20, again after 10
fresh()
P.Want("journal", true)
untilState("track")
STUB.moving = true
STUB.nav.valid = false
took = untilState("lost", 4)
assert(took > 2.5 and P.Fix() and not P.Fix().live, "lost after " .. took)
frames(20)
assert(P.State() == "lost" and select(2, P.State()) == "nap")
n = changes()
frames(5)
assert(changes() == n, "no switch in the nap")
STUB.nav.valid, STUB.moving = true, nil
untilState("track", 8)
assert(off() < 4)
-- moved far at once (a teleport in the instance): found there, never shown on the way
P.Want("journal", true)
cam.x, cam.y, cam.z, cam.yaw = -250, 120, -20, 1
STUB.moving = true
local worst = 0
for _ = 1, 60 * 12 do     -- 2 to 9 s, by where in its rounds the search stands
    STUB.frame(1 / 60, P.frame)
    local f = P.Fix()
    if f.live then worst = math.max(worst, math.min(off(), math.sqrt((f.x - 0.8) ^ 2 + (f.y + 8.2) ^ 2))) end
end
assert(P.State() == "track" and off() < 5, "found after the teleport " .. off())
assert(worst < 30, "never in between: " .. worst)

-- a lift: up without a step, the height follows (which floor it is hangs on it)
fresh({ pitch = 30 })
P.Want("journal", true)
untilState("track")
frames(2)
for _ = 1, 480 do cam.z = cam.z + 5 / 60 STUB.frame(1 / 60, P.frame) end
frames(6)
assert(P.State() == "track" and off() < 3 and math.abs(P.Fix().z - cam.z) < 5, "the height after a lift " .. P.Fix().z - cam.z)

---------------------------------------------------------------------------
-- Outdoors, for the self-test only
---------------------------------------------------------------------------
fresh({ live = false })
STUB.instance = OUT
cam.x, cam.y, cam.z = 1600, -4400, 15
_G.UnitPosition = function() return cam.x, cam.y, cam.z, 1 end
P.Want("journal", true)
assert(P.State() == "off")
P.Want("test", true)
untilState("track", 3)
frames(1)
assert(P.Fix().inst == 0 and off() < 3, "outdoors " .. off())
P.Want("test", false)
P.Want("journal", false)
_G.UnitPosition = nil

---------------------------------------------------------------------------
-- A walk through Ragefire Chasm, frame by frame
---------------------------------------------------------------------------
local PATH = { { -20, -20, -17 }, { -60, -30, -20 }, { -100, 0, -22 }, { -147, 38, -28 }, { -200, 60, -25 }, { -240, 110, -20 },
    { -235, 160, -18 }, { -280, 190, -20 }, { -330, 150, -22 }, { -370, 100, -25 }, { -390, 30, -25 } }
-- o: pitch, fps, delay, wobble (degrees the camera swings to both sides while walking, every 3 s)
local function walk(o)
    fresh({ pitch = o.pitch, delay = o.delay, yaw = 3.1 })
    P.Want("journal", true)
    local fps = o.fps or 60
    local dt, leg, dir = 1 / fps, 1, cam.yaw
    local took_ = untilState("track", 2)
    frames(1, fps)
    local errs, shown, all, beyond, t0 = {}, 0, 0, 0, STUB.clock
    while PATH[leg] do
        STUB.moving = true
        local to = PATH[leg]
        local dx, dy = to[1] - cam.x, to[2] - cam.y
        local d = math.sqrt(dx * dx + dy * dy)
        if d < 1 then leg = leg + 1 else
            -- the player turns at 120 degrees a second, 7 yards a second fast
            local turn = NS.PosSolve.Wrap(math.atan2(dy, dx) - dir)
            local most = math.rad(120) * dt
            dir = dir + math.max(-most, math.min(most, turn))
            local s = math.min(7 * dt, d)
            cam.x, cam.y, cam.z = cam.x + dx / d * s, cam.y + dy / d * s, cam.z + (to[3] - cam.z) * s / d
            cam.yaw = dir + math.rad(o.wobble or 0) * math.sin((STUB.clock - t0) * 2 * math.pi / 3)
        end
        STUB.frame(dt, P.frame)
        all = all + 1
        local f = P.Fix()
        if f.live then
            shown = shown + 1
            errs[#errs + 1] = off()
            if off() > f.r then beyond = beyond + 1 end
        end
    end
    STUB.moving = nil
    table.sort(errs)
    local res = { first = took_, median = errs[math.ceil(#errs / 2)], p90 = errs[math.ceil(#errs * 0.9)], max = errs[#errs],
        live = shown / all, beyond = beyond / #errs, switches = P.Counts().switches / (STUB.clock - t0) }
    P.Want("journal", false)
    print(("  walk pitch %2d%s%s%s: place after %.2f s, live %3.0f %%, error median %.2f p90 %.2f max %.1f yd, beyond its circle %.1f %%")
        :format(o.pitch, o.fps and " at " .. o.fps .. " fps" or "", o.delay and " two frames behind" or "",
        o.wobble and " camera +-" .. o.wobble or "", res.first, res.live * 100, res.median, res.p90, res.max, res.beyond * 100))
    return res
end
for _, o in ipairs({ { pitch = 10 }, { pitch = 20 }, { pitch = 35 }, { pitch = 45 }, { pitch = 35, fps = 30 },
    { pitch = 35, fps = 144 }, { pitch = 35, delay = 2 }, { pitch = 35, wobble = 20 }, { pitch = 20, wobble = 20 } }) do
    local r = walk(o)
    local what = "pitch " .. o.pitch
    assert(r.first < 2, what .. ": the first place after " .. r.first)
    assert(r.median < 2, what .. ": median " .. r.median)
    assert(r.p90 < 4, what .. ": 90 % " .. r.p90)
    assert(r.live > 0.95, what .. ": live " .. r.live)
    assert(r.beyond < 0.05, what .. ": beyond the circle " .. r.beyond)
end
-- standing again after it all, the target is the player's and nothing runs
assert(not pinned() and not P.frame:IsShown() and T.hot == 0 and AmisiaDB.posState == nil)
P.OnEvent = nil
print("pos track ok")

---------------------------------------------------------------------------
-- The world map opened while the tracking rests (2026-12-13): no error afterwards, and it goes on
---------------------------------------------------------------------------
fresh()
P.Want("journal", true)
untilState("track", 2); frames(2)
assert(P.Session().rest, "standing still it rests")
WorldMapFrame:Show(); frames(1)
assert(P.State() == "paused" and not P.Session().rest, "the map ends the rest")
WorldMapFrame:Hide()
frames(10)
assert(P.State() == "track", "back on its way: " .. tostring(P.State()))
STUB.moving = true; frames(1); STUB.moving = nil
assert(P.State() == "track", "and the first step too: " .. tostring(P.State()))

-- a new quest in the classic payload (log index, quest)
upkeep(function() STUB.fire("QUEST_ACCEPTED", 4, 78) end, 78, "the classic payload: log index, quest", false)
