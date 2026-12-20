-- Long work in slices (Core/Slices.lua, F-335, D-247): cut only inside a job and only once the frame's time is used,
-- run once more when the state changed meanwhile, the same results as in one piece; the window shows a page at once
-- and fills it when its results are ready.
STUB.class, STUB.level, STUB.faction = "PRIEST", 60, "Horde"
local S = NS.Slices
local now = 0
_G.debugprofilestop = function() return now end
-- what C_Timer.After(0) hands on, run one frame at a time
local frames = {}
local after = C_Timer.After
C_Timer.After = function(s, fn) if s == 0 then frames[#frames + 1] = fn else after(s, fn) end end
local function frame()
    local list = frames
    frames = {}
    for _, fn in ipairs(list) do fn() end
end
local function run(max)
    local n = 0
    while #frames > 0 and n < (max or 5000) do frame(); n = n + 1 end
    return n
end

---------------------------------------------------------------------------
-- The job
---------------------------------------------------------------------------
NS.Pause()   -- outside of a job: nothing
local steps, done, kept = 0, 0, nil
local function work()
    if kept then return end
    local n = 0
    for _ = 1, 5 do
        now = now + S.BUDGET / 2
        steps, n = steps + 1, n + 1
        NS.Pause()
    end
    kept = n
end
assert(S.Run("t", "a", work, function() done = done + 1 end) == false, "longer than a frame: not ready at once")
assert(steps == 2 and done == 0, "the first slice ends with its budget: " .. steps)
frame()
assert(steps == 4 and done == 0, "the next frame goes on: " .. steps)
run()
assert(steps == 5 and done == 1 and kept == 5, "done once, nothing worked twice: " .. steps)
assert(S.Run("t", "a", work, function() done = done + 1 end) == true and done == 1, "all kept: ready at once, done() not called")
assert(S.Running("t") == nil, "no job left")

-- a longer frame before it leaves the first slice less
kept, steps = nil, 0
S.Run("t", "a", work, function() end, nil, now - 100)
assert(steps == 1, "the page's building counts: " .. steps)
-- the same id again while it runs: no second job; another id takes its place
local second = 0
assert(S.Run("t", "a", work, function() second = second + 1 end) == false and steps == 1, "it goes on")
S.Run("t", "b", function() now = now + 100; NS.Pause(); kept = 1 end, function() second = second + 10 end)
run()
assert(second == 10 and S.Running("t") == nil, "only the new page's done(): " .. second)
-- dropped when nobody waits any more
kept = nil
local alive, gone = true, 0
S.Run("t", "a", work, function() gone = gone + 1 end, function() return alive end)
alive = false
run()
assert(gone == 0 and S.Running("t") == nil, "dropped")
S.Run("t", "a", work, function() gone = gone + 1 end)
S.Stop("t")
run()
assert(gone == 0, "stopped")

-- a state that never rests ends after some passes, an error ends at once: the caller then works directly
local passes, ended = 0, 0
S.Run("t", "a", function() passes = passes + 1; now = now + 100; NS.Pause() end, function() ended = ended + 1 end)
run()
assert(ended == 1 and passes == S.PASSES, "ends: " .. passes)
assert(S.Run("t", "a", function() error("x") end, function() end) == true, "an error: the caller goes on")
-- never through a pcall: the code in between holds
local whole = false
assert(S.Run("t", "a", function()
    S.Hold()
    local ok = pcall(function() now = now + 100; NS.Pause(); whole = true end)
    S.Release()
    assert(ok)
end, function() end) == true and whole, "held: in one piece")
-- without a clock nothing is cut
local clock = _G.debugprofilestop
_G.debugprofilestop = nil
kept, steps = nil, 0
assert(S.Run("t", "a", work, function() end) == true and steps == 5, "no clock: at once")
_G.debugprofilestop = clock

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local ready, shown, made = nil, 0, 0
NS.RegisterPanel{ key = "slow", label = "Slow", group = "raid", order = 98,
    create = function(parent) local f = CreateFrame("Frame", nil, parent); f.made = true; return f end,
    prepare = function()
        if ready then return end
        for _ = 1, 4 do now = now + 10; NS.Pause() end
        made, ready = made + 1, true
    end,
    refresh = function() shown = shown + 1 end }
NS.ShowPage("slow")
local f = NS.PageFrame("slow")
assert(NS.CurrentPage() == "slow" and shown == 0, "open, not filled yet")
assert(f:GetAlpha() == 0 and AmisiaFrame.wait:IsShown(), "its empty parts hidden, one line says why")
run()
assert(shown == 1 and made == 1 and f:GetAlpha() == 1 and not AmisiaFrame.wait:IsShown(), "filled once")
NS.Refresh()
assert(shown == 2, "kept results: at once")
ready = nil
NS.Refresh()
assert(shown == 2 and f:GetAlpha() == 1 and not AmisiaFrame.wait:IsShown(), "shows what it had meanwhile")
run()
assert(shown == 3, "then the new")
-- left before it was ready: nothing is refreshed behind the other page
ready = nil
NS.Refresh()
NS.ShowPage("about")
run()
assert(shown == 3 and NS.CurrentPage() == "about", "another page: dropped")
AmisiaFrame:Hide()

---------------------------------------------------------------------------
-- The same results as in one piece, also when the state changes between two slices
---------------------------------------------------------------------------
local function sig(list)
    local out = {}
    for _, e in ipairs(list) do
        out[#out + 1] = ("%s %s %.4f %d %d"):format(e.key, e.fit, e.value or -1, e.upgrades or -1, e.questUps or -1)
        for _, b in ipairs(e.bosses) do
            for _, it in ipairs(b.items) do out[#out + 1] = ("%s:%d:%.4f"):format(b.name, it.id, it.gain) end
        end
    end
    return table.concat(out, "\n")
end
local function targets()
    local r, out = NS.BisTargets(), {}
    for _, sl in ipairs(NS.Gear.SLOTS) do
        for _, e in ipairs(r[sl.key]) do out[#out + 1] = ("%s:%d:%.4f"):format(sl.key, e.id, e.score) end
    end
    return table.concat(out, "\n")
end
local function load()
    local n = 0
    while NS.Gear.Loading() > 0 and n < 400 do STUB.tick(1); n = n + 1 end
    STUB.tick(2)
end
NS.DungeonList(); NS.BisTargets(); load()
NS.BisBump()
local list, best = sig(NS.DungeonList()), targets()
assert(#NS.DungeonList() > 10 and #list > 1000 and #best > 200, "the shipped data gives results: " .. #list .. ", " .. #best)
local quests = #NS.DungeonQuests("deadmines")

-- every ns.Pause() ends a slice
S.BUDGET = 0
local function inSlices(between)
    NS.BisBump()
    local finished = false
    S.Run("t", "a", function()
        for _, e in ipairs(NS.DungeonList()) do NS.DungeonQuests(e.key) end
        NS.BisTargets()
    end, function() finished = true end)
    local n = 0
    while not finished and n < 20000 do
        frame()
        n = n + 1
        if between then between(n) end
    end
    assert(finished and n > 50, "in many slices: " .. n)
    return n
end
inSlices()
assert(sig(NS.DungeonList()) == list and targets() == best and #NS.DungeonQuests("deadmines") == quests, "the same results")
assert(NS.BisTargetsCached() ~= nil, "kept for the state they were made for")
-- meanwhile a direct call asks for the same list: both answers are one table, so what holds its entries goes on
local direct
inSlices(function(n) if n == 20 then direct = NS.DungeonList() end end)
assert(direct == NS.DungeonList(), "one list for one state")
-- meanwhile the state changes: the old result is not taken for the new state's
inSlices(function(n) if n == 30 or n == 400 then NS.BisBump(); NS.Fire("DROPS_CHANGED") end end)
assert(sig(NS.DungeonList()) == list and targets() == best, "the same results after a change in between")

---------------------------------------------------------------------------
-- The score of an item once per weighting (Gear.ScoreKept), with hit under a cap each time
---------------------------------------------------------------------------
local G = NS.Gear
local w = G.Weights("PRIEST", nil, "Speedrun", 60)
local s = { INT = 10, STA = 5, SPP = 20 }
local n, real = 0, G.Score
G.Score = function(...) n = n + 1 return real(...) end
local v = G.ScoreKept(s, w, 60, nil, "PRIEST")
assert(v == real(s, w, 60, nil, "PRIEST") and v == G.ScoreKept(s, w, 60, nil, "PRIEST") and n == 1, "scored once")
G.ScoreKept(s, w, 50, nil, "PRIEST")
assert(n == 2, "another level: scored anew")
local h = { INT = 10, HIT = 10 }
assert(G.ScoreKept(h, w, 60, nil, "PRIEST", { SHIT = 0 }) == real(h, w, 60, nil, "PRIEST", { SHIT = 0 }), "under a cap")
assert(G.ScoreKept(h, w, 60, nil, "PRIEST") == real(h, w, 60, nil, "PRIEST"), "and without")
G.Score = real
