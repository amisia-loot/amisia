-- Long work in slices (F-335, D-247): a page whose results take longer than a frame prepares them over several frames
-- and then refreshes at once from what the results keep, so opening it does not stop the game.
--
-- The work is the same code that answers directly: it runs in a coroutine and its loops call ns.Pause(), which ends
-- the slice once BUDGET ms are used and does nothing for everyone else (a direct call runs through). So a result never
-- depends on whether it was made in slices. What the loops must keep to:
--   * no ns.Pause() inside a pcall, a sort's comparison or a gsub's function (Lua 5.1 cannot yield through them); a
--     pcall around such a loop stands between ns.Slices.Hold() and Release();
--   * a result is stored under the key it was begun with, in the table it was begun for: meanwhile the state may
--     have changed and a direct call may have made the result anew.
-- Without a clock (debugprofilestop) nothing is cut: the work runs at once, as before.
local ADDON, ns = ...
ns.Load(function()

local S = {
    BUDGET = 8,   -- ms of work per frame: half a frame at 60 fps
    PASSES = 5,   -- how often the work runs again because the state changed meanwhile
}
ns.Slices = S

local active          -- the coroutine whose slice runs now, else nil
local started = 0     -- the clock at the slice's begin
local held = 0        -- pcalls around the running code that must not be yielded through
local jobs = {}       -- name -> { work, done, alive, again }

local function clock() return debugprofilestop and debugprofilestop() or nil end

-- Ends the slice when its time is used; nothing outside of one.
function ns.Pause()
    if not active or held > 0 then return end
    local t = clock()
    if t and t - started >= S.BUDGET and coroutine.running() == active then coroutine.yield() end
end

-- Around a pcall whose code may reach ns.Pause(): no slice ends in between.
function S.Hold() held = held + 1 end
function S.Release() held = math.max(0, held - 1) end

-- One slice of the job: true once its work has run through within one slice (its results are all kept, or it failed:
-- the caller then works directly and shows the error).
local function slice(job, since)
    job.passes = job.co and job.passes or (job.passes or 0) + 1
    if not job.co then
        job.co, job.cut, job.again = coroutine.create(job.work), false, false
    end
    local outer, outerStart, outerHeld = active, started, held
    active, started, held = job.co, since or clock() or 0, 0
    local ok = coroutine.resume(job.co)
    active, started, held = outer, outerStart, outerHeld
    if not ok then return true end
    if coroutine.status(job.co) ~= "dead" then
        job.cut = true
        return false
    end
    job.co = nil
    -- cut: once more, for what changed between the slices; that pass finds nearly everything kept
    return not (job.cut or job.again) or job.passes >= S.PASSES
end

-- Runs work in slices under a name: true when the first slice finished it (the caller goes on at once), else false, and
-- done() runs in a later frame. alive() (optional) false drops the job. The same name with the same id while a job
-- runs: the job goes on and runs its work once more at the end; another id takes its place. since (optional): the clock
-- when this frame's work began, so a page just built leaves its first slice less.
function S.Run(name, id, work, done, alive, since)
    local old = jobs[name]
    if old and old.id == id then
        old.again, old.work, old.done, old.alive = true, work, done, alive
        return false
    end
    local job = { id = id, work = work, done = done, alive = alive }
    jobs[name] = job
    if slice(job, since) then
        jobs[name] = nil
        return true
    end
    local step
    step = function()
        if jobs[name] ~= job then return end
        if job.alive and not job.alive() then
            jobs[name] = nil
            return
        end
        if slice(job) then
            jobs[name] = nil
            job.done()
        else
            C_Timer.After(0, step)
        end
    end
    step = ns.Perf.Wrap("Slices " .. tostring(id), step)   -- /amisia leistung (F-184)
    C_Timer.After(0, step)
    return false
end

-- Drops the job of a name.
function S.Stop(name) jobs[name] = nil end
-- The id of the job that runs under a name, or nil.
function S.Running(name) return jobs[name] and jobs[name].id or nil end
end)
