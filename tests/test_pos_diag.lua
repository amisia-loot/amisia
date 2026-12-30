-- Gear/PosDiag.lua (F-290): the position test of `/amisia selbsttest position` outdoors, in an instance and in a fight,
-- with the simulated camera (tests/pos_sim.lua); what it saves in AmisiaDB.posDiag, its caps, what it tells the player.
local sim = dofile(ADDON_DIR .. "/../tests/pos_sim.lua")
local P, D = NS.PosTrack, NS.PosDiag
local nodes = {}
for id, text in pairs(NS.Data("NAV_ANCHORS")) do
    local x, y, z = text:match("^([^:]+):([^:]+):([^:]+)")
    nodes[id] = { id = id, xw = tonumber(x), yw = tonumber(y), zw = tonumber(z) }
end
local ms = 0
local function clock() ms = ms + 0.08 return ms end
NS.PosSolve.clock, _G.debugprofilestop = clock, clock

local RFC = { name = "Ragefireabgrund", type = "party", id = 389 }
local OUT = { name = "Orgrimmar", type = "none", id = 1 }
local T, cam

local function fresh(o)
    STUB.combat, STUB.moving, STUB.dead, STUB.secretNav, STUB.facing = nil, nil, nil, nil, nil
    STUB.faction, STUB.instance = "Horde", o.inst or OUT
    WorldMapFrame:Hide()
    GameTooltip:Hide()
    T = STUB.navigation({ nodes = nodes, screen = o.screen or sim.Screen, delay = 1 })
    D._reset()
    AmisiaDB.settings.dungeonmap = { live = false, diag = o.diag }
    P._reset()
    AmisiaDB.posState, AmisiaDB.posDiag = nil, nil
    cam = sim.Camera({ x = o.x or 1600, y = o.y or -4400, z = o.z or 20, yaw = o.yaw or 1, pitch = math.rad(o.pitch or 10), zoom = 10,
        noise = 0.2, seed = 3, fov = o.fov })
    STUB.cam = cam
    -- the client: north, west, no height; nothing in an instance
    _G.UnitPosition = function() if STUB.instance == OUT then return cam.x, cam.y, 0, 1 end end
    T.calls = {}
    STUB.messages = {}
end
local function step(dt)
    STUB.frame(dt, P.frame)
    if D.frame:IsShown() then D.frame.scripts.OnUpdate(D.frame, dt) end
end
local function said(text)
    for _, m in ipairs(STUB.messages) do if m:find(text, 1, true) then return true end end
end
local function all() return table.concat(STUB.messages, " | ") end
-- The test to its end as the chat asks for it: still, walking, the camera turned, the camera steep.
local function play(most)
    local t0 = STUB.clock
    while D.Running() do
        local t = STUB.clock - t0
        assert(t < (most or 60), "the test does not end: " .. all())
        STUB.moving = t > 5 and t < 10 or nil
        STUB.facing = cam.yaw % (2 * math.pi)
        if STUB.moving then cam.x, cam.y = cam.x + math.cos(cam.yaw) * 7 / 60, cam.y + math.sin(cam.yaw) * 7 / 60 end
        if t > 10.5 and t < 11.5 then cam.yaw = cam.yaw + 0.01 end
        if t > 15.5 and t < 16 then cam.pitch = cam.pitch + 0.01 end
        step(1 / 60)
    end
    STUB.moving = nil
end
local function runs() return AmisiaDB.posDiag and AmisiaDB.posDiag.runs or {} end

---------------------------------------------------------------------------
-- Outdoors: against the truth, from the command
---------------------------------------------------------------------------
fresh({})
STUB.questsActive[77], STUB.questWatched[77] = true, true
C_SuperTrack.SetSuperTrackedQuestID(77)
NS.Dispatch("selbsttest position")
assert(D.Running() == "test" and said("Positionstest, 20 Sekunden"), all())
assert(not D.Start() and said("läuft schon"))
play()
assert(said("Lauf jetzt ein paar Schritte") and said("dreh die Kamera") and said("steil nach unten"), all())
assert(said("Position: auf etwa ") and said("Dein verfolgtes Ziel ist zurück.") and said("/reload"), all())
assert(T.quest == 77 and not T.pin and not P.frame:IsShown() and not D.frame:IsShown(), "the quest is back, nothing runs")
assert(#runs() == 1)
local run = runs()[1]
assert(run.kind == "test" and run.out and run.inst == 0 and run.side == 2 and run.h == 1080 and run.fov == cam.fov)
assert(run.back == "yes" and run.over == "pin" and run.first and run.first < 2 and not run.stopped and not run.blocked and not run.err, run.err)
assert(run.dur >= 20 and run.dur < 23 and run.fps == 60, run.dur .. " " .. tostring(run.fps))
assert(run.counts.samples > 50 and run.counts.returned == 1)
assert(run.lat[1] and run.lat[1] > 10 * ((run.lat[2] or 0) + (run.lat[3] or 0)), "the stub's marker comes one frame later")
local res = run.res
print(("  outdoors: error median %.2f max %.2f, axes %.2f/%.2f, looks %d good %d, factor %s, free %.2f px, side %s, %d characters")
    :format(res.err.med, res.err.max, res.axes.ok, res.axes.swap, res.looks, res.good, tostring(res.factor), res.rest.free.med,
    res.rest.side and res.rest.side.med or "-", #run.lines))
assert(res.err.n > 50 and res.err.med < 2 and res.err.swap > 1000, "the place against the truth")
assert(res.axes.ok > 0.95 and res.axes.swap < 0.95 and res.yaw < 3, "north and west the right way round")
assert(res.good >= 3 and res.factor == 0.6 and res.rest.free.med < 1)
assert(res.rest.side and res.rest.side.med < 2, "the simulated client holds markers as the solver assumes")

-- every line is one of the documented forms
local data = D.Parse(run.lines)
assert(#data.G == 1 and #data.S > 50 and #data.F >= 1 and #data.T > 80 and #data.P > 50 and #data.E > 3)
for row in run.lines:gmatch("[^\n]+") do
    assert(row:match("^[GSFTPEC] %-?[%d%.]+[%w%-%._:, ]*$"), "line " .. row)
    for n in row:gmatch("%.(%d+)") do assert(#n <= 2, row) end
end
for _, s in ipairs(data.S) do assert(nodes[s[1]] and ("ftls"):find(s[5]) and s[4] == 10) end

-- beside a flight master the height of the camera's point shows
local near = nodes[23] -- Orgrimmar
fresh({ x = near.xw + 2, y = near.yw, z = near.zw })
assert(D.Start())
play()
res = runs()[1].res
assert(res.eye and math.abs(res.eye.med - 2) < 1.5, "the eye two yards over the feet: " .. tostring(res.eye and res.eye.med))
assert(runs()[1].back == "none" and not said("verfolgtes Ziel"), "nothing was followed")

-- a client with another field of view: the factor says so
fresh({ screen = function(c, n)
    local other = {}
    for k in pairs(sim.DEFAULT) do other[k] = c[k] end
    other.fov = c.fov * 0.65 / 0.6
    return sim.Screen(other, n)
end })
assert(D.Start())
play()
res = runs()[1].res
assert(res.factor == 0.65, "factor " .. tostring(res.factor))

-- a client that holds its markers elsewhere at the edge: the free ones fit, the rest of the others shows it
fresh({ screen = function(c, n)
    local x, y, kind = sim.Screen(c, n)
    if kind == "side" then y = math.max(20, y - 150) end
    return x, y, kind
end })
assert(D.Start())
play()
res = runs()[1].res
assert(res.rest.free.med < 1 and res.rest.side.med > 50, "free " .. res.rest.free.med .. " side " .. res.rest.side.med)

---------------------------------------------------------------------------
-- In an instance
---------------------------------------------------------------------------
fresh({ inst = RFC, x = 0.8, y = -8.2, z = -15, yaw = 2.5, pitch = 20 })
T.refuse[23] = true
assert(D.Start())
-- the client blocks something of ours, and something of somebody else
STUB.fire("ADDON_ACTION_BLOCKED", "Amisia_Dungeons", "SetSuperTrackedMapPin()")
STUB.fire("ADDON_ACTION_BLOCKED", "Other", "Foo()")
play()
run = runs()[1]
assert(run.inst == 389 and not run.out and run.nopos and run.floor == 1 and run.door and run.door < 60, tostring(run.door))
assert(#run.blocked == 1 and run.blocked[1]:find("SetSuperTrackedMapPin", 1, true) and said("blockiert (1 Mal)"), all())
assert(not run.res.err and said("Position: gefunden, nach eigener Rechnung"), all())
assert(D.Parse(run.lines).C[1][1] == 1)

-- no place: secret values close it, and the player is told
fresh({ inst = RFC, x = 0.8, y = -8.2, z = -15 })
STUB.secretNav = true
assert(D.Start())
play()
run = runs()[1]
assert(run.stopped == "closed" and run.secret:find("GetCenter") and said("Das Spiel zeigt deine Position hier nicht."), all())
assert(D.Start() == false and not D.Running() and not D.frame:IsShown(), "closed: no other test until the next login")
-- an instance without coordinates, the dead, a fight
fresh({ inst = { name = "Nirgendwo", type = "party", id = 99999 } })
assert(D.Start() == false and said("keine Koordinaten") and not D.Running() and P.State() ~= "track")
fresh({ inst = RFC })
STUB.combat = true
assert(D.Start() == false and said("nicht im Kampf") and #T.calls == 0)
-- a fight breaks out
fresh({ inst = RFC, x = 0.8, y = -8.2, z = -15, pitch = 20 })
assert(D.Start())
for _ = 1, 180 do step(1 / 60) end
STUB.combat = true
STUB.fire("PLAYER_REGEN_DISABLED")
local calls = #T.calls
for _ = 1, 120 do step(1 / 60) end
assert(D.Running() and #T.calls == calls, "nothing goes back in the fight")
STUB.combat = nil
STUB.fire("PLAYER_REGEN_ENABLED")
play()
assert(runs()[1].stopped == "combat" and said("vorzeitig beendet") and not T.pin and T.hot == 0, all())

---------------------------------------------------------------------------
-- In a fight
---------------------------------------------------------------------------
local function fight(secret)
    fresh({ inst = RFC, x = 0.8, y = -8.2, z = -15, pitch = 20 })
    NS.Dispatch("selftest position combat")
    assert(D.Running() == "fight" and said("Geh jetzt in einen Kampf"), all())
    for _ = 1, 240 do step(1 / 60) end
    STUB.combat, STUB.secretNav = true, secret
    STUB.fire("PLAYER_REGEN_DISABLED")
    local n = #T.calls
    for _ = 1, 60 * 17 do step(1 / 60) end
    assert(#T.calls == n and T.hot == 0, "in the fight no call of the tracking, not even a look")
    STUB.combat, STUB.secretNav = nil, nil
    STUB.fire("PLAYER_REGEN_ENABLED")
    play()
    assert(not T.pin)
    return runs()[1]
end
run = fight()
assert(run.kind == "fight" and run.read.ok > 60 and run.read.secret == 0 and said("zeigt den Navigationspunkt auch im Kampf"), all())
assert(#D.Parse(run.lines).K == run.read.ok + run.read.none and #D.Parse(run.lines).S == 0)
run = fight(true)
assert(run.read.secret > 60 and run.read.ok <= 1 and run.secret:find("GetCenter"), tostring(run.read.ok))
-- the player follows another quest while the test waits: nothing had to come back, so nothing is said about it
fresh({})
for _, q in ipairs({ 77, 78 }) do STUB.questsActive[q], STUB.questWatched[q] = true, true end
C_SuperTrack.SetSuperTrackedQuestID(77)
assert(D.Start(true))
for _ = 1, 60 do step(1 / 60) end
C_SuperTrack.SetSuperTrackedQuestID(78)
STUB.combat = true
for _ = 1, 60 * 16 do step(1 / 60) end
STUB.combat = nil
play()
assert(T.quest == 78 and runs()[1].back == "none" and not said("Dein verfolgtes Ziel"), all())
STUB.questsActive[78], STUB.questWatched[78] = nil, nil
-- no fight comes
fresh({ inst = RFC, x = 0.8, y = -8.2, z = -15, pitch = 20 })
assert(D.Start(true))
for _ = 1, 10 * 185 do step(1 / 10) end
assert(not D.Running() and said("kein Kampf in 3 Minuten") and not T.pin and runs()[1].stopped == "time", all())

---------------------------------------------------------------------------
-- Live sessions, and the caps
---------------------------------------------------------------------------
local function live(seconds)
    AmisiaDB.settings.dungeonmap.live = true
    P.Want("journal", true)
    for i = 1, seconds * 60 do
        cam.yaw = cam.yaw + 0.002 * math.cos(i / 100)
        step(1 / 60)
    end
    P.Want("journal", false)
end
fresh({ inst = RFC, x = 0.8, y = -8.2, z = -15, pitch = 20, diag = false })
live(3)
assert(#runs() == 0, "dungeonmap.diag off: nothing is recorded")
AmisiaDB.settings.dungeonmap.diag = nil
live(25)
assert(#runs() == 1 and runs()[1].kind == "live" and runs()[1].inst == 389 and not D.frame:IsShown())
local thin = { 0, 0 }
for _, s in ipairs(D.Parse(runs()[1].lines).S) do
    local part = s.t <= 10 and 1 or s.t % 10 <= 1.3 and 2 or error("a marker at " .. s.t)
    thin[part] = thin[part] + 1
end
assert(thin[1] > 100 and thin[2] > 10 and thin[2] < 100, thin[1] .. " " .. thin[2])
-- twelve runs, the tests are not pushed out by live sessions
local one = runs()[1]
local list = {}
for i = 1, 5 do list[i] = { kind = "test", at = i, lines = "" } end
for i = 6, 12 do list[i] = { kind = "live", at = i, lines = "" } end
AmisiaDB.posDiag.runs = list
live(2)
assert(#runs() == 12 and runs()[1].at == 1 and runs()[5].at == 5 and runs()[6].at == 7 and runs()[12].inst == 389)
-- a run never grows over its cap, and its last events still fit
P._reset()
P.OnEvent(STUB.clock, "state", "acquire")
for _ = 1, 3000 do P.OnSample(STUB.clock, 23, 1234.567, 1034.567, 15, "free") end
P.OnEvent(STUB.clock, "refused", 23)
P.OnEvent(STUB.clock, "state", "idle", "place")
local last = runs()[12]
assert(#last.lines <= D._CAP and #last.lines > D._CAP * 0.9 and last.lines:find("refused 23", 1, true), #last.lines)
-- what somebody put into the saved data does not stop it
AmisiaDB.posDiag = "x"
live(2)
assert(AmisiaDB.posDiag.v == 1 and #runs() == 1 and one)

-- a logout in the middle of a test: kept as far as it came
fresh({})
assert(D.Start())
for _ = 1, 300 do step(1 / 60) end
STUB.fire("PLAYER_LOGOUT")
assert(not D.Running() and #runs() == 1 and runs()[1].stopped == "world" and #runs()[1].lines > 500 and not T.pin)

-- nothing of it breaks on lines that are none
local bad = D.Parse("S\nS x 1\nQ 1 2\nS 1.5 23 a b c d\nT 0 1\n\nG 1 1 1 1 1")
assert(#bad.S == 1 and #bad.T == 1)
D.Analyse({ G = {}, S = {}, F = {}, T = {}, P = {}, E = {}, C = {}, K = {} })

-- the buttons of the settings section start the same (D-167)
fresh({})
local found = 0
for _, section in pairs(NS.schema) do
    for _, item in ipairs(section.items or {}) do
        if item.key == "dungeonmap.test" or item.key == "dungeonmap.testFight" then
            found = found + 1
            item.run()
            assert(D.Running() == (item.key == "dungeonmap.test" and "test" or "fight"))
            D._reset()
        end
    end
end
assert(found == 2 and not T.pin)
-- a second test outdoors far from the first, without a loading screen between (2026-12-13)
fresh({})
D.Start(); play()
STUB.messages = {}
cam.x, cam.y = cam.x - 2000, cam.y + 900
D.Start(); play()
assert(said("genau (") and not said("nicht gefunden"), all())
-- without the dungeon module the core's command says so
local keep = NS.PosDiag
NS.PosDiag, STUB.messages = nil, {}
NS.Dispatch("selbsttest position")
NS.PosDiag = keep
assert(said("gehört zum Modul Dungeons & Raids"), all())
print("pos diag ok")
