-- The awards of every raid group for every officer (F-357, D-260, docs/specs/2026-12-22-vergaben-aller-gruppen.md). An officer's client offers its
-- finished recordings to the officers of the guild; the others fetch what they lack, also from an officer who only holds a copy. A copy is
-- read only and stands apart in AmisiaDB.guildRaids: it never counts for plus-one, points, statistics, hand-overs or the export.
--   HR <id:hash:time,...>     to the GUILD (new or changed recordings), WHISPER (the answer to HQ ?): what the sender holds; no name, no item
--   HQ ? <digest>             to the GUILD after the login: who holds something else than I do?
--   HQ <id>                   WHISPER: send me this one
--   blob HO { the recording } WHISPER, only to the officer who asked
-- Two recordings are the same raid group when night, instance and at least half of the smaller one's players agree; else they are two groups
-- of that night, numbered by their start. ns.RaidKey (night and instance) stays the key of the running raid's sync.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local GR = {}
ns.GuildRaids = GR

local LIM = {
    shareDays = 60, keepDays = 180, keepMax = 200,
    settle = 60, settleSpread = 120,     -- after a raid or a change: 1 to 3 minutes until the guild hears of it
    login = 45, loginSpread = 60, askEvery = 1800,
    perHR = 8, answerGap = 600,          -- entries in one HR (nine would pass Comm's 250 bytes); an asker is answered once in 10 minutes
    wait = 60, tries = 3, perSender = 10, window = 600,   -- recordings taken from one officer in 10 minutes
    serveGap = 4, serveMax = 40,
    awards = 400, members = 80, future = 600,
}
GR.LIMITS = LIM

local KINDS = { MS = true, OS = true, SR = true, ["-"] = true }
local TARGETS = { player = true, bank = true, de = true }
local CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true, WARLOCK = true, DRUID = true }
local KEY = "0000-00-05:"

local stats = { sent = 0, taken = 0, refused = 0, unasked = 0 }
function GR.Stats() return stats end

local function now() return GetTime() end
local function me() return ns.UnitFullName("player") end
local function on() return ns.Get("sync.guildRaids") ~= false end
local int = ns.Int
local function hex(v, n) return type(v) == "string" and #v == n and v:match("^[0-9a-f]+$") ~= nil end
local function officer() return ns.IsOfficerView() and ns.SelfIsOfficer(true) end

-- The saved table
local function store()
    if type(AmisiaDB) ~= "table" then return nil end
    local g = AmisiaDB.guildRaids
    if type(g) ~= "table" then
        g = {}
        AmisiaDB.guildRaids = g
    end
    g.v = 1
    if not hex(g.me, 16) then g.me = ns.Checksum(("%s:%s:%s"):format(tostring({}), tostring(time()), tostring(GetTime()))) end
    if type(g.own) ~= "table" then g.own = {} end
    if type(g.list) ~= "table" then g.list = {} end
    if type(g.old) ~= "table" then g.old = {} end   -- [id] = epoch: let go here, not fetched again unless it changed later
    return g
end

local gen = 0
local function changed()
    gen = gen + 1
    if ns.RefreshSoon then ns.RefreshSoon() end
end

-- When anything may go: an officer, sharing on, messages, the guild known, outside instances, battlegrounds, the lockdown and a running raid.
function GR.CanTalk()
    if not AmisiaDB or not on() or not ns.CommAvailable() or not ns.CommPacking() or not ns.GuildDataReady() or ns.CommHeld() then return false end
    if not ns.SelfIsOfficer(true) then return false end
    if type(IsInInstance) == "function" and ns.Plain((IsInInstance())) == true then return false end
    return not ns.InBattlefield() and not (ns.Active and ns.Active() ~= nil)
end
local canTalk = GR.CanTalk

-- A recording as it is shared
local function plain(v, max)
    v = tostring(v or ""):gsub("[%c|]", "")
    while #v > max do v = v:sub(1, max) max = max - 1 if ns.DropsUtf8Ok == nil or ns.DropsUtf8Ok(v) then break end end
    return v
end

local function digest(r)
    local out = { r.d, r.i, r.z, r.t0, r.l, r.ld }
    for _, a in ipairs(r.a) do out[#out + 1] = table.concat(a, "\t") end
    out[#out + 1] = table.concat(r.g, ",")
    for _, m in ipairs(r.m) do out[#out + 1] = m[1] .. "\t" .. m[2] end
    return ns.Checksum(table.concat(out, "\n")):sub(9, 16)
end

-- The recording of raid s: a the awards { id, winner, item, seconds after the start, kind as shown, group loot 1/0, source, to, note }, g the
-- ids of deleted ones, m the players { name, class }; the awards end with the seconds to their last change (0: none). nil for a raid without an
-- award, unless it was shared before (empty: its last award was deleted).
local function build(s, empty)
    local t0 = math.floor(tonumber(s.start) or 0)
    local r = { v = 1, d = s.date, i = math.floor(tonumber(s.instanceID) or 0), z = plain(s.zone, 80), t0 = t0,
                l = math.floor(tonumber(s.last) or t0), ld = plain(s.lead, 48), a = {}, g = {}, m = {} }
    for _, x in ipairs(s.awards or {}) do
        if #r.a < LIM.awards and type(x.id) == "string" then
            local kind, group = ns.AwardKind(s, x)
            r.a[#r.a + 1] = { x.id, plain(x.name or "-", 48), x.item, math.floor((tonumber(x.t) or t0) - t0), KINDS[kind] and kind or "-", group and 1 or 0,
                              plain(ns.AwardSource(s, x), 80), x.to or "player", ns.CleanNote(x.note or "", 60) or "",
                              x.edited and math.max(1, math.floor(x.edited - t0)) or 0 }
        end
    end
    if #r.a == 0 and not empty then return nil end
    for _, x in ipairs(s.gone or {}) do if #r.g < LIM.awards and type(x.id) == "string" then r.g[#r.g + 1] = x.id end end
    for _, name in ipairs(ns.SortedKeys(s.members or {})) do
        local class = s.members[name].class
        if #r.m < LIM.members then r.m[#r.m + 1] = { plain(name, 48), CLASSES[class] and class or "" } end
    end
    return r
end

local function text(v, max) return type(v) == "string" and #v <= max and not v:find("[%c|]") end
local function nameOk(v) return text(v, 48) and ns.FullName(v) == v end
local function isDate(v) return type(v) == "string" and v:match("^%d%d%d%d%-%d%d%-%d%d$") ~= nil end
-- A list 1..n of at most max entries.
local function isList(v, max)
    if type(v) ~= "table" then return false end
    local n = 0
    for k in pairs(v) do
        if type(k) ~= "number" then return false end
        n = n + 1
    end
    return n <= max and n == #v
end

local SPAN = 400 * 86400   -- an award may be entered or changed long after the raid
-- A shared recording checked whole; one bad field drops it.
local function check(r)
    if type(r) ~= "table" or r.v ~= 1 or not isDate(r.d) or not int(r.i, 0, 99999999) or not text(r.z, 80) or not text(r.ld, 48) then return false end
    local limit = ns.ServerTime() + 86400
    if not int(r.t0, 1, limit) or not int(r.l, r.t0, limit) or not isList(r.a, LIM.awards) or not isList(r.g, LIM.awards) or not isList(r.m, LIM.members)
        then return false end
    local seen = {}
    for _, a in ipairs(r.a) do
        if not isList(a, 10) or #a ~= 10 or not int(a[10], 0, SPAN) or not hex(a[1], 12) or seen[a[1]] or not (a[2] == "-" or nameOk(a[2])) or not int(a[3], 1, 9999999)
            or not int(a[4], -86400, SPAN) or not KINDS[a[5]] or not (a[6] == 0 or a[6] == 1) or not text(a[7], 80) or not TARGETS[a[8]]
            or type(a[9]) ~= "string" or (a[9] ~= "" and (ns.CleanNote(a[9], 60) ~= a[9] or a[9]:find("|", 1, true))) then return false end
        seen[a[1]] = true
    end
    for _, id in ipairs(r.g) do if not hex(id, 12) then return false end end
    for _, m in ipairs(r.m) do
        if not isList(m, 2) or not nameOk(m[1]) or not (m[2] == "" or CLASSES[m[2]]) then return false end
    end
    return true
end

-- The own recordings
-- (the end of the checksum: its first digits are the same for texts that differ only in their last sign)
local function ownId(g, sid) return ns.Checksum(g.me .. "|" .. sid):sub(10, 16) end

-- Whether raid s is this guild's: recorded in it; one from before F-355 when at least half of its players stand in the roster.
local function ofGuild(s)
    if type(s.guild) == "string" then return s.guild == ns.GuildDataName() end
    local n, inside = 0, 0
    for name in pairs(s.members or {}) do
        n = n + 1
        if ns.IsVerifiedMember(name) then inside = inside + 1 end
    end
    return n > 0 and inside * 2 >= n
end

-- Brings own[raid id] = { id, h = hash, at = when it changed, by } up to date; announce(entries) hears of new and changed ones. One raid a step.
local running, again = false, false
local function lookOver(done)
    if running then again = true return end
    local g = store()
    if not g or not ns.GuildDataReady() or not ns.SelfIsOfficer(true) then return end
    running = true
    local list, i = {}, 0
    local from = time() - LIM.shareDays * 86400
    for _, s in ipairs(ns.Sessions()) do
        if s ~= ns.Active() and (tonumber(s.start) or 0) >= from and type(s.id) == "string" and isDate(s.date) then list[#list + 1] = s end
    end
    local step
    step = function()
        i = i + 1
        local s = list[i]
        if not s or g ~= AmisiaDB.guildRaids then
            running = false
            if done then done() end
            if again then again = false lookOver(done) end
            return
        end
        local r = ofGuild(s) and build(s, g.own[s.id] ~= nil) or nil
        if r then
            local h, o = digest(r), g.own[s.id]
            if type(o) ~= "table" or o.h ~= h then
                g.own[s.id] = { id = ownId(g, s.id), h = h, at = math.max(ns.ServerTime(), (type(o) == "table" and tonumber(o.at) or 0) + 1),
                                by = type(o) == "table" and o.by or me() }
                changed()
            end
        end
        C_Timer.After(0.05, step)
    end
    step = ns.Perf.Wrap("Timer RaidShare", step)
    step()
end

local function ownById(id)
    local g = store()
    for sid, o in pairs(g and g.own or {}) do
        if o.id == id then return ns.RaidById(sid), o end
    end
    return nil
end

local function isOwnId(id)
    local g = store()
    for _, o in pairs(g and g.own or {}) do if o.id == id then return true end end
    return false
end

-- Everything this client can hand out: { { id, h, at } }, by id.
local function holdings()
    local g, out = store(), {}
    if not g then return out end
    for sid, o in pairs(g.own) do
        if ns.RaidById(sid) then out[#out + 1] = { id = o.id, h = o.h, at = o.at } end
    end
    for id, r in pairs(g.list) do out[#out + 1] = { id = id, h = r.h, at = r.at } end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

local function allDigest()
    local parts = {}
    for i, e in ipairs(holdings()) do parts[i] = e.id .. e.h end
    return ns.Checksum(table.concat(parts, ",")):sub(9, 16)
end

-- sent(entries): what one message carried, once it went.
local function sendHR(list, chan, target, sent)
    for from = 1, #list, LIM.perHR do
        local parts, part = {}, {}
        for i = from, math.min(#list, from + LIM.perHR - 1) do part[#part + 1] = list[i] parts[#parts + 1] = ("%s:%s:%.0f"):format(list[i].id, list[i].h, list[i].at) end
        if not ns.CommSend("HR", { table.concat(parts, ",") }, chan, target, { low = true, ttl = 600, when = canTalk,
            key = ("HR:%s:%d"):format(target or chan, from), sent = sent and function() sent(part) end or nil }) then return false end
    end
    return true
end

-- New and changed own recordings to the guild; told keeps what went out.
local function announce()
    local g = store()
    if not g or not canTalk() then return false end
    local list = {}
    for sid, o in pairs(g.own) do
        if o.told ~= o.h and ns.RaidById(sid) then list[#list + 1] = { id = o.id, h = o.h, at = o.at, o = o } end
    end
    if #list == 0 then return true end
    table.sort(list, function(a, b) return a.id < b.id end)
    return sendHR(list, "GUILD", nil, function(part) for _, e in ipairs(part) do e.o.told = e.h end end)
end

-- Fetching
local want = {}          -- [id] = { at, from = { names }, tries }
local pull               -- { id, name, low, at }
local takenFrom = {}     -- [lower name] = { GetTime() of each recording taken }

local function need(id, h, at)
    local g = store()
    if not g or isOwnId(id) or at <= (tonumber(g.old[id]) or 0) then return false end
    local r = g.list[id]
    return r == nil or (r.h ~= h and at > r.at)
end

local function room(low)
    local t, keep = now(), {}
    for _, x in ipairs(takenFrom[low] or {}) do if t - x < LIM.window then keep[#keep + 1] = x end end
    takenFrom[low] = keep
    return #keep < LIM.perSender
end

local function nextPull()
    if pull and now() - pull.at < LIM.wait then return end
    if pull then
        -- no answer: another holder, or the same once more
        local w = want[pull.id]
        if w then
            w.tries = w.tries + 1
            table.insert(w.from, (table.remove(w.from, 1)))
            if w.tries >= LIM.tries * #w.from then want[pull.id] = nil end
        end
        pull = nil
    end
    if not canTalk() then return end
    for _, id in ipairs(ns.SortedKeys(want)) do
        local w = want[id]
        for i, name in ipairs(w.from) do
            local low = name:lower()
            if room(low) then
                if i > 1 then table.remove(w.from, i) table.insert(w.from, 1, name) end
                if ns.CommSend("HQ", { id }, "WHISPER", name, { low = true, ttl = 40, when = canTalk, key = "HQ:" .. id }) then
                    pull = { id = id, name = name, low = low, at = now(), wantAt = w.at }
                else
                    -- he cannot be reached: the others who hold it are asked next
                    table.remove(w.from, 1)
                    if #w.from == 0 then want[id] = nil end
                end
                return
            end
        end
    end
end

ns.CommOn("HR", function(sender, f, chan)
    if (chan ~= "GUILD" and chan ~= "WHISPER") or not on() then return end
    local name = ns.TrustName(sender)
    if not name or not ns.SelfIsOfficer(true) then return end
    ns.TrustWait(name, "officer", function(ok)
        if not ok then return end
        local limit = ns.ServerTime() + LIM.future
        for e in (f[1] .. ","):gmatch("([^,]*),") do
            local id, h, at = e:match("^(%x+):(%x+):(%d+)$")
            at = tonumber(at)
            if id and at <= limit and need(id, h, at) and (want[id] or ns.Count(want) < LIM.keepMax) then
                local w = want[id]
                if not w or at > w.at then w = { at = at, h = h, from = {}, tries = 0 } want[id] = w end
                if at == w.at then
                    local known = false
                    for _, n in ipairs(w.from) do if n == name then known = true end end
                    if not known and #w.from < 8 then w.from[#w.from + 1] = name end
                end
            end
        end
    end)
end)

ns.CommOnBlob("HO", function(sender, tbl, chan, key)
    local name = ns.TrustName(sender)
    if chan ~= "WHISPER" or not pull or not name or name:lower() ~= pull.low or key ~= KEY .. tonumber(pull.id, 16) then
        stats.unasked = stats.unasked + 1
        return
    end
    local id, wantAt = pull.id, pull.wantAt
    ns.TrustWait(name, "officer", function(ok)
        local g = store()
        if not pull or pull.id ~= id then return end
        pull = nil
        local w = want[id]
        want[id] = nil
        if not ok or not g or type(tbl) ~= "table" or tbl.id ~= id or not int(tbl.at, 1, ns.ServerTime() + LIM.future) or tbl.at < wantAt
            or not nameOk(tbl.by) or not check(tbl.r) or not w or not need(id, digest(tbl.r), tbl.at) then
            stats.refused = stats.refused + 1
            return
        end
        local r = tbl.r
        r.h, r.at, r.by, r.via, r.got = digest(r), tbl.at, tbl.by, name, time()
        g.list[id] = r
        local low = name:lower()
        takenFrom[low] = takenFrom[low] or {}
        table.insert(takenFrom[low], now())
        stats.taken = stats.taken + 1
        if ns.Count(g.list) > LIM.keepMax then GR.Prune() end
        changed()
    end)
end)

-- Handing out
local serve, servedAt = {}, 0
local answeredAt = {}

ns.CommOn("HQ", function(sender, f, chan)
    if not on() or not ns.SelfIsOfficer(true) then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "officer", function(ok)
        if not ok then return end
        local low = name:lower()
        if f[1] == "?" then
            if chan ~= "GUILD" or f[2] == allDigest() then return end
            if answeredAt[low] and now() - answeredAt[low] < LIM.answerGap then return end
            answeredAt[low] = now()
            C_Timer.After(1 + ns.Spread(20, me()), function() sendHR(holdings(), "WHISPER", name) end)
        elseif chan == "WHISPER" and #serve < LIM.serveMax then
            for _, e in ipairs(serve) do if e.low == low and e.id == f[1] then return end end
            serve[#serve + 1] = { name = name, low = low, id = f[1] }
        end
    end)
end)

local function serveOne()
    if #serve == 0 or now() - servedAt < LIM.serveGap or not canTalk() then return end
    local e = table.remove(serve, 1)
    local g = store()
    local s, o = ownById(e.id)
    local out
    if s then
        local r = build(s, true)
        if r and s ~= ns.Active() then out = { id = e.id, at = o.at, by = o.by or me(), r = r } end
        -- changed since it was looked over: that hash is announced soon
        if r and digest(r) ~= o.h then out = nil end
    elseif g.list[e.id] then
        local r, c = g.list[e.id], {}
        for _, k in ipairs({ "v", "d", "i", "z", "t0", "l", "ld", "a", "g", "m" }) do c[k] = r[k] end
        out = { id = e.id, at = r.at, by = r.by, r = c }
    end
    servedAt = now()
    if out and ns.CommSendBlob("HO", KEY .. tonumber(e.id, 16), out, "WHISPER", e.name, { low = true, ttl = 50, when = canTalk, key = "HO:" .. e.low }) then
        stats.sent = stats.sent + 1
    end
end

-- Keeping: keepDays, keepMax; a copy of an own recording never
function GR.Prune()
    local g = store()
    if not g then return end
    local from, list = time() - LIM.keepDays * 86400, {}
    local function letGo(id)
        local r = g.list[id]
        if hex(id, 7) and type(r) == "table" and int(r.at, 1) then g.old[id] = r.at end
        g.list[id] = nil
    end
    for id, r in pairs(g.list) do
        if not hex(id, 7) or type(r) ~= "table" or not hex(r.h, 8) or not int(r.at, 1) or not nameOk(r.by) or not check(r) or r.t0 < from or isOwnId(id) then
            letGo(id)
        else
            list[#list + 1] = { id = id, t = r.t0 }
        end
    end
    table.sort(list, function(a, b)
        if a.t ~= b.t then return a.t > b.t end
        return a.id < b.id
    end)
    for i = LIM.keepMax + 1, #list do letGo(list[i].id) end
    -- an own raid deleted or let go here does not come back as somebody's copy
    for sid, o in pairs(g.own) do
        if type(o) ~= "table" or not hex(o.id, 7) then g.own[sid] = nil elseif not ns.RaidById(sid) then g.own[sid], g.old[o.id] = nil, 4294967295 end
    end
    for id, at in pairs(g.old) do if not hex(id, 7) or type(at) ~= "number" then g.old[id] = nil end end
end

-- The groups of a night
-- Whether two sets of names are one raid group: at least half of the smaller one stands in the other.
local function sameGroup(a, b)
    local na, nb, both = 0, 0, 0
    for n in pairs(a) do
        na = na + 1
        if b[n] then both = both + 1 end
    end
    for _ in pairs(b) do nb = nb + 1 end
    local less = math.min(na, nb)
    return less > 0 and both * 2 >= less
end

local function namesOf(members)
    local out = {}
    for n in pairs(members) do out[n:lower()] = true end
    return out
end
GR.SameGroup = function(a, b) return sameGroup(namesOf(a), namesOf(b)) end

-- A copy as the pages read a raid: foreign = true, read only.
local function asRaid(id, r)
    local s = { id = "g:" .. id, foreign = true, date = r.d, zone = r.z, instanceID = r.i, start = r.t0, last = r.l, lead = r.ld ~= "" and r.ld or nil,
                by = r.by, at = r.at, members = {}, awards = {}, gone = {}, items = {}, loot = {}, drops = {}, kills = {} }
    for _, m in ipairs(r.m) do s.members[m[1]] = { class = m[2], first = r.t0, last = r.l } end
    for _, a in ipairs(r.a) do
        s.awards[#s.awards + 1] = { id = a[1], name = a[2] ~= "-" and a[2] or nil, item = a[3], t = r.t0 + a[4], kind = a[5], group = a[6] == 1 or nil, changed = a[10],
                                    src = a[7], to = a[8], note = a[9] ~= "" and a[9] or nil }
    end
    for _, gid in ipairs(r.g) do s.gone[#s.gone + 1] = { id = gid } end
    return s
end

-- The awards of several recordings of one group as one list: what one of them deleted stays away, of two versions of an award the one changed
-- last counts, and the same item for the same winner within ten minutes is one award. skip: recordings whose awards (and deleted ones) are left out.
local function union(list, skip)
    local gone, best, order = {}, {}, {}
    for _, s in ipairs(list) do for _, a in ipairs(s.gone or {}) do gone[a.id or a] = true end end
    local seen = {}
    local function same(a)
        for _, o in ipairs(seen) do
            if o.item == a.item and o.id ~= a.id and (o.name or "-"):lower() == (a.name or "-"):lower() and math.abs((o.t or 0) - (a.t or 0)) <= 600 then return true end
        end
        return false
    end
    for _, s in ipairs(skip or {}) do
        for _, a in ipairs(s.gone or {}) do gone[a.id or a] = true end
        for _, a in ipairs(s.awards or {}) do
            gone[a.id or a] = true
            seen[#seen + 1] = a
        end
    end
    for _, s in ipairs(list) do
        for _, a in ipairs(s.awards) do
            if not gone[a.id] then
                local b = best[a.id]
                if not b then order[#order + 1] = a.id end
                if not b or (a.changed or 0) > (b.changed or 0) then best[a.id] = a end
            end
        end
    end
    local out = {}
    for _, id in ipairs(order) do
        local a = best[id]
        if not same(a) then
            out[#out + 1] = a
            seen[#seen + 1] = a
        end
    end
    return out
end

local function byTime(a, b)
    if (a.t or 0) ~= (b.t or 0) then return (a.t or 0) < (b.t or 0) end
    return tostring(a.id) < tostring(b.id)
end

local cache
-- { raids = { every group without an own recording, as one raid }, no = { [raid] = its number where the night had several groups },
-- more = { [own raid] = a raid with the awards only others recorded }, byId }
local function view()
    local sessions = ns.Sessions()
    if cache and cache.gen == gen and cache.n == #sessions and cache.db == AmisiaDB.guildRaids and cache.active == ns.Active() then return cache end
    local g = store()
    local nights = {}
    local function add(s)
        local k = ("%s:%s"):format(tostring(s.date), tostring(s.instanceID or 0))
        nights[k] = nights[k] or {}
        table.insert(nights[k], s)
    end
    -- only what is shared too, so that every officer counts the same groups: a finished raid of this guild with an award
    for _, s in ipairs(sessions) do
        if s ~= ns.Active() and #(s.awards or {}) > 0 and not ns.OtherGuildRaid(s) and ofGuild(s) then add(s) end
    end
    for id, r in pairs(g.list) do if #r.a > 0 or #r.g > 0 then add(asRaid(id, r)) end end
    local out = { gen = gen, n = #sessions, db = AmisiaDB.guildRaids, active = ns.Active(), raids = {}, no = {}, more = {}, byId = {} }
    for _, list in pairs(nights) do
        -- the same order on every client that holds the same recordings
        local function first(s) return ns.SortedKeys(s.members or {})[1] or "" end
        table.sort(list, function(a, b)
            if (a.start or 0) ~= (b.start or 0) then return (a.start or 0) < (b.start or 0) end
            local x, y = a.lead or first(a), b.lead or first(b)
            if x ~= y then return x < y end
            return tostring(a.id) < tostring(b.id)
        end)
        local groups = {}
        for _, s in ipairs(list) do
            local names, home = namesOf(s.members or {}), nil
            for _, grp in ipairs(groups) do if sameGroup(grp.names, names) then home = grp break end end
            if not home then
                home = { names = names }
                groups[#groups + 1] = home
            end
            home[#home + 1] = s
        end
        -- a group whose every award was deleted is none
        for i = #groups, 1, -1 do if #union(groups[i]) == 0 then table.remove(groups, i) end end
        for no, grp in ipairs(groups) do
            local own, copies, mine = nil, {}, {}
            for _, s in ipairs(grp) do
                if s.foreign then copies[#copies + 1] = s else own, mine[#mine + 1] = own or s, s end
                if not s.foreign and #groups > 1 then out.no[s] = no end
            end
            -- the fullest copy names the recorder, the newest of equal ones
            table.sort(copies, function(a, b)
                if #a.awards ~= #b.awards then return #a.awards > #b.awards end
                if a.at ~= b.at then return a.at > b.at end
                return a.id < b.id
            end)
            if own then
                local extra = { id = "x:" .. own.id, foreign = true, of = own, date = own.date, zone = own.zone, instanceID = own.instanceID, start = own.start,
                                members = {}, awards = {}, gone = {} }
                for _, c in ipairs(copies) do for n, m in pairs(c.members) do extra.members[n] = extra.members[n] or m end end
                extra.awards = union(copies, mine)
                if #extra.awards > 0 then
                    table.sort(extra.awards, byTime)
                    out.more[own] = extra
                end
            elseif copies[1] then
                local raid = copies[1]
                for i = 2, #copies do
                    for n, m in pairs(copies[i].members) do raid.members[n] = raid.members[n] or m end
                end
                raid.awards = union(copies)
                table.sort(raid.awards, byTime)
                if #groups > 1 then out.no[raid] = no end
                out.raids[#out.raids + 1] = raid
                out.byId[raid.id] = raid
                for _, c in ipairs(copies) do out.byId[c.id] = raid end
            end
        end
    end
    table.sort(out.raids, function(a, b)
        if (a.start or 0) ~= (b.start or 0) then return (a.start or 0) > (b.start or 0) end
        return a.id < b.id
    end)
    cache = out
    return out
end

local function shown() return officer() and on() and type(AmisiaDB) == "table" end

-- The raids of the guild's other groups, newest first; {} for anyone but an officer.
function GR.Raids() return shown() and view().raids or {} end
function GR.ById(id) return shown() and view().byId[id] or nil end
-- The group's number of a raid where its night had several, else nil.
function GR.Number(s) return shown() and s ~= nil and view().no[s] or nil end
-- What other officers recorded of an own raid and this client did not: a read-only raid, or nil.
function GR.More(s) return shown() and s ~= nil and view().more[s] or nil end

-- The clock
local askAt, settleAt
local function soon()
    settleAt = now() + LIM.settle + ns.Spread(LIM.settleSpread, me())
end
-- a raid over: the own one goes out, and what was missed meanwhile is asked for (an offer that came in a boss fight cannot be read)
ns.Listen("RECORDING", function(_, old)
    if old then
        soon()
        askAt, settleAt = settleAt, nil
    end
end)
ns.Listen("DATA_CHANGED", function()
    gen = gen + 1
    if not (ns.Active and ns.Active()) and not settleAt and not askAt then soon() end
end)
ns.Listen("GUILD_DATA", function()
    want, pull, serve, cache = {}, nil, {}, nil
    soon()
end)

ns.OnEvent("PLAYER_LOGIN", function() askAt = now() + LIM.login + ns.Spread(LIM.loginSpread, me()) end)

function GR.Tick()
    if askAt and now() >= askAt and canTalk() then
        askAt = nil
        lookOver(function()
            local g = store()
            announce()
            if g and not (int(g.asked, 1) and time() - g.asked < LIM.askEvery and g.asked <= time()) then
                if ns.CommSend("HQ", { "?", allDigest() }, "GUILD", nil, { low = true, ttl = 300, when = canTalk, key = "HQ" }) then g.asked = time() end
            end
        end)
    elseif settleAt and now() >= settleAt and canTalk() then
        settleAt = nil
        lookOver(announce)
    end
    if next(want) or pull then nextPull() end
    serveOne()
end
C_Timer.NewTicker(2, ns.Perf.Wrap("Ticker RaidShare", function() GR.Tick() end))

function ns.GuildRaidsLoaded(root)
    if type(root.guildRaids) ~= "table" then return end
    store()
    GR.Prune()
    changed()
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.GuildRaidsLoaded(AmisiaDB) end
end)

table.insert(ns.SYNC_SETTINGS.items, { key = "sync.guildRaids", type = "toggle", officer = true, default = true,
    label = L["Vergaben mit den Offizieren der Gilde teilen"],
    tip = L["Jeder Offizier sieht auf der Seite Vergaben alle Raids der Gilde, auch die anderer Gruppen. Verschickt wird nach dem Raid, nur an Offiziere. Raids anderer zählen nicht für Plus-Eins und Punkte."] })
ns.RegisterSettings(ns.SYNC_SETTINGS)

GR._test = { want = function() return want end, build = build, check = check, digest = digest, look = function(fn) lookOver(fn or announce) end }
end)
