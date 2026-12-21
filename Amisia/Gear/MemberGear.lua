-- Amisia member gear (F-277, docs/specs/2026-12-06-ausruestung-von-mitgliedern.md, D-207): the worn gear of a guild
-- member, for the gear planner's view of that member (Amisia_Gear, Planner.lua).
-- Asking (MG.Ask): a member with Amisia gets AR by whisper and answers with the blob AG (18 worn slots, level, class, spec,
-- time of that state), with AT N (nothing newer than the asker's state) or AT X (not shared, setting members.shareGear).
-- Nothing goes to the whole guild. A member without Amisia in the own group in inspect range is read through the client's
-- inspect (Core/Inspect.lua), never saved.
-- Answering: only guild members (the roster), one answer per asker in ANSWER_GAP, ANSWER_MAX in 10 minutes in all, never in
-- combat (the answer waits); a blob nobody asked for or from another sender is dropped. Every field is checked: known slots,
-- item strings of numbers, level 1-60, a known class, a spec of that class.
-- Saved: AmisiaDB.memberGear = { v = 1, own = { hash (worn slots, level, spec), at }, chars = { [full name] = { at, seen, lvl,
-- class, spec, items = { [slot] = "id[:enchant[:suffix[:unique]]]" } } } }; at most MAX_CHARS, each KEEP_DAYS after seen.
-- Fires MEMBER_GEAR (name, status): "ok", "same", "private", "old" (no answer: an older Amisia), "none" (offline without a
-- saved state, or neither Amisia nor near), "inspect"; an inspect without its answer ends in "saved" or "none".
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local MG = {}
ns.MemberGear = MG

MG.SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }
local IS_SLOT = {}
for _, s in ipairs(MG.SLOTS) do IS_SLOT[s] = true end

local ASK_GAP = 30          -- seconds: the same member is asked at most this often
local ANSWER_GAP = 30       -- seconds: one answer per asker
local ANSWER_MAX = 20       -- answers in ANSWER_WINDOW in all
local ANSWER_WINDOW = 600
local WAIT = 10             -- seconds an answer is awaited
local MAX_CHARS = 150
local KEEP_DAYS = 30
local KEY_PREFIX = "0000-00-02:"
local CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true,
                  MAGE = true, WARLOCK = true, DRUID = true, DEATHKNIGHT = true }

local function db()
    if type(AmisiaDB) ~= "table" then return nil end
    local d = AmisiaDB.memberGear
    if type(d) ~= "table" or d.v ~= 1 then
        d = { v = 1, chars = {} }
        AmisiaDB.memberGear = d
    end
    if type(d.chars) ~= "table" then d.chars = {} end
    return d
end

-- Item strings
-- "id[:enchant[:suffix[:unique]]]" of an item link or item string, trailing zeros dropped; nil without an item.
function MG.Compact(link)
    link = ns.Plain(link)
    if type(link) ~= "string" then return nil end
    local body = link:match("item:([%-%d:]+)")
    if not body then return nil end
    local f = {}
    for v in (body .. ":"):gmatch("([^:]*):") do f[#f + 1] = v end
    local id = tonumber(f[1])
    if not id or id <= 0 then return nil end
    local parts = { tostring(id), tostring(tonumber(f[2]) or 0), tostring(tonumber(f[7]) or 0), tostring(tonumber(f[8]) or 0) }
    while #parts > 1 and parts[#parts] == "0" do parts[#parts] = nil end
    return table.concat(parts, ":")
end

-- Whether s is a compact item string: up to four whole numbers, the first an item id; a suffix may be negative.
local function okCompact(s)
    if type(s) ~= "string" or #s > 48 then return false end
    local id, rest = s:match("^(%d+)(.*)$")
    if not id or tonumber(id) < 1 or tonumber(id) > 9999999 then return false end
    local n = 0
    for v in rest:gmatch(":(%-?%d+)") do
        n = n + 1
        if #v > 11 then return false end
    end
    return n <= 3 and rest:gsub(":%-?%d+", "") == ""
end
MG.OkCompact = okCompact

function MG.ItemString(c)
    local id, e, s, u = c:match("^(%d+):?(%-?%d*):?(%-?%d*):?(%-?%d*)$")
    if not id then return nil end
    return ("item:%s:%s:::::%s:%s"):format(id, e ~= "" and e or "0", s ~= "" and s or "0", u ~= "" and u or "0")
end

function MG.Link(c)
    local str = MG.ItemString(c)
    if not str then return nil end
    local ok, _, link = pcall(ns.ItemInfo, str)
    return ok and ns.Plain(link) or nil
end

-- The own state
local function ownSpec()
    local c = ns.BisChar and ns.BisChar()
    return c and type(c.spec) == "string" and c.spec or nil
end

-- The own worn slots now and their hash (with level and spec); the time of the state stays while the hash does.
local function ownState()
    local lvl, spec = tonumber(ns.Plain(UnitLevel("player"))) or 0, ownSpec()
    local items, keys = {}, { "l=" .. lvl, "s=" .. (spec or "") }
    for _, s in ipairs(MG.SLOTS) do
        local c = MG.Compact(GetInventoryItemLink and GetInventoryItemLink("player", s))
        if c then
            items[s] = c
            keys[#keys + 1] = s .. "=" .. c
        end
    end
    local hash = table.concat(keys, ",")
    local d = db()
    local now = math.floor(time())
    if d then
        if type(d.own) ~= "table" or d.own.hash ~= hash then d.own = { hash = hash, at = now } end
        now = tonumber(d.own.at) or now
    end
    local _, class = UnitClass("player")
    return { at = now, lvl = lvl, class = class, spec = spec, items = items }
end
MG.Own = ownState
ns.OnEvent("PLAYER_EQUIPMENT_CHANGED", function() C_Timer.After(1, function() pcall(ownState) end) end)

-- Checking a state from another client
local function okSpec(class, spec)
    if spec == nil then return true end
    if type(spec) ~= "string" or #spec > 24 or not spec:match("^[%w_]+$") then return false end
    if ns.Gear and ns.Gear.Specs then
        for _, sp in ipairs(ns.Gear.Specs(class)) do
            if sp.key == spec then return true end
        end
        return false
    end
    return true
end

local function shape(t)
    if type(t) ~= "table" then return nil end
    local at, lvl, class = tonumber(t.at), tonumber(t.l), t.c
    if not at or at < 1 or at > time() + 86400 then return nil end
    at = math.floor(at)
    if not lvl or lvl < 1 or lvl > 60 or lvl % 1 ~= 0 then return nil end
    if type(class) ~= "string" or not CLASSES[class] then return nil end
    local spec = t.s
    if spec == "" then spec = nil end
    if not okSpec(class, spec) then spec = nil end
    if type(t.i) ~= "table" then return nil end
    local items, n = {}, 0
    for k, v in pairs(t.i) do
        local s = tonumber(k)
        if not s or not IS_SLOT[s] or not okCompact(v) then return nil end
        n = n + 1
        if n > #MG.SLOTS then return nil end
        items[s] = v
    end
    return { at = at, lvl = lvl, class = class, spec = spec, items = items }
end
MG.Shape = shape

-- Reading
local live = {}   -- [lower name] = a state read through the inspect (this session only)

-- The known state of a member: { name, at, seen, lvl, class, spec, items, live }, or nil.
function MG.Get(name)
    name = ns.FullName(name)
    if not name then return nil end
    local e = live[name:lower()]
    if e then return e end
    local d = db()
    local s = d and d.chars[name]
    if type(s) ~= "table" then return nil end
    return { name = name, at = s.at, seen = s.seen, lvl = s.lvl, class = s.class, spec = s.spec, items = s.items }
end

local function hasAmisia(name)
    local seen = AmisiaDB and type(AmisiaDB.sync) == "table" and AmisiaDB.sync.seen
    if type(seen) ~= "table" then return false end
    if seen[name] then return true end
    for n in pairs(seen) do
        if type(n) == "string" and ns.SameName(n, name) then return true end
    end
    return false
end

local function groupUnit(name)
    local prefix, n = "party", 4
    if IsInRaid and IsInRaid() then prefix, n = "raid", 40 end
    for i = 1, n do
        local unit = prefix .. i
        local un = ns.Plain(UnitName(unit))
        if type(un) == "string" and ns.SameName(un, name) then return unit end
    end
    return nil
end

-- Whether the members page offers "Ausrüstung ansehen" for name: Amisia known, a saved state, or in the group.
function MG.CanView(name)
    name = ns.FullName(name)
    if not name then return false end
    return hasAmisia(name) or MG.Get(name) ~= nil or groupUnit(name) ~= nil
end

local function save(name, s)
    local d = db()
    if not d then return end
    s.seen = time()
    d.chars[name] = { at = s.at, seen = s.seen, lvl = s.lvl, class = s.class, spec = s.spec, items = s.items }
    local list = {}
    for n, e in pairs(d.chars) do list[#list + 1] = { n, tonumber(e.seen) or 0 } end
    if #list > MAX_CHARS then
        table.sort(list, function(a, b) return a[2] < b[2] end)
        for i = 1, #list - MAX_CHARS do d.chars[list[i][1]] = nil end
    end
end

-- Asking
local pending = {}   -- [lower name] = { name, nonce, at }
local askedAt = {}   -- [lower name] = GetTime() of the last AR
local outcome = {}   -- [lower name] = the last MEMBER_GEAR status of that name (this session only)
local inspecting = {} -- [lower name] = the token of the inspect that waits for its answer

local function fire(name, status)
    outcome[name:lower()] = status
    ns.Fire("MEMBER_GEAR", name, status)
end

local function inspect(name, unit)
    local guid = ns.Plain(UnitGUID(unit))
    if not (ns.Inspect and guid) then return false end
    local low, token = name:lower(), {}
    local ok = ns.Inspect.Request(unit, guid, function(_, u)
        inspecting[low] = nil
        local items = {}
        for _, s in ipairs(MG.SLOTS) do
            local c = MG.Compact(GetInventoryItemLink(u, s))
            if c then items[s] = c end
        end
        local _, class = UnitClass(u)
        live[name:lower()] = { name = name, at = time(), seen = time(), lvl = tonumber(ns.Plain(UnitLevel(u))) or 0,
                               class = class, items = items, live = true }
        fire(name, "inspect")
    end, "membergear") and true or false
    if ok then
        inspecting[low] = token
        C_Timer.After((tonumber(ns.Inspect.WAIT) or 4) + 1, function()
            if inspecting[low] ~= token then return end
            inspecting[low] = nil
            fire(name, MG.Get(name) and "saved" or "none")
        end)
    end
    return ok
end

-- Asks for the gear of name (online: whether the roster says so). Returns "asked" (AR went), "inspect", "wait" (the AR within ASK_GAP still awaits its answer), "private" or "old" (the answer to that AR), "saved" (the saved state stands), "none".
function MG.Ask(name, online)
    name = ns.FullName(name)
    if not name then return "none" end
    local low = name:lower()
    if ns.SameName(name, ns.UnitFullName("player")) then return "none" end
    if online and hasAmisia(name) and ns.CommReady and ns.CommReady() then
        if askedAt[low] and GetTime() - askedAt[low] < ASK_GAP then
            if pending[low] then return "wait" end
            local last = outcome[low]
            if last == "private" or last == "old" then return last end
            return MG.Get(name) and "saved" or "none"
        end
        local nonce = ("%04x"):format(math.random(0, 65535))
        local have = MG.Get(name)
        local ok = ns.CommSend("AR", { nonce, have and not have.live and tostring(have.at) or "-" }, "WHISPER", name,
            { key = "AR:" .. low })
        if ok then
            askedAt[low] = GetTime()
            pending[low] = { name = name, nonce = nonce, at = GetTime() }
            C_Timer.After(WAIT, function()
                local p = pending[low]
                if p and p.nonce == nonce then
                    pending[low] = nil
                    fire(name, "old")
                end
            end)
            return "asked"
        end
    end
    local unit = online and groupUnit(name)
    if unit and inspect(name, unit) then return "inspect" end
    if MG.Get(name) then return "saved" end
    return "none"
end

ns.CommOn("AT", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    local p = name and pending[name:lower()]
    if not p or p.nonce ~= f[1] then return end
    pending[name:lower()] = nil
    if f[2] == "N" then
        local d = db()
        local s = d and d.chars[p.name]
        if s then s.seen = time() end
        fire(p.name, "same")
    else
        fire(p.name, "private")
    end
end)

ns.CommOnBlob("AG", function(sender, tbl, chan, key)
    if chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    local p = name and pending[name:lower()]
    if not p or type(key) ~= "string" or key ~= KEY_PREFIX .. tostring(tonumber(p.nonce, 16)) then return end
    local s = shape(tbl)
    if not s then return end
    pending[name:lower()] = nil
    live[name:lower()] = nil
    save(p.name, s)
    fire(p.name, "ok")
end)

-- Answering
local answered, answers = {}, {}   -- [lower asker] = GetTime(); list of GetTime() of the answers

local function canTalk() return not (InCombatLockdown and InCombatLockdown()) end

ns.CommOn("AR", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if not ok then return end
        local low, now = name:lower(), GetTime()
        if answered[low] and now - answered[low] < ANSWER_GAP then return end
        local keep = {}
        for _, t in ipairs(answers) do if now - t < ANSWER_WINDOW then keep[#keep + 1] = t end end
        answers = keep
        if #answers >= ANSWER_MAX then return end
        answered[low] = now
        answers[#answers + 1] = now
        if not ns.Get("members.shareGear") then
            ns.CommSend("AT", { f[1], "X" }, "WHISPER", name, { when = canTalk })
            return
        end
        local s = ownState()
        if f[2] ~= "-" and tonumber(f[2]) == s.at then
            ns.CommSend("AT", { f[1], "N" }, "WHISPER", name, { when = canTalk })
            return
        end
        ns.CommSendBlob("AG", KEY_PREFIX .. tostring(tonumber(f[1], 16)),
            { v = 1, at = s.at, l = s.lvl, c = s.class, s = s.spec or "", i = s.items }, "WHISPER", name, { when = canTalk })
    end)
end)

-- The saved states: guild members only, KEEP_DAYS, MAX_CHARS
function ns.MemberGearLoaded()
    local d = db()
    if not d then return end
    if type(d.own) ~= "table" or type(d.own.hash) ~= "string" or not tonumber(d.own.at) then d.own = nil end
    local cut = time() - KEEP_DAYS * 86400
    local out, n = {}, 0
    for name, e in pairs(d.chars) do
        if type(name) == "string" and ns.FullName(name) == name and type(e) == "table" and (tonumber(e.seen) or 0) >= cut then
            local s = shape({ at = e.at, l = e.lvl, c = e.class, s = e.spec, i = e.items })
            if s then
                s.seen = tonumber(e.seen)
                out[name] = s
                n = n + 1
            end
        end
    end
    if n > MAX_CHARS then
        local list = {}
        for name, s in pairs(out) do list[#list + 1] = { name, s.seen } end
        table.sort(list, function(a, b) return a[2] < b[2] end)
        for i = 1, n - MAX_CHARS do out[list[i][1]] = nil end
    end
    d.chars = out
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ADDON and AmisiaDB then ns.MemberGearLoaded() end
end)

ns.RegisterSettings{ key = "members", label = L["Mitglieder"], order = 65, group = "guild", items = {
    { key = "members.shareGear", type = "toggle", label = L["Meine Ausrüstung mit der Gilde teilen"], default = true,
      tip = L["Gildenmitglieder mit Amisia können deine angelegte Ausrüstung im Ausrüstungsplaner ansehen. Sie kommt nur auf ihre Anfrage, nie an die ganze Gilde."] },
}}
end)
