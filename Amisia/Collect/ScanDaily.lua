-- The daily check of the item values (F-359, D-266). Blizzard changes items by hotfix without a new client build; the
-- client knows the new values at once, the data build only after a scan. Once a day Amisia asks the client for the gear
-- list (ns.GearScanIDs) in the background and keeps only the lines that differ from what the N100's archive held at the
-- last build (the hashes of Data/ScanDone.lua); they leave with the next logout like any scan.
-- It waits in combat, in the lockdown, in instances and while another scan or the clean-up runs, says nothing unless
-- something changed, and starts over at the next login when the day's run did not get through. Expert mode only, and
-- only in German: the archive's lines hold the item names of the German client.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local SB = ns.ScanById

local SD = {}
ns.ScanDaily = SD

SD.DELAY = 90             -- seconds after the login (the clean-up starts at 8)
SD.EVERY = 20 * 3600      -- seconds between two runs, a little less than a day: the same time tomorrow counts
SD.STEP = 0.2             -- seconds between two steps
SD.ASK = 10               -- requests a step (50 a second)
SD.WAITING = 60           -- most requests without an answer
SD.TIMEOUT, SD.TRIES = 6, 2
SD.PARSE = 3000           -- marker entries read a step
SD.LOCALE = "deDE"

local marker              -- the marker's item hashes as text, kept from the clean-up until the run read them
local run                 -- the run: { ids, at, known, gmatch, id, pending, waiting, asked, changed, loud }
local ticker

local function scanDB() return AmisiaDB and type(AmisiaDB.scan) == "table" and AmisiaDB.scan or nil end

local function last()
    local s = scanDB()
    return s and type(s.daily) == "table" and s.daily or nil
end

-- Whether a run is due: a day since the last one that got through, or another client build.
function SD.Due()
    local d = last()
    if not d or type(d.at) ~= "number" then return true end
    return d.build ~= SB.Build() or time() - d.at >= SD.EVERY or d.at > time()
end

-- Why there is no check on this client at all, or nil.
local function unfit()
    if not (C_Item and C_Item.RequestLoadItemDataByID) or not ns.HasData("GEAR") then
        return L["Die Ausrüstungstabelle gibt es nur in WoW Forever."]
    end
    if SB.Locale() ~= SD.LOCALE then return L["Die Nachprüfung geht nur im deutschen Client."] end
    return nil
end

local function wanted() return ns.Get("tools.scanDaily") and ns.Get("ui.expert") and not unfit() and SD.Due() end

-- The clean-up is through and lets its marker go: what the check needs of it stays while a run is due.
function SD.Keep(m)
    if type(m) == "table" and type(m.I) == "string" and not run and wanted() then marker = m.I end
end

local function hashes()
    if marker then return marker end
    local ok, m = pcall(ns.Data, "SCAN_DONE")
    return ok and type(m) == "table" and type(m.I) == "string" and m.I ~= "" and m.I or nil
end

local function stop()
    if ticker then ticker:Cancel(); ticker = nil end
    run, marker = nil, nil
end

local function finish()
    local r, s = run, ns.ScanDB()
    s.daily = { at = time(), build = SB.Build(), n = r.asked, changed = r.changed }
    stop()
    if r.changed > 0 then
        ns.msg(L["Item-Werte geprüft: %d Items sind neu oder geändert. Nach dem Ausloggen kommen sie in den nächsten Datenbau."]:format(r.changed))
    elseif r.loud then
        ns.msg(L["Item-Werte geprüft: nichts hat sich geändert."])
    end
    if ns.Refresh then ns.Refresh() end
end

-- Another scan, the clean-up, combat, the lockdown or an instance: the run waits.
local function waits()
    return SB.Blocked(true) ~= nil or ns.ScanRunning() or SB.Busy() or ns.ScanTrimRunning()
end

-- Reads the next marker entries "<step>.<hash>" into run.known, only the ids of the list. Returns whether it is through.
local function parse()
    local want, known = run.want, run.known
    for _ = 1, SD.PARSE do
        local step, h = run.gmatch()
        if not step then
            run.gmatch, run.want, marker = nil, nil, nil
            return true
        end
        run.id = run.id + (tonumber(step, 36) or 0)
        if want[run.id] then known[run.id] = tonumber(h, 36) end
    end
    return false
end

local function ask(id, tries)
    run.pending[id] = { at = GetTime(), tries = tries }
    C_Item.RequestLoadItemDataByID(id)
end

local function answered(id)
    run.pending[id] = nil
    run.waiting = run.waiting - 1
end

local function tick()
    if not run or waits() then return end
    if run.gmatch and not parse() then return end
    local now = GetTime()
    local late = {}
    for id, p in pairs(run.pending) do
        if now - p.at > SD.TIMEOUT then late[#late + 1] = id end
    end
    for _, id in ipairs(late) do
        local tries = run.pending[id].tries
        if tries < SD.TRIES then ask(id, tries + 1) else answered(id) end
    end
    local n = 0
    while n < SD.ASK and run.waiting < SD.WAITING and run.ids[run.at] do
        local id = run.ids[run.at]
        run.at = run.at + 1
        if not run.pending[id] then
            run.waiting, run.asked, n = run.waiting + 1, run.asked + 1, n + 1
            ask(id, 1)
            if not run then return end
        end
    end
    if run.waiting == 0 and not run.ids[run.at] then finish() end
end

local function onResult(id, success)
    id = tonumber(id)
    if not run or not id or not run.pending[id] then return end
    answered(id)
    if success == false then return end
    local line, settled = ns.ScanItemLine(id)
    -- without its stats yet the line would only look changed
    if not line or not settled or ns.ScanTrimHash(line) == run.known[id] then return end
    local s = ns.ScanDB()
    if s.items[id] == line then return end   -- noted by an earlier run, still waiting for the data build
    if not s.items[id] then s.count = s.count + 1; ns.ScanAdded() end
    s.items[id] = line
    run.changed = run.changed + 1
end
ns.OnEvent("ITEM_DATA_LOAD_RESULT", onResult)

-- Starts a run; loud: by hand (/amisia scan prüfen), also when none is due. Returns true, or nil and why not.
function SD.Start(loud)
    if run then return nil, L["Die Nachprüfung läuft schon."] end
    local why = unfit()
    if why then return nil, why end
    if not loud and not wanted() then return nil end
    local text, ids = hashes(), ns.GearScanIDs()
    if not text or not ids or #ids == 0 then return nil, L["Erst /reload, dann geht die Nachprüfung wieder."] end
    local want = {}
    for _, id in ipairs(ids) do want[id] = true end
    run = { ids = ids, at = 1, want = want, known = {}, gmatch = text:gmatch("(%w+)%.(%w+)"), id = 0,
            pending = {}, waiting = 0, asked = 0, changed = 0, loud = loud }
    ticker = C_Timer.NewTicker(SD.STEP, ns.Perf.Wrap("Ticker ScanDaily", tick))
    if loud then ns.msg(L["Item-Werte werden im Hintergrund geprüft (%d Items). Im Kampf und in Instanzen wartet es."]:format(#ids)) end
    return true
end

-- Ends a run by hand; the next login tries again.
function SD.Stop()
    if not run then return false end
    stop()
    return true
end

function SD.Running() return run ~= nil end

function SD.Status()
    if run then return L["Nachprüfung der Item-Werte: %d von %d gefragt."]:format(run.asked, #run.ids) end
    local d = last()
    if not d or type(d.at) ~= "number" then return L["Nachprüfung der Item-Werte: noch nie gelaufen."] end
    return L["Nachprüfung der Item-Werte: zuletzt am %s, %d neu oder geändert."]:format(date("%d.%m. %H:%M", d.at), tonumber(d.changed) or 0)
end

ns.OnEvent("PLAYER_LOGIN", function()
    C_Timer.After(SD.DELAY, function() SD.Start(false) end)
end)
end)
