-- The big generated data files (Data/GearData, MapData, QuestData, ProfessionData, TalentData) hand their table to
-- ns.LazyData as Lua source in one long string: at login only the string is kept, the table is built on the first
-- ns.Data call (short login, low memory for players who never open those pages). ns.HasData: data there without
-- building; ns.DataLoaded: built already; ns.DataSize: entries the generator counted (0 for a file built without data).
-- Assigning ns[key] (a test fixture, or nil) replaces what waits.
local ADDON, ns = ...

local pending = {}   -- key -> source text of a table not built yet
local sizes = {}     -- key -> the number of entries the generator counted
local made = {}      -- key -> the table built from the source (a fixture put in its place is not it)
local built = {}     -- key -> milliseconds and KB the build took (for the self-test and tests)

-- Registers the source of ns[key]: a Lua chunk that returns the table; n: its number of entries.
function ns.LazyData(key, source, n)
    assert(type(key) == "string" and type(source) == "string", "LazyData needs a key and its source")
    rawset(ns, key, nil)
    pending[key], sizes[key], made[key] = source, n, nil
end

local function build(key)
    local src = pending[key]
    pending[key] = nil
    local t0 = debugprofilestop and debugprofilestop()
    local before = collectgarbage("count")
    -- /amisia leistung (F-184) times a build as "Data KEY"
    local perf = ns.Perf
    local p0, p1, p2, p3
    if perf.on or perf.boot then p0, p1, p2, p3 = perf.Begin() end
    local fn, err = loadstring(src, "@Data/" .. key)
    local ok, value = false, err
    if fn then ok, value = pcall(fn) end
    if p0 then perf.End(perf.Label("Data ", key), p0, p1, p2, p3) end
    if not ok or type(value) ~= "table" then
        ns.ReportError("Amisia: data " .. key .. " did not load: " .. tostring(value))
        return nil
    end
    rawset(ns, key, value)
    made[key] = value
    built[key] = { ms = t0 and (debugprofilestop() - t0) or nil, kb = collectgarbage("count") - before }
    return value
end

-- The data table of key, built on the first call; nil when the client has no such data.
function ns.Data(key)
    local v = rawget(ns, key)
    if v ~= nil then return v end
    if pending[key] then return build(key) end
    return nil
end

-- Whether key has data (built or waiting), without building it.
function ns.HasData(key)
    return rawget(ns, key) ~= nil or pending[key] ~= nil
end

-- Whether key's table is built already (or a table put in its place), without building: for work an event may do only when a page paid for the build (D-28).
function ns.DataLoaded(key)
    return rawget(ns, key) ~= nil
end

-- The number of entries of key's data as the generator counted, while it waits or is the one built from it; nil otherwise.
function ns.DataSize(key)
    if pending[key] then return sizes[key] end
    local v = rawget(ns, key)
    if v ~= nil and v == made[key] then return sizes[key] end
    return nil
end

-- Lets go of the data of key (built or waiting), so its memory can be collected.
function ns.DropData(key)
    pending[key], sizes[key], made[key] = nil, nil, nil
    rawset(ns, key, nil)
end

-- What was built so far: { key = { ms, kb } } (the tests and tools/load_cost.py read it).
function ns.DataBuilt() return built end

-- /amisia speicher: what the client counts for Amisia before and after a full garbage collection (the difference is uncollected garbage), the built data tables and the saved scan entries waiting for the trim. Not in combat: a full collection can stutter.
local function addonKB()
    if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then return nil end
    UpdateAddOnMemoryUsage()
    -- the core and its loaded modules (F-202)
    local kb = 0
    for _, name in ipairs(ns.OwnAddons()) do kb = kb + (tonumber(GetAddOnMemoryUsage(name)) or 0) end
    return kb
end

-- The memory report and its command wait for ADDON_LOADED (D-128); the data functions above load at once, as the Data files call them.
ns.Load(function()
local function mb(kb) return ("%.1f MB"):format(kb / 1024) end

local countKeys = ns.Count

function ns.MemoryReport()
    local L = ns.L
    if InCombatLockdown and InCombatLockdown() then return { L["Nicht im Kampf: das Messen räumt den Speicher auf."] } end
    local before = addonKB()
    collectgarbage("collect")
    local after = addonKB()
    local out = {}
    if before and after then
        out[#out + 1] = L["Speicher: %s, davon Müll %s, echte Daten %s."]:format(mb(before), mb(math.max(0, before - after)), mb(after))
    else
        out[#out + 1] = L["Der Client nennt den Speicher der Addons nicht."]
    end
    local keys = {}
    for key in pairs(built) do if made[key] ~= nil then keys[#keys + 1] = key end end
    table.sort(keys, function(a, b) return (built[a].kb or 0) > (built[b].kb or 0) end)
    local parts = {}
    for _, key in ipairs(keys) do parts[#parts + 1] = ("%s %s"):format(key, mb(built[key].kb or 0)) end
    out[#out + 1] = L["Geladene Daten (beim Aufbau, mit Müll): %s."]:format(#parts > 0 and table.concat(parts, ", ") or L["keine"])
    local waiting = {}
    for key in pairs(pending) do waiting[#waiting + 1] = key end
    table.sort(waiting)
    if #waiting > 0 then out[#out + 1] = L["Noch nicht geladen: %s."]:format(table.concat(waiting, ", ")) end
    local scan = AmisiaDB and AmisiaDB.scan
    if type(scan) == "table" then
        out[#out + 1] = L["Gespeicherter Scan: %d Items, %d Quellen (räumt /amisia scan aufräumen auf)."]
            :format(countKeys(scan.items), countKeys(scan.sources))
    end
    return out
end

if ns.RegisterSlash then
    ns.RegisterSlash("speicher", { en = "memory", desc = ns.L["Speicher von Amisia messen (Daten und Müll)"], run = function()
        for _, line in ipairs(ns.MemoryReport()) do ns.msg(line) end
    end })
end
end)

-- ns.KEY reads go through ns.Data too; an assignment to a key that still waits replaces it.
setmetatable(ns, {
    __index = function(t, k)
        if pending[k] then return ns.Data(k) end
        return nil
    end,
    __newindex = function(t, k, v)
        pending[k] = nil
        rawset(t, k, v)
    end,
})
