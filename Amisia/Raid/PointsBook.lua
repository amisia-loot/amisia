-- The points book of the guild (F-372, D-283, docs/specs/2026-12-25-punkte-abgleich.md): what makes the DKP/EPGP standings, the same at every
-- officer. AmisiaDB.points (one per guild, D-258) = { me = the recorder's mark, adj = corrections, raids = { [id] = record }, base = { dkp/epgp =
-- { asOf, by, list } } the start standing, reset = { t, on, at, by, floor } the last new start (on = 0: taken back; floor: the one before it),
-- cfg = { [setting] = { v, at, by } }, alts = { [lower alt] = { alt, main ("" = none), at } } }. Points.lua reckons with it. An entry counts when it
-- is newer than the start standing and than the last new start; what a new start covers is kept 30 days, so it can be taken back whole.
-- An own change goes at once to every officer online (a blob KB with p = 1). What got lost or was missed comes by comparing checksums and
-- fetching what differs, one week at a time. Names and reasons only go by whisper, only to officers:
--   KD ? <digest>                      GUILD (a change, the login) or WHISPER: my book
--   KD L                               WHISPER: which weeks do you hold?
--   KD W <part> <parts> <week:digest,...>  the answer
--   blob KG { w, k, s }                WHISPER: send me this week (0: start standing, settings, alts); k = 4 hex of every entry I hold of it,
--                                      made with the salt s, so only the missing ones come
--   blob KB { w, a, r, t, b, c, e, m } corrections, raid records, alts, start standings, settings; e = the last one of this answer, m = there is more
-- Several recordings of one raid (same night and instance, half of the smaller one's players in both) count once: per player the recorder
-- with the most (a raid cut in two gives its bonus once), per award the price set last; what one of them deleted costs nothing.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local PB = {}
ns.PointsBook = PB

local LIM = {
    raids = 400, adj = 3000, members = 80, costs = 200, gone = 400, alts = 2000, list = 1000,
    push = 0.3, pushTo = 12, pushes = 40, version = "2.170.0",   -- a change to the officers online; blobs taken unasked from one in a minute
    settle = 1, settleSpread = 1, quiet = 5, merged = 60, mergedSpread = 60, login = 40, loginSpread = 40, again = 1800,
    wait = 60, tries = 4, peers = 20, future = 600, undoDays = 30,
    perWeeks = 14, blobAdj = 60, blobRaids = 4, blobAlts = 150, answer = 3, rounds = 60, serveGap = 1, serveMax = 60,
}
PB.LIMITS = LIM

local WEEK = 604800
local KEY = "0000-00-06:"
local POOLS = { D = "dkp", E = "epgp", G = "epgp" }
local SYSTEMS = { dkp = true, epgp = true }
local SETTINGS = { "system", "raid", "boss", "onTime", "bench", "dkpMode", "sealed", "minBid", "bidStep", "price", "gpScale", "gpRef", "gpBase",
                   "minEp", "osPct", "pub" }
local KNOWN = {}
for _, k in ipairs(SETTINGS) do KNOWN[k] = true end
local MAX_SUM, MAX_AMOUNT = 9999999, 999999

local stats = { sent = 0, taken = 0, refused = 0 }
function PB.Stats() return stats end

local int = ns.Int
local function now() return GetTime() end
local function hex(v, n) return type(v) == "string" and #v == n and v:match("^[0-9a-f]+$") ~= nil end
local function nameOk(v) return type(v) == "string" and ns.PointsCleanName(v) == v end
local function textOk(v, max) return type(v) == "string" and #v <= max and not v:find("[%c|]") end
local function isList(v, max)
    if type(v) ~= "table" then return false end
    local n = 0
    for k in pairs(v) do
        if type(k) ~= "number" then return false end
        n = n + 1
    end
    return n <= max and n == #v
end
local function weekOf(t) return math.max(1, math.floor(t / WEEK)) end
local function limitTime() return ns.ServerTime() + LIM.future end

---------------------------------------------------------------------------
-- The saved table
---------------------------------------------------------------------------
local function shape(p)
    if not hex(p.me, 8) then p.me = ns.Checksum(("%s:%s:%s"):format(tostring({}), tostring(time()), tostring(math.random(0, 2147483647)))):sub(9, 16) end
    for _, k in ipairs({ "adj", "raids", "base", "alts", "cfg" }) do if type(p[k]) ~= "table" then p[k] = {} end end
    return p
end

local function book(make)
    if type(AmisiaDB) ~= "table" then return nil end
    if type(AmisiaDB.points) ~= "table" then
        if not make then return nil end
        AmisiaDB.points = {}
    end
    return shape(AmisiaDB.points)
end
PB.Book = book

local gen = 0                 -- grows with every change of the book
local dirtyAt                 -- when the own raids are looked over and the guild hears of the own changes
local pushing = false         -- a push is due
local push                    -- the own new entries to the officers online (below)
local function touched(own)
    gen = gen + 1
    if not own then return end
    dirtyAt = now() + LIM.settle + ns.Spread(LIM.settleSpread, ns.UnitFullName("player"))
    if not pushing then
        pushing = true
        C_Timer.After(LIM.push, function() push() end)
    end
end

-- The time up to which the start standing of sys holds everything (0: none).
local function startOf(p, sys)
    local b = p.base[sys]
    return type(b) == "table" and tonumber(b.asOf) or 0
end

-- The time of the new start in force (0: none): nothing up to then counts.
local function cutoff(p)
    local z = p.reset
    if type(z) ~= "table" then return 0 end
    return z.on == 1 and z.t or z.floor or 0
end

-- Whether the start standing already holds an entry of time t; x: the start standing that did not hold it (from the removed site).
local function held(p, sys, t, x)
    local s = startOf(p, sys)
    return t <= s and not (x ~= nil and x ~= 0 and x == s)
end

-- Whether an entry of time t counts; last: when a raid ended (a raid that ran during a new start counts whole).
local function counts(p, sys, t, x, last)
    return (last or t) > cutoff(p) and not held(p, sys, t, x)
end
PB.Counts = function(sys, t, x, last)
    local p = book()
    return p == nil or counts(p, sys, tonumber(t) or 0, x, last)
end

-- The start standing that counts, or nil.
function PB.Start(sys)
    local p = book()
    return p and startOf(p, sys) > cutoff(p) and p.base[sys] or nil
end

-- The first second a new entry may bear.
function PB.After(sys)
    local p = book(true)
    return math.max(math.floor(ns.ServerTime()), startOf(p, sys) + 1, cutoff(p) + 1)
end

---------------------------------------------------------------------------
-- Raid records
---------------------------------------------------------------------------
-- The id of raid s. rp.cut: this file is from before a crash and others know more of the raid, until rp.from: their record stays as the first part
-- of this recording, and what is recorded here is the next one (takeRaid).
local function idOf(p, s, cut)
    local n = cut or type(s.points) == "table" and s.points.cut
    local mark = n and n ~= 0 and ns.Checksum(p.me .. "|" .. n):sub(9, 16) or p.me
    return ns.Checksum(mark .. "|" .. tostring(s.id)):sub(5, 16)
end

-- Whether an own raid has a say in the points: not one deleted before a crash, nor one of no guild of ours.
local function live(rp) return rp ~= nil and not rp.dead and not rp.out end
PB.IsLive = live

local function hashOf(r)
    if r.del then return ns.Checksum("del\t" .. r.id):sub(9, 16) end
    local out = { r.w, r.p or "", r.d, r.i, r.z, r.t0, r.l, r.sys, r.o, r.oa, r.x }
    for _, m in ipairs(r.m) do out[#out + 1] = m[1] .. "\t" .. m[2] .. "\t" .. m[3] end
    for _, c in ipairs(r.c) do out[#out + 1] = table.concat(c, "\t") end
    out[#out + 1] = table.concat(r.g, ",")
    return ns.Checksum(table.concat(out, "\n")):sub(9, 16)
end

local function plain(v, max)
    v = ns.StripCodes(tostring(v or "")):gsub("[%c|]", "")
    return ns.CleanNote(v, max) or ""
end

-- Raid s as its record: m { character, points for being there, points for bosses }, c the prices { award, winner, item, seconds after the start, pool, price, price set, award
-- changed, by }, g the ids of awards that went, p the id of the first part when this is a later one of a recording cut by a crash. nil for a raid without a point system.
local function build(p, s)
    local rp = ns.PointsSession(s)
    if not rp or not SYSTEMS[rp.sys] or type(s.date) ~= "string" or not s.date:match("^%d%d%d%d%-%d%d%-%d%d$") then return nil end
    local t0 = math.floor(tonumber(s.start) or 0)
    if t0 < 1 then return nil end
    local r = { v = 1, id = idOf(p, s), w = p.me, p = rp.cut and idOf(p, s, 0) or nil, by = ns.UnitFullName("player") or "?", d = s.date, i = math.floor(tonumber(s.instanceID) or 0),
                z = plain(s.zone, 80), t0 = t0, l = math.max(t0, math.floor(tonumber(s.last) or t0)), sys = rp.sys, o = rp.off and 1 or 0, oa = math.floor(tonumber(rp.offAt) or (rp.off and 1) or 0),
                x = math.floor(tonumber(rp.x) or 0), m = {}, c = {}, g = {} }
    local sum = {}
    for name in pairs(s.members or {}) do if nameOk(name) then sum[name] = { 0, 0 } end end
    for _, e in ipairs(ns.PointsKit.earnings(s, { sys = rp.sys, cfg = rp.cfg }, true)) do
        if nameOk(e.char) then
            local x, i = sum[e.char] or { 0, 0 }, e.code == "B" and 2 or 1
            if i == 1 or e.t > (tonumber(rp.from) or 0) then x[i] = x[i] + math.floor(e.n) end
            sum[e.char] = x
        end
    end
    for _, name in ipairs(ns.SortedKeys(sum)) do if #r.m < LIM.members then r.m[#r.m + 1] = { name, sum[name][1], sum[name][2] } end end
    local gone = {}
    for _, a in ipairs(s.gone or {}) do if hex(a.id, 12) then gone[a.id] = true end end
    for _, a in ipairs(s.awards or {}) do
        local c = hex(a.id, 12) and rp.charges[a.id]
        if type(c) == "table" and int(c.n, 0, MAX_AMOUNT) and (c.p == "D" or c.p == "G") then
            if (a.to == nil or a.to == "player") and nameOk(a.name) then
                if #r.c < LIM.costs then
                    r.c[#r.c + 1] = { a.id, a.name, math.floor(tonumber(a.item) or 0), math.floor((tonumber(a.t) or t0) - t0), c.p, c.n,
                                      math.floor(tonumber(c.at) or 0), math.floor(tonumber(a.edited) or 0), nameOk(c.by) and c.by or "" }
                end
            else
                gone[a.id] = true
            end
        end
    end
    for _, id in ipairs(ns.SortedKeys(gone)) do if #r.g < LIM.gone then r.g[#r.g + 1] = id end end
    r.h = hashOf(r)
    return r
end

local SPAN = 400 * 86400
local function checkRaid(r)
    if type(r) ~= "table" or r.v ~= 1 or not hex(r.id, 12) or not SYSTEMS[r.sys] or not int(r.t0, 1, limitTime()) or not int(r.at, 1, limitTime()) or not int(r.l, r.t0, limitTime())
        or not int(r.x, 0, limitTime()) then return false end
    if r.del ~= nil then return r.del == 1 end
    if not hex(r.w, 8) or not (r.p == nil or hex(r.p, 12)) or not (nameOk(r.by) or r.by == "?") or type(r.d) ~= "string" or not r.d:match("^%d%d%d%d%-%d%d%-%d%d$") or not int(r.i, 0, 99999999) or not textOk(r.z, 80)
        or not (r.o == 0 or r.o == 1) or not int(r.oa, 0, limitTime())
        or not isList(r.m, LIM.members) or not isList(r.c, LIM.costs) or not isList(r.g, LIM.gone) then return false end
    local seen = {}
    for _, m in ipairs(r.m) do
        if not isList(m, 3) or not nameOk(m[1]) or seen[m[1]] or not int(m[2], 0, MAX_AMOUNT) or not int(m[3], 0, MAX_AMOUNT) then return false end
        seen[m[1]] = true
    end
    for _, c in ipairs(r.c) do
        if not isList(c, 9) or #c ~= 9 or not hex(c[1], 12) or seen[c[1]] or not nameOk(c[2]) or not int(c[3], 0, 9999999) or not int(c[4], -86400, SPAN)
            or not (c[5] == "D" or c[5] == "G") or not int(c[6], 0, MAX_AMOUNT) or not int(c[7], 0, limitTime()) or not int(c[8], 0, limitTime())
            or not (c[9] == "" or nameOk(c[9])) then return false end
        seen[c[1]] = true
    end
    for _, id in ipairs(r.g) do if not hex(id, 12) then return false end end
    return true
end

-- A raid with points that names no guild (the client did not know it yet): the guild in use when at least half of its players stand in the
-- roster, else nobody's, and it counts nowhere. Asked once, when the roster can be read.
local function claim(s)
    local rp = ns.PointsSession(s)
    if type(s.guild) == "string" and s.guild ~= "" then return not ns.OtherGuildRaid(s) end
    if not rp or rp.out then return false end
    local n, inside = 0, 0
    for name in pairs(s.members or {}) do
        local member = ns.IsVerifiedMember(name)
        if member == nil then return false end
        n = n + 1
        if member then inside = inside + 1 end
    end
    -- until now the standings took it for a raid of this guild
    gen = gen + 1
    if n > 0 and inside * 2 >= n then s.guild = ns.GuildDataName() return s.guild ~= nil end
    rp.out = true
    return false
end

local function put(p, r)
    local old = p.raids[r.id]
    r.at = math.max(math.floor(ns.ServerTime()), type(old) == "table" and (tonumber(old.at) or 0) + 1 or 1)
    p.raids[r.id] = r
end

-- Before raid s leaves the archive for age: its record stays, in the book of the raid's own guild.
function PB.Keep(s)
    local data = ns.GuildDataOf(s.guild)
    if not data or not live(ns.PointsSession(s)) then return end
    if type(data.points) ~= "table" then data.points = {} end
    local p = shape(data.points)
    local r = build(p, s)
    if not r then return end
    local old = p.raids[r.id]
    if not (type(old) == "table" and old.h == r.h) then put(p, r) end
    touched(data == AmisiaDB)
end

-- A raid deleted by hand: its record goes at every officer (another officer's recording of the same raid stays).
function PB.Drop(s)
    local rp = ns.PointsSession(s)
    local data = rp and ns.GuildDataOf(s.guild)
    if not data or type(data.points) ~= "table" or not SYSTEMS[rp.sys] then return end
    local p = shape(data.points)
    -- after a crash it stands in the book more than once
    for n = 0, tonumber(rp.cut) or 0 do
        local id = idOf(p, s, n)
        local old = p.raids[id]
        if old and not old.del then
            put(p, { v = 1, id = id, t0 = old.t0, l = old.l, x = old.x, sys = old.sys, del = 1 })
            p.raids[id].h = hashOf(p.raids[id])
            touched(data == AmisiaDB)
        end
    end
end

---------------------------------------------------------------------------
-- Several recordings of one raid
---------------------------------------------------------------------------
local function namesOf(r)
    local out, n = {}, 0
    for _, m in ipairs(r.m) do
        out[m[1]:lower()] = true
        n = n + 1
    end
    return out, n
end

-- One raid: at least half of the smaller one's players stand in the other.
local function alike(a, na, b, nb)
    local both = 0
    for name in pairs(a) do if b[name] then both = both + 1 end end
    return math.min(na, nb) > 0 and both * 2 >= math.min(na, nb)
end

-- The records of one night and instance as raids: the same on every client that holds the same records.
local function groups(list)
    table.sort(list, function(a, b)
        if a.t0 ~= b.t0 then return a.t0 < b.t0 end
        return a.id < b.id
    end)
    local out = {}
    for _, r in ipairs(list) do
        local names, n = namesOf(r)
        local home
        for _, g in ipairs(out) do if alike(names, n, g.names, g.n) then home = g break end end
        if not home then
            home = { names = names, n = n }
            out[#out + 1] = home
        end
        home[#home + 1] = r
    end
    return out
end

-- Whether record r counts: the last word on "Zählt für Punkte" for its recording (all parts of one cut by a crash) or another recorder's in the group.
local function isOff(r, grp)
    local best = r.oa > 0 and r or nil
    for _, o in ipairs(grp) do
        if (o.w ~= r.w or (o.p or o.id) == (r.p or r.id)) and o.oa > 0 and (not best or o.oa > best.oa or (o.oa == best.oa and o.o > best.o)) then best = o end
    end
    return best ~= nil and best.o == 1
end

local function costRows(grp)
    local gone, byId, rows = {}, {}, {}
    for _, r in ipairs(grp) do for _, id in ipairs(r.g) do gone[id] = true end end
    for _, r in ipairs(grp) do
        for _, c in ipairs(r.c) do
            if not gone[c[1]] then
                local e = byId[c[1]]
                if not e then
                    e = { id = c[1], name = c[2], item = c[3], t = r.t0 + c[4], pool = c[5], n = c[6], at = c[7], na = c[8], by = c[9], ws = {} }
                    byId[c[1]] = e
                    rows[#rows + 1] = e
                else
                    if c[7] > e.at or (c[7] == e.at and c[6] > e.n) then e.pool, e.n, e.at, e.by = c[5], c[6], c[7], c[9] end
                    if c[8] > e.na or (c[8] == e.na and c[2] < e.name) then e.name, e.na = c[2], c[8] end
                end
                e.ws[r.w] = true
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.t ~= b.t then return a.t < b.t end
        return a.id < b.id
    end)
    -- group loot: every recorder gave the same hand-out an id of its own
    local out = {}
    for _, e in ipairs(rows) do
        local twin
        for _, o in ipairs(out) do
            if o.item == e.item and o.pool == e.pool and o.name:lower() == e.name:lower() and math.abs(o.t - e.t) <= 600 then
                local shared = false
                for w in pairs(e.ws) do if o.ws[w] then shared = true end end
                if not shared then twin = o break end
            end
        end
        if twin then
            for w in pairs(e.ws) do twin.ws[w] = true end
            if e.at > twin.at then twin.n, twin.at, twin.by = e.n, e.at, e.by end
        else
            out[#out + 1] = e
        end
    end
    return out
end

-- What the records of one night make: earn { { name, n, w, by, t, z, from = the record that gave the bonus, recs = { [id] = true } those that count } }
-- of system sys and cost { { id, name, item, t, pool, n } }. A recorder's records of one raid are its parts: the bonus once, every boss.
function PB.Merge(list, sys)
    local earn, cost = {}, {}
    for _, grp in ipairs(groups(list)) do
        local parts, of = {}, {}
        for _, r in ipairs(grp) do
            if r.sys == sys and not isOff(r, grp) then
                parts[r.w] = parts[r.w] or {}
                of[r.w] = of[r.w] or { first = r, recs = {} }
                of[r.w].recs[r.id] = true
                for _, m in ipairs(r.m) do
                    local e = parts[r.w][m[1]] or { bonus = -1, boss = 0 }
                    if m[2] > e.bonus then e.bonus, e.from = m[2], r.id end
                    e.boss = e.boss + m[3]
                    parts[r.w][m[1]] = e
                end
            end
        end
        local best = {}
        for _, w in ipairs(ns.SortedKeys(parts)) do
            for name, e in pairs(parts[w]) do
                local b, n, o = best[name], e.bonus + e.boss, of[w]
                if not b or n > b.n or (n == b.n and w == PB.Me()) then
                    best[name] = { name = name, n = n, w = w, by = o.first.by, t = o.first.t0, z = o.first.z, from = e.from, recs = o.recs }
                end
            end
        end
        for _, name in ipairs(ns.SortedKeys(best)) do if best[name].n ~= 0 then earn[#earn + 1] = best[name] end end
        for _, x in ipairs(costRows(grp)) do
            if POOLS[x.pool] == sys then
                x.z = grp[1].z
                cost[#cost + 1] = x
            end
        end
    end
    return earn, cost
end

function PB.Me()
    local p = book()
    return p and p.me
end

local cache = {}
-- The other officers' records by night ("date:instance"), those of raids this client keeps itself left out.
function PB.Nights()
    local p = book()
    local sessions = ns.Sessions()
    if cache.nights and cache.p == p and cache.gen == gen and cache.n == #sessions and cache.last == sessions[#sessions] then return cache.nights end
    local own, nights = {}, {}
    if p and next(p.raids) ~= nil then
        for _, s in ipairs(sessions) do own[idOf(p, s)] = true end
        for id, r in pairs(p.raids) do
            if not r.del and not own[id] and counts(p, r.sys, r.t0, r.x, r.l) then
                local k = ("%s:%d"):format(r.d, r.i)
                nights[k] = nights[k] or {}
                table.insert(nights[k], r)
            end
        end
    end
    cache = { p = p, gen = gen, n = #sessions, last = sessions[#sessions], nights = nights, merged = {}, live = {} }
    return nights
end

-- A night as raids: the other officers' records and the own recordings mine; upto: only what began until then. Kept until something changes,
-- but for the raid that runs. Returns earn, cost (PB.Merge) and of = { [record id] = own raid }.
function PB.Night(key, sys, mine, upto)
    local nights = PB.Nights()
    local keep = not upto
    for _, s in ipairs(mine or {}) do if s == ns.Active() then keep = false end end
    local k = key .. sys
    local a = keep and cache.merged[k]
    if not a then
        local list, of = {}, {}
        for _, r in ipairs(nights[key] or {}) do if not upto or r.t0 <= upto then list[#list + 1] = r end end
        for _, s in ipairs(mine or {}) do
            local r = PB.Live(s)
            if r then list[#list + 1], of[r.id] = r, s end
        end
        local earn, cost = PB.Merge(list, sys)
        a = { earn, cost, of }
        if keep then cache.merged[k] = a end
    end
    return a[1], a[2], a[3]
end

function PB.Live(s)
    local p = book(true)
    if not p then return nil end
    if s == ns.Active() then return build(p, s) end
    PB.Nights()
    local r = cache.live[s]
    if r == nil then
        r = build(p, s) or false
        cache.live[s] = r
    end
    return r or nil
end

-- Grows with every change that can move a standing.
function PB.Gen() return gen end

-- Whether a raid is over and lies before the last new start: entering the instance again begins a new recording.
function PB.Closed(s)
    local p = book()
    return p ~= nil and type(s.points) == "table" and (tonumber(s.last) or 0) <= cutoff(p)
end

---------------------------------------------------------------------------
-- Keeping: what the start standing holds goes, very long books are folded into it
---------------------------------------------------------------------------
local DAY = 86400
local function prune(p)
    local z = type(p.reset) == "table" and p.reset or nil
    -- gone for good: held by the start standing, before the last but one new start, or 30 days under a new start
    local gone = z and (z.on == 1 and ns.ServerTime() - z.t > LIM.undoDays * DAY and z.t or z.floor) or 0
    local keep = {}
    for _, e in ipairs(p.adj) do if e.t > gone and not held(p, POOLS[e.pool], e.t, e.x) then keep[#keep + 1] = e end end
    if #keep ~= #p.adj then p.adj = keep end
    for id, r in pairs(p.raids) do if r.l <= gone or held(p, r.sys, r.t0, r.x) then p.raids[id] = nil end end
    for sys in pairs(SYSTEMS) do if startOf(p, sys) > 0 and startOf(p, sys) <= gone then p.base[sys] = nil end end
end

local function rowsOf(map)
    local out = {}
    for _, key in ipairs(ns.SortedKeys(map)) do
        local e = map[key]
        if (e.a ~= 0 or e.b ~= 0) and nameOk(e.name) and #out < LIM.list then out[#out + 1] = { e.name, e.a, e.b } end
    end
    return out
end

local function listOf(rows)
    local out = {}
    for _, r in ipairs(rows) do out[r[1]:lower()] = { name = r[1], a = r[2], b = r[3] } end
    return out
end

local function fold(p)
    -- not while a new start can be taken back
    local z = p.reset
    if type(z) == "table" and z.on == 1 and ns.ServerTime() - z.t <= LIM.undoDays * DAY then return end
    local times = {}
    if #p.adj > LIM.adj then
        for _, e in ipairs(p.adj) do times[#times + 1] = e.t end
    elseif ns.Count(p.raids) > LIM.raids then
        for _, r in pairs(p.raids) do times[#times + 1] = r.t0 end
    else
        return
    end
    table.sort(times)
    local t = times[math.ceil(#times / 4)]
    -- never between two recordings of one night: the later one would count again
    local last, moved = {}, true
    for _, r in pairs(p.raids) do
        local k = r.d and r.d .. ":" .. r.i
        if k then last[k] = math.max(last[k] or 0, r.t0) end
    end
    while moved do
        moved = false
        for _, r in pairs(p.raids) do
            local k = r.d and r.d .. ":" .. r.i
            if k and r.t0 <= t and last[k] > t then t, moved = last[k], true end
        end
    end
    local new = {}
    for sys in pairs(SYSTEMS) do
        if startOf(p, sys) < t then new[sys] = { asOf = t, by = ns.UnitFullName("player") or "?", list = listOf(rowsOf(ns.PointsKit.standings(sys, t))) } end
    end
    for sys, b in pairs(new) do p.base[sys] = b end
    prune(p)
    touched(true)
end

---------------------------------------------------------------------------
-- The officer's own changes
---------------------------------------------------------------------------
function PB.Changed() touched(true) end

-- A new start for the whole guild: everybody at 0. undo takes the last one back: everything it covered counts again, at every officer.
function PB.NewStart(undo)
    if undo and not PB.CanUndo() then return false end
    local p = book(true)
    local z = type(p.reset) == "table" and p.reset or nil
    local t = math.floor(ns.ServerTime())
    -- the own raids that are over lie before it, also with a clock some minutes ahead
    for _, s in ipairs(ns.Sessions()) do
        local last = math.floor(tonumber(s.last) or 0)
        if s ~= ns.Active() and type(s.points) == "table" and last > t and last - t <= LIM.future / 2 then t = last end
    end
    local at = math.max(t, z and z.at + 1 or 1)
    p.reset = { t = undo and z.t or t, on = undo and 0 or 1, at = at, by = ns.UnitFullName("player") or "?", floor = undo and z.floor or cutoff(p) }
    p.shared = nil
    prune(p)
    touched(true)
    return true
end

function PB.CanUndo()
    local p = book()
    local z = p and p.reset
    return type(z) == "table" and z.on == 1 and ns.ServerTime() - z.t <= LIM.undoDays * DAY
end

-- An alt set (main) or taken off the list ("").
function PB.NoteAlt(alt, main)
    local p = book(true)
    if not p then return end
    local old = p.alts[alt:lower()]
    p.alts[alt:lower()] = { alt = alt, main = main or "", at = math.max(math.floor(ns.ServerTime()), type(old) == "table" and (tonumber(old.at) or 0) + 1 or 1) }
    touched(true)
end

-- The guild's settings on this client; without one of the guild its default (all: after a change of the guild).
local applying = false
local function applyCfg(p, all)
    local by
    applying = true
    for _, k in ipairs(SETTINGS) do
        local path = "points." .. k
        local e = p and p.cfg[k]
        if type(e) == "table" then
            if e.v ~= ns.Get(path) and ns.Set(path, e.v) then by = e.by end
        elseif all and ns.SettingItem(path) and ns.Get(path) ~= ns.SettingItem(path).default then
            ns.Reset(path)
        end
    end
    applying = false
    return by
end

-- An officer's own change: one time per setting, sent when a slider has come to rest.
local changedCfg
local function commitCfg()
    local list = changedCfg
    changedCfg = nil
    local p = list and ns.MayOfficerView() and book(true)
    if not p then return end
    for k in pairs(list) do
        local old = p.cfg[k]
        p.cfg[k] = { v = ns.Get("points." .. k), at = math.max(math.floor(ns.ServerTime()), type(old) == "table" and old.at + 1 or 1), by = ns.UnitFullName("player") or "?" }
    end
    touched(true)
end

local settle
ns.Listen("SETTING", function(path)
    if applying or type(path) ~= "string" then return end
    local key = path:match("^points%.(%w+)$")
    if not KNOWN[key] then return end
    -- "Alle zurücksetzen" of a section or of all: the guild's settings are not this client's to reset
    if ns.resetting then
        local p = book()
        if p and next(p.cfg) ~= nil and not settle then
            settle = true
            C_Timer.After(0, function()
                settle = nil
                if applyCfg(book()) then ns.msg(L["Die Punkte-Einstellungen gehören der Gilde und bleiben."]) end
            end)
        end
        return
    end
    if not ns.MayOfficerView() then return end
    if not changedCfg then
        changedCfg = {}
        C_Timer.After(1, commitCfg)
    end
    changedCfg[key] = true
end)

---------------------------------------------------------------------------
-- Checksums per week
---------------------------------------------------------------------------
local function baseHash(b)
    local out = {}
    for _, r in ipairs(rowsOf(b.list)) do out[#out + 1] = table.concat(r, "\t") end
    return ns.Checksum(table.concat(out, "\n")):sub(9, 16)
end

-- The entries of the book, of one week or all: { w, text (what the checksums are made of), field, row() }.
local function entries(p, wk)
    local out = {}
    local function add(w, text, field, row) if wk == nil or w == wk then out[#out + 1] = { w = w, text = text, field = field, row = row } end end
    if wk == nil or wk == 0 then
        for _, sys in ipairs({ "dkp", "epgp" }) do
            local b = p.base[sys]
            if startOf(p, sys) > cutoff(p) then
                add(0, ("b%s%d%s"):format(sys, b.asOf, baseHash(b)), "b", function()
                    return { sys = sys, asOf = b.asOf, by = nameOk(b.by) and b.by or "?", list = rowsOf(b.list) }
                end)
            end
        end
        local z = p.reset
        if type(z) == "table" then
            add(0, ("z%d\t%d\t%d\t%d"):format(z.t, z.on, z.at, z.floor), "z", function()
                return { t = z.t, on = z.on, at = z.at, floor = z.floor, by = nameOk(z.by) and z.by or "?" }
            end)
        end
        for _, k in ipairs(SETTINGS) do
            local e = p.cfg[k]
            if e then add(0, ("c%s\t%s\t%d"):format(k, tostring(e.v), e.at), "c", function() return { k, e.v, e.at, nameOk(e.by) and e.by or "?" } end) end
        end
        for _, low in ipairs(ns.SortedKeys(p.alts)) do
            local e = p.alts[low]
            add(0, ("t%s\t%s\t%d"):format(low, e.main, e.at), "t", function() return { e.alt, e.main, e.at } end)
        end
    end
    if wk ~= 0 then
        -- only what counts: what a new start covers waits here in silence
        for _, e in ipairs(p.adj) do
            if counts(p, POOLS[e.pool], e.t, e.x) then
                add(weekOf(e.t), "a" .. e.id, "a", function() return { e.id, e.name, e.pool, e.n, e.t, nameOk(e.by) and e.by or "?", e.reason or "", e.x or 0 } end)
            end
        end
        for _, id in ipairs(ns.SortedKeys(p.raids)) do
            local r = p.raids[id]
            if counts(p, r.sys, r.t0, r.x, r.l) then add(weekOf(r.t0), "r" .. id .. r.h, "r", function() return r end) end
        end
    end
    return out
end

PB.Entries = entries

local sums = {}
-- { [week] = 8 hex }, and one digest over all.
local function weeks(p)
    if sums.p == p and sums.gen == gen then return sums.w, sums.all end
    local parts = {}
    for _, e in ipairs(entries(p)) do
        parts[e.w] = parts[e.w] or {}
        table.insert(parts[e.w], e.text)
    end
    local w, all = {}, {}
    for k, list in pairs(parts) do
        table.sort(list)
        w[k] = ns.Checksum(table.concat(list, "\n")):sub(9, 16)
    end
    for _, k in ipairs(ns.SortedKeys(w)) do all[#all + 1] = k .. w[k] end
    sums = { p = p, gen = gen, w = w, all = ns.Checksum(table.concat(all, ",")):sub(9, 16) }
    return sums.w, sums.all
end

local function digest(p) return (select(2, weeks(p))) end
function PB.Digest()
    local p = book()
    return p and digest(p)
end

---------------------------------------------------------------------------
-- Taking what another officer sent: one bad entry falls, the others count
---------------------------------------------------------------------------
local function takeAdj(p, r)
    if not isList(r, 8) or #r ~= 8 or not hex(r[1], 12) or not nameOk(r[2]) or not POOLS[r[3]] or not int(r[4], -MAX_AMOUNT, MAX_AMOUNT) or r[4] == 0
        or not int(r[5], 1, limitTime()) or not (r[6] == "?" or nameOk(r[6])) or type(r[7]) ~= "string" or r[7]:find("|", 1, true) or ns.CleanNote(r[7], 80) ~= r[7]
        or not int(r[8], 0, limitTime()) then return nil end
    if held(p, POOLS[r[3]], r[5], r[8]) then return false end
    for _, e in ipairs(p.adj) do if e.id == r[1] then return false end end
    local at = #p.adj + 1
    while at > 1 and p.adj[at - 1].t > r[5] do at = at - 1 end
    table.insert(p.adj, at, { id = r[1], name = r[2], pool = r[3], n = r[4], t = r[5], by = r[6], reason = r[7], x = r[8] ~= 0 and r[8] or nil })
    return true
end

-- What another officer said later about the same raid, taken into the own recording: the prices (so the page Vergaben shows them) and
-- whether it counts.
local function adopt(r)
    for _, s in ipairs(ns.Sessions()) do
        local rp = s.date == r.d and (tonumber(s.instanceID) or 0) == r.i and ns.PointsSession(s)
        local names, n = {}, 0
        for name in pairs(rp and s.members or {}) do names[name:lower()], n = true, n + 1 end
        if rp and alike(names, n, namesOf(r)) then
            local said = r.oa > (tonumber(rp.offAt) or 0)
            if said then rp.off, rp.offAt = r.o == 1 or nil, r.oa end
            for _, c in ipairs(r.c) do
                local own = rp.charges[c[1]]
                if type(own) == "table" and c[7] > (tonumber(own.at) or 0) then
                    said = ns.PointsTakeCharge(s, c[1], c[5], c[6], c[7], c[9] ~= "" and c[9] or nil) or said
                end
            end
            -- the own record is another one now: the others hear of it
            if said then touched(true) end
        end
    end
end

-- Whether version a of a record is newer than b: a deletion for good, else the recording that goes further, else the later change.
local function newer(a, b)
    if (a.del or 0) ~= (b.del or 0) then return a.del == 1 end
    if a.del then return false end
    if a.l ~= b.l then return a.l > b.l end
    if a.at ~= b.at then return a.at > b.at end
    return a.h > b.h
end

local function takeRaid(p, r)
    if not checkRaid(r) then return nil end
    if held(p, r.sys, r.t0, r.x) then return false end
    r.h = hashOf(r)
    local old = p.raids[r.id]
    for _, s in ipairs(ns.Sessions()) do
        if idOf(p, s) == r.id then
            -- an own raid as others have it, newer than here: this file is from before a crash
            local rp = ns.PointsSession(s)
            local mine = type(old) == "table" and old or build(p, s)
            -- the raid that runs grows here: only its last saved record compares, and without one this file never knew of the others'
            if s == ns.Active() and type(old) ~= "table" then mine = { l = 0, h = "" } end
            if not live(rp) or not mine or mine.h == r.h then return false end
            mine.at = mine.at or 1
            if not newer(r, mine) then return false end
            if r.del then
                rp.dead = true
            else
                -- the record stays as the first part; the next one adds the bosses after it. Parts a crash lost here as well are behind it already.
                rp.from = math.max(tonumber(rp.from) or 0, r.l)
                repeat
                    rp.cut = (tonumber(rp.cut) or 0) + 1
                    local part = p.raids[idOf(p, s)]
                    if type(part) == "table" then rp.from = math.max(rp.from, tonumber(part.l) or 0) end
                until type(part) ~= "table"
                adopt(r)
            end
            p.raids[r.id] = r
            touched(true)
            return true
        end
    end
    if type(old) == "table" and old.h == r.h then
        old.at = math.max(old.at, r.at)
        return false
    end
    if type(old) == "table" and not newer(r, old) then return false end
    p.raids[r.id] = r
    if not r.del then adopt(r) end
    return true
end

local function takeAlt(p, r)
    if not isList(r, 3) or #r ~= 3 or not nameOk(r[1]) or not (r[2] == "" or nameOk(r[2])) or not int(r[3], 1, limitTime()) then return nil end
    local low = r[1]:lower()
    local old = p.alts[low]
    if type(old) == "table" and (old.at > r[3] or (old.at == r[3] and old.main >= r[2])) then return false end
    if not old and ns.Count(p.alts) >= LIM.alts then return false end
    p.alts[low] = { alt = r[1], main = r[2], at = r[3] }
    return true
end

local function takeBase(p, r, name)
    if type(r) ~= "table" or not SYSTEMS[r.sys] or not int(r.asOf, 1, limitTime()) or not (r.by == "?" or nameOk(r.by)) or not isList(r.list, LIM.list) then return nil end
    local seen = {}
    for _, x in ipairs(r.list) do
        if not isList(x, 3) or not nameOk(x[1]) or seen[x[1]:lower()] or not int(x[2], -MAX_SUM, MAX_SUM) or not int(x[3], -MAX_SUM, MAX_SUM) then return nil end
        seen[x[1]:lower()] = true
    end
    local new = { asOf = r.asOf, by = r.by, list = listOf(r.list) }
    local own = startOf(p, r.sys)
    if r.asOf < own or (r.asOf == own and baseHash(new) <= baseHash(p.base[r.sys])) then return false end
    p.base[r.sys] = new
    prune(p)
    return true
end

local function takeCfg(p, r)
    if not isList(r, 4) or #r ~= 4 or not KNOWN[r[1]] or not int(r[3], 1, limitTime()) or not (r[4] == "?" or nameOk(r[4])) then return nil end
    local v = r[2]
    if not ((type(v) == "number" and v == v and math.abs(v) <= 1000000) or type(v) == "boolean" or (type(v) == "string" and #v <= 16 and textOk(v, 16))) then return nil end
    local old = p.cfg[r[1]]
    if type(old) == "table" and (old.at > r[3] or (old.at == r[3] and tostring(old.v) >= tostring(v))) then return false end
    p.cfg[r[1]] = { v = v, at = r[3], by = r[4] }
    return true
end

-- A new start, or one taken back.
local function takeReset(p, r, name)
    if type(r) ~= "table" or not int(r.t, 1, limitTime()) or not (r.on == 0 or r.on == 1) or not int(r.at, r.t, limitTime()) or not int(r.floor, 0, r.t)
        or not (r.by == "?" or nameOk(r.by)) then return nil end
    local z = type(p.reset) == "table" and p.reset or nil
    if z and (z.at > r.at or (z.at == r.at and (z.on > r.on or (z.on == r.on and z.t >= r.t)))) then return false end
    local was = cutoff(p)
    p.reset = { t = r.t, on = r.on, at = r.at, floor = r.floor, by = r.by }
    local who = r.by ~= "?" and r.by or name
    if cutoff(p) > was then
        ns.msg(L["%s hat die Punkte der Gilde neu begonnen."]:format(who))
    elseif cutoff(p) < was then
        ns.msg(L["%s hat den alten Punktestand der Gilde zurückgeholt."]:format(who))
    end
    prune(p)
    return true
end

local known                   -- { [entry text] = true } what the other officers were sent or sent here; nil before the first look
local function knowAll()
    local p = book()
    known = {}
    for _, e in ipairs(p and PB.Entries(p) or {}) do known[e.text] = true end
end

local function take(tbl, name)
    -- an own change still on its way goes first: afterwards everything here counts as known
    commitCfg()
    if pushing then push() end
    local p = book(true)
    local any, alts, cfg = false, false, false
    local function each(list, max, fn)
        if list == nil then return end
        if not isList(list, max) then stats.refused = stats.refused + 1 return end
        for _, r in ipairs(list) do
            local ok = fn(p, r, name)
            if ok == nil then stats.refused = stats.refused + 1 elseif ok then
                any = true
                stats.taken = stats.taken + 1
                if fn == takeAlt then alts = true elseif fn == takeCfg then cfg = true end
            end
        end
    end
    -- the start standing first: what it holds is not taken
    each(tbl.z, 1, takeReset)
    each(tbl.b, 2, takeBase)
    each(tbl.c, #SETTINGS, takeCfg)
    each(tbl.t, LIM.blobAlts, takeAlt)
    each(tbl.a, LIM.blobAdj, takeAdj)
    each(tbl.r, LIM.blobRaids, takeRaid)
    if not any then return false end
    touched(false)
    if cfg then
        local by = applyCfg(p)
        if by then ns.msg(L["Punkte-Einstellungen von %s übernommen: %s."]:format(by ~= "?" and by or name, ns.PointsSystemName(ns.Get("points.system")))) end
    end
    if alts and ns.AltsFromBook then ns.AltsFromBook(p.alts) end
    knowAll()
    fold(p)
    ns.Fire("POINTS")
    if ns.RefreshSoon then ns.RefreshSoon() end
    return true
end

---------------------------------------------------------------------------
-- The own raids into the book, one a step
---------------------------------------------------------------------------
local running, again = false, false
local function lookOver(done)
    if running then again = true return end
    local p = book()
    if not p or not ns.GuildDataReady() or not ns.SelfIsOfficer(true) then return end
    running = true
    local list, i = {}, 0
    for _, s in ipairs(ns.Sessions()) do if s ~= ns.Active() and live(ns.PointsSession(s)) then list[#list + 1] = s end end
    local step
    step = function()
        i = i + 1
        local s = list[i]
        if not s or p ~= AmisiaDB.points then
            running = false
            if again then again = false lookOver(done) elseif done then done() end
            return
        end
        if s ~= ns.Active() and claim(s) then
            local r = build(p, s)
            local old = r and p.raids[r.id]
            if type(old) == "table" and old.del then
                ns.PointsSession(s).dead = true
                gen = gen + 1
            elseif r and not held(p, r.sys, r.t0, r.x) and not (type(old) == "table" and old.h == r.h) then
                put(p, r)
                gen = gen + 1
            end
        end
        C_Timer.After(0.03, step)
    end
    step = ns.Perf.Wrap("Timer PointsBook", step)
    step()
end

---------------------------------------------------------------------------
-- The exchange
---------------------------------------------------------------------------
local function on() return ns.Get("points.book") ~= false end
local function canTalk()
    return AmisiaDB ~= nil and on() and ns.CommAvailable() and ns.CommPacking() and ns.GuildDataReady() and not ns.CommHeld() and ns.SelfIsOfficer(true)
        and not ns.InBattlefield()
end
PB.CanTalk = canTalk

-- Whether there is anything to compare: a guild that rolls stays silent.
local function hasBook(p)
    return p ~= nil and (#p.adj > 0 or next(p.raids) ~= nil or next(p.base) ~= nil or next(p.alts) ~= nil or next(p.cfg) ~= nil or type(p.reset) == "table")
end

local EMPTY = "00000000"
local function own()
    local p = book()
    return hasBook(p) and digest(p) or EMPTY
end

local peers, order = {}, {}      -- [lower name] = { name, d = digest heard }, and their order
local job                        -- { name, low, state "L"/"W", at, weeks, seen, parts, wk }
local told = {}                  -- [lower name] = the own digest last told by whisper
local toldGuild
local heard = {}                 -- [lower name] = true: his Amisia speaks of the book
local synced                     -- { name, at } the last officer whose book is the same

function PB.Status() return synced end

local function send(fields, chan, target, key)
    return ns.CommSend("KD", fields, chan, target, { low = true, ttl = 120, when = canTalk, key = key })
end

local function announce()
    local d = own()
    if send({ "?", d }, "GUILD", nil, "KD?") then toldGuild = d end
end

local function finish(low)
    peers[low] = nil
    for i, n in ipairs(order) do if n == low then table.remove(order, i) break end end
    if job and job.low == low then job = nil end
end

-- After a peer's weeks are in: the same now, or this client holds more, which it tells him once.
local function settled(low)
    local e = peers[low]
    if e then
        local d = own()
        if d == e.d then
            synced = { name = e.name, at = time() }
            if toldGuild == nil then toldGuild = d end
        elseif told[low] ~= d then
            told[low] = d
            send({ "?", d }, "WHISPER", e.name, "KD?" .. low)
        end
    end
    finish(low)
    if toldGuild ~= own() and not dirtyAt then dirtyAt = now() + LIM.merged + ns.Spread(LIM.mergedSpread, ns.UnitFullName("player")) end
end

-- The mark of an entry in a request: short, and another one with another salt, so two alike are only so once.
local function mark(salt, text) return ns.Checksum(salt .. text):sub(13, 16) end

local function pull()
    local p = book(true)
    job.salt = tostring(math.random(0, 999))
    job.at, job.round, job.got = now(), job.round + 1, false
    local marks = {}
    for _, e in ipairs(entries(p, job.wk)) do marks[#marks + 1] = mark(job.salt, e.text) end
    return ns.CommSendBlob("KG", KEY .. job.wk, { w = job.wk, s = job.salt, k = table.concat(marks) }, "WHISPER", job.name, { low = true, ttl = 50, when = canTalk, key = "KG" })
end

local function nextWeek()
    local p = book(true)
    local mine = weeks(p)
    while #job.weeks > 0 do
        local w = table.remove(job.weeks, 1)
        if mine[w.w] ~= w.h then
            job.state, job.wk, job.at = "W", w.w, now()
            job.round = 0
            if pull() then return end
            finish(job.low)
            return
        end
    end
    settled(job.low)
end

local function work()
    if job and now() - job.at > LIM.wait and job.state == "W" and #job.weeks > 0 then
        -- a week that does not come holds up no other
        job.failed = true
        nextWeek()
        return
    elseif job and now() - job.at > LIM.wait then
        -- no answer or a part lost: again after the others, a few times (what came is kept)
        local low, e = job.low, peers[job.low]
        finish(low)
        if e and (e.tries or 0) < LIM.tries then
            e.tries = (e.tries or 0) + 1
            peers[low], order[#order + 1] = e, low
        end
    end
    if job or not order[1] or not canTalk() then return end
    while order[1] do
        local low = order[1]
        local e = peers[low]
        if e.d == own() then
            settled(low)
        else
            job = { name = e.name, low = low, state = "L", at = now(), weeks = {}, seen = {} }
            if ns.CommSend("KD", { "L" }, "WHISPER", e.name, { low = true, ttl = 50, when = canTalk, key = "KDL" }) then return end
            finish(low)
        end
    end
end

local serve = {}
-- One open request per officer: a newer one takes the place of the old.
local function ask(name, what, req)
    local low = name:lower()
    for _, e in ipairs(serve) do if e.low == low then e.what, e.req = what, req return end end
    if #serve < LIM.serveMax then serve[#serve + 1] = { name = name, low = low, what = what, req = req } end
end

ns.CommOn("KD", function(sender, f, chan)
    if (chan ~= "GUILD" and chan ~= "WHISPER") or not on() then return end
    local name = ns.TrustName(sender)
    if not name or not ns.SelfIsOfficer(true) then return end
    ns.TrustWait(name, "officer", function(ok)
        if not ok then return end
        local low = name:lower()
        heard[low] = true
        if f[1] == "?" then
            local d = f[2]
            if d == own() then
                if d ~= EMPTY then synced = { name = name, at = time() } end
                if chan == "GUILD" then toldGuild = d end   -- said for me too
                if job and job.low ~= low or not job then finish(low) end
                return
            end
            -- an empty book: he is told, nothing to fetch there
            if d == EMPTY then
                local mine = own()
                if told[low] ~= mine or chan == "GUILD" then
                    told[low] = mine
                    C_Timer.After(1 + ns.Spread(8, ns.UnitFullName("player")), function() if canTalk() then send({ "?", own() }, "WHISPER", name, "KD?" .. low) end end)
                end
                return
            end
            if not peers[low] then
                if #order >= LIM.peers then return end
                order[#order + 1] = low
            end
            peers[low] = { name = name, d = d }
        elseif f[1] == "L" and chan == "WHISPER" then
            ask(name, "L")
        elseif f[1] == "W" and chan == "WHISPER" and job and job.low == low and job.state == "L" then
            local part, parts = tonumber(f[2]), tonumber(f[3])
            if job.seen[part] then return end
            job.seen[part], job.at = true, now()
            for w, h in (f[4] or ""):gmatch("(%d+):(%x+)") do job.weeks[#job.weeks + 1] = { w = tonumber(w), h = h } end
            if ns.Count(job.seen) >= parts then
                -- the start standing, settings and alts first, then the newest week
                table.sort(job.weeks, function(a, b)
                    if (a.w == 0) ~= (b.w == 0) then return a.w == 0 end
                    return a.w > b.w
                end)
                nextWeek()
            end
        end
    end)
end)

ns.CommOnBlob("KG", function(sender, tbl, chan)
    if chan ~= "WHISPER" or not on() or type(tbl) ~= "table" or not int(tbl.w, 0, 99999) or type(tbl.s) ~= "string" or #tbl.s > 3 or type(tbl.k) ~= "string"
        or #tbl.k % 4 ~= 0 or #tbl.k > 4 * (LIM.adj + LIM.raids + LIM.alts) then return end
    local name = ns.TrustName(sender)
    if not name or not ns.SelfIsOfficer(true) then return end
    ns.TrustWait(name, "officer", function(ok) if ok then ask(name, "W", tbl) end end)
end)

local pushedBy = {}              -- [lower name] = { GetTime() of each blob taken unasked }
ns.CommOnBlob("KB", function(sender, tbl, chan)
    local name = ns.TrustName(sender)
    if type(tbl) == "table" and tbl.p == 1 then
        if chan ~= "WHISPER" or not on() or not name or not ns.SelfIsOfficer(true) then return end
        ns.TrustWait(name, "officer", function(ok)
            if not ok or not ns.GuildDataReady() then return end
            local low, t, keep = name:lower(), now(), {}
            for _, x in ipairs(pushedBy[low] or {}) do if t - x < 60 then keep[#keep + 1] = x end end
            pushedBy[low] = keep
            if #keep >= LIM.pushes then return end
            keep[#keep + 1] = t
            heard[low] = true
            take(tbl, name)
        end)
        return
    end
    if chan ~= "WHISPER" or not on() or not name or not job or job.low ~= name:lower() or job.state ~= "W" or type(tbl) ~= "table" or tbl.w ~= job.wk then return end
    ns.TrustWait(name, "officer", function(ok)
        if not ok or not job or job.low ~= name:lower() or not ns.SelfIsOfficer(true) or not ns.GuildDataReady() then return end
        job.at = now()
        if take(tbl, name) and job then job.got = true end
        if not job or tbl.e ~= 1 then return end
        -- more of this week: asked for again with what is held now
        if tbl.m == 1 and job.got and job.round < LIM.rounds then
            if not pull() then finish(job.low) end
        else
            nextWeek()
        end
    end)
end)

local function sendWeeks(name)
    local w = weeks(book(true))
    local keys = ns.SortedKeys(w)
    local parts = math.max(1, math.ceil(#keys / LIM.perWeeks))
    for i = 1, parts do
        local list = {}
        for k = (i - 1) * LIM.perWeeks + 1, math.min(#keys, i * LIM.perWeeks) do list[#list + 1] = keys[k] .. ":" .. w[keys[k]] end
        send({ "W", tostring(i), tostring(parts), #list > 0 and table.concat(list, ",") or "-" }, "WHISPER", name, "KDW" .. i .. name:lower())
    end
end

-- Entries cut into blobs, LIM.answer of them at most; true when there are more.
local PER = { z = 1, b = 1, c = #SETTINGS, t = LIM.blobAlts, a = LIM.blobAdj, r = LIM.blobRaids }
local function cut(list, w)
    local out, last = {}, nil
    for _, e in ipairs(list) do
        if not last or not last[e.field] or #last[e.field] >= PER[e.field] then
            if #out >= LIM.answer then return out, true end
            last = { w = w, [e.field] = {} }
            out[#out + 1] = last
        end
        table.insert(last[e.field], e.row())
    end
    return out, false
end

-- What the asker lacks of a week.
local function pack(p, req)
    local has, list = {}, {}
    for m in req.k:gmatch("....") do has[m] = true end
    for _, e in ipairs(entries(p, req.w)) do if not has[mark(req.s, e.text)] then list[#list + 1] = e end end
    local out, more = cut(list, req.w)
    if #out == 0 then out[1] = { w = req.w } end
    out[#out].e, out[#out].m = 1, more and 1 or nil
    return out
end

local seq, servedAt = 0, 0
-- One blob, or in halves when its raids are too big for one; a single raid too big for a blob stays here.
local function sendBlob(tbl, name, opts)
    seq = seq + 1
    opts.key = ("KB:%d"):format(seq)
    if ns.CommSendBlob("KB", KEY .. tbl.w, tbl, "WHISPER", name, opts) then
        stats.sent = stats.sent + 1
        return true
    end
    local n = tbl.r and #tbl.r or 0
    if n < 2 then return false end
    local a, b = { w = tbl.w, p = tbl.p, r = {} }, { w = tbl.w, p = tbl.p, r = {} }
    for i, x in ipairs(tbl.r) do table.insert(i <= n / 2 and a.r or b.r, x) end
    local one = sendBlob(a, name, { low = opts.low, ttl = opts.ttl, when = opts.when })
    return sendBlob(b, name, { low = opts.low, ttl = opts.ttl, when = opts.when }) or one
end

local function serveOne()
    if #serve == 0 or now() - servedAt < LIM.serveGap or not canTalk() then return end
    local e = table.remove(serve, 1)
    servedAt = now()
    if e.what == "L" then return sendWeeks(e.name) end
    local list = pack(book(true), e.req)
    local last = list[#list]
    local m = last.m
    last.e, last.m = nil, nil
    for _, tbl in ipairs(list) do sendBlob(tbl, e.name, { low = true, ttl = 50, when = canTalk }) end
    -- the end mark by itself, so it comes whatever became of the others
    sendBlob({ w = e.req.w, e = 1, m = m }, e.name, { low = true, ttl = 50, when = canTalk })
end

-- The officers online whose Amisia knows the book: heard of it, or their version says so.
local function listeners()
    local out, version = {}, {}
    for _, e in ipairs(ns.VersionSeen()) do version[e.name:lower()] = e.v end
    local me = ns.UnitFullName("player")
    for _, m in ipairs(ns.GuildRoster() or {}) do
        if m.online and m.name ~= me and ns.IsOfficerRank(m.rank) and #out < LIM.pushTo then
            local low = m.name:lower()
            if heard[low] or (type(version[low]) == "string" and ns.CompareVersion(version[low], LIM.version) >= 0) then out[#out + 1] = m.name end
        end
    end
    return out
end

local pushedAt
push = function()
    pushing = false
    local p = book()
    if not p or not known or not canTalk() then return end
    local list = {}
    for _, e in ipairs(entries(p)) do if not known[e.text] then list[#list + 1] = e end end
    if #list == 0 then return end
    knowAll()
    local out, more = cut(list, 0)
    if more then return end      -- a lot at once: the comparison brings it
    for _, name in ipairs(listeners()) do
        for _, tbl in ipairs(out) do
            tbl.p = 1
            if sendBlob(tbl, name, { ttl = 30, when = canTalk }) then pushedAt = now() end
        end
    end
end

---------------------------------------------------------------------------
-- The clock
---------------------------------------------------------------------------
local helloAt, tellAt
ns.OnEvent("PLAYER_LOGIN", function() local p = book() if p and next(p.cfg) ~= nil then applyCfg(p) end knowAll() helloAt = now() + LIM.login + ns.Spread(LIM.loginSpread, ns.UnitFullName("player")) end)
ns.Listen("DATA_CHANGED", function()
    gen = gen + 1
    if not dirtyAt and ns.PointsStored() then dirtyAt = now() + LIM.settle + ns.Spread(LIM.settleSpread, ns.UnitFullName("player")) end
end)
for _, event in ipairs({ "POINTS", "ALTS", "SETTING" }) do ns.Listen(event, function() gen = gen + 1 end) end
ns.Listen("RECORDING", function(_, old) if old and ns.PointsStored() then touched(true) end end)

ns.Listen("GUILD_DATA", function()
    peers, order, job, serve, told, toldGuild, synced = {}, {}, nil, {}, {}, nil, nil
    gen = gen + 1
    -- another guild's data: its settings (or the defaults) and its alts, nothing of the guild before
    local p = book()
    changedCfg = nil
    applyCfg(p, true)
    if ns.AltsFromBook then ns.AltsFromBook(p and p.alts or {}) end
    knowAll()
    helloAt = now() + LIM.settle
end)

function PB.Tick()
    -- a book that was empty at the login takes part in the half-hourly comparison from its first entry on
    if not helloAt and toldGuild and toldGuild ~= EMPTY then helloAt = now() + LIM.again end
    if (dirtyAt and now() >= dirtyAt) or (helloAt and now() >= helloAt) then
        if canTalk() then
            local hello = helloAt and now() >= helloAt
            dirtyAt = nil
            local p = book(ns.PointsStored())
            -- an empty book asks at the login only
            if hello then helloAt = own() ~= EMPTY and now() + LIM.again or nil end
            if p and ns.PointsStored() then
                lookOver(function()
                    push()
                    -- the comparison follows when the pushed entries are there: then the books are the same and nobody asks
                    tellAt = now() + (pushedAt and now() - pushedAt < LIM.quiet and LIM.quiet or 0)
                end)
            elseif hello then
                announce()
            elseif own() ~= toldGuild then
                tellAt = now() + LIM.quiet
            end
            if hello then told = {} toldGuild = nil end
        else
            -- asked again in a while, not every second: canTalk reads the guild roster (a raider's client never may)
            local later = now() + (ns.SelfIsOfficer(true) and 5 or 120)
            if dirtyAt and now() >= dirtyAt then dirtyAt = later end
            if helloAt and now() >= helloAt then helloAt = later end
        end
    end
    if tellAt and now() >= tellAt then
        if canTalk() then
            tellAt = nil
            if not known then knowAll() end
            if own() ~= toldGuild then announce() end
        else
            tellAt = now() + 5
        end
    end
    work()
    serveOne()
end
C_Timer.NewTicker(1, ns.Perf.Wrap("Ticker PointsBook", function() PB.Tick() end))

-- On load: every entry checked again, what no longer fits falls away.
function PB.Loaded(p)
    if type(p) ~= "table" then return end
    shape(p)
    local adj = {}
    for _, e in ipairs(p.adj) do
        if type(e) == "table" and type(e.id) == "string" and type(e.name) == "string" and tonumber(e.n) and POOLS[e.pool] and tonumber(e.t) then adj[#adj + 1] = e end
    end
    p.adj = adj
    for id, r in pairs(p.raids) do if type(r) ~= "table" or r.id ~= id or not hex(r.h, 8) or not checkRaid(r) then p.raids[id] = nil end end
    for low, e in pairs(p.alts) do
        if type(e) ~= "table" or not nameOk(e.alt) or e.alt:lower() ~= low or type(e.main) ~= "string" or not int(e.at, 1) then p.alts[low] = nil end
    end
    for sys, b in pairs(p.base) do if not SYSTEMS[sys] or type(b) ~= "table" or type(b.list) ~= "table" or not int(b.asOf, 0) then p.base[sys] = nil end end
    for k, e in pairs(p.cfg) do if not KNOWN[k] or type(e) ~= "table" or e.v == nil or not int(e.at, 1) then p.cfg[k] = nil end end
    local z = p.reset
    if z ~= nil and (type(z) ~= "table" or not int(z.t, 1) or not (z.on == 0 or z.on == 1) or not int(z.at, 1) or not int(z.floor, 0)) then p.reset = nil end
    prune(p)
    gen = gen + 1
end
ns.OnEvent("ADDON_LOADED", function(name) if name == ns.ADDON and AmisiaDB and AmisiaDB.points ~= nil then PB.Loaded(AmisiaDB.points) end end)

PB._test = { fold = fold, build = build, check = checkRaid, take = take, job = function() return job end }
end)
