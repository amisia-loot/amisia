-- The points book of the guild (F-372, D-283, docs/specs/2026-12-25-punkte-abgleich.md): what makes the DKP/EPGP standings, the same at every
-- officer. AmisiaDB.points (one per guild, D-258) = { me = the recorder's mark, adj = corrections, raids = { [id] = record }, base = { dkp/epgp =
-- { asOf, by, list } } the start standing, cfg = { at, by, v } the settings, alts = { [lower alt] = { alt, main ("" = none), at } }, before = the
-- standings before the last new start }. Points.lua reckons with it. An entry counts when it is newer than the start standing.
-- An own change goes at once to every officer online (a blob KB with p = 1). What got lost or was missed comes by comparing checksums and
-- fetching what differs, one week at a time. Names and reasons only go by whisper, only to officers:
--   KD ? <digest>                      GUILD (a change, the login) or WHISPER: my book
--   KD L                               WHISPER: which weeks do you hold?
--   KD W <part> <parts> <week:digest,...>  the answer
--   blob KG { w, k, s }                WHISPER: send me this week (0: start standing, settings, alts); k = 4 hex of every entry I hold of it,
--                                      made with the salt s, so only the missing ones come
--   blob KB { w, a, r, t, b, c, e, m } corrections, raid records, alts, start standings, settings; e = the last one of this answer, m = there is more
-- Several recordings of one raid (same night and instance, half of the smaller one's players in both) count once: per player the recorder
-- with the most, per award the price set last; what one of them deleted costs nothing.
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
    for _, k in ipairs({ "adj", "raids", "base", "alts" }) do if type(p[k]) ~= "table" then p[k] = {} end end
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

-- Whether an entry of time t counts beside the start standing; x: the start standing that did not hold it (from the removed site).
local function counts(p, sys, t, x)
    local s = startOf(p, sys)
    return t > s or (x ~= nil and x ~= 0 and x == s)
end
PB.Counts = counts

---------------------------------------------------------------------------
-- Raid records
---------------------------------------------------------------------------
local function idOf(p, sid) return ns.Checksum(p.me .. "|" .. tostring(sid)):sub(5, 16) end

local function hashOf(r)
    if r.del then return ns.Checksum("del\t" .. r.id):sub(9, 16) end
    local out = { r.w, r.d, r.i, r.z, r.t0, r.sys, r.o, r.oa, r.x }
    for _, m in ipairs(r.m) do out[#out + 1] = m[1] .. "\t" .. m[2] end
    for _, c in ipairs(r.c) do out[#out + 1] = table.concat(c, "\t") end
    out[#out + 1] = table.concat(r.g, ",")
    return ns.Checksum(table.concat(out, "\n")):sub(9, 16)
end

local function plain(v, max)
    v = ns.StripCodes(tostring(v or "")):gsub("[%c|]", "")
    return ns.CleanNote(v, max) or ""
end

-- Raid s as its record: m { character, points earned }, c the prices { award, winner, item, seconds after the start, pool, price, price set, award
-- changed, by }, g the ids of awards that went. nil for a raid without a point system.
local function build(p, s)
    local rp = ns.PointsSession(s)
    if not rp or not SYSTEMS[rp.sys] or type(s.date) ~= "string" or not s.date:match("^%d%d%d%d%-%d%d%-%d%d$") then return nil end
    local t0 = math.floor(tonumber(s.start) or 0)
    if t0 < 1 then return nil end
    local r = { v = 1, id = idOf(p, s.id), w = p.me, by = ns.UnitFullName("player") or "?", d = s.date, i = math.floor(tonumber(s.instanceID) or 0),
                z = plain(s.zone, 80), t0 = t0, sys = rp.sys, o = rp.off and 1 or 0, oa = math.floor(tonumber(rp.offAt) or (rp.off and 1) or 0),
                x = math.floor(tonumber(rp.x) or 0), m = {}, c = {}, g = {} }
    local sum = {}
    for name in pairs(s.members or {}) do if nameOk(name) then sum[name] = 0 end end
    for _, e in ipairs(ns.PointsKit.earnings(s, { sys = rp.sys, cfg = rp.cfg })) do
        if nameOk(e.char) then sum[e.char] = (sum[e.char] or 0) + math.floor(e.n) end
    end
    for _, name in ipairs(ns.SortedKeys(sum)) do if #r.m < LIM.members then r.m[#r.m + 1] = { name, sum[name] } end end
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
    if type(r) ~= "table" or r.v ~= 1 or not hex(r.id, 12) or not SYSTEMS[r.sys] or not int(r.t0, 1, limitTime()) or not int(r.at, 1, limitTime()) then return false end
    if r.del ~= nil then return r.del == 1 end
    if not hex(r.w, 8) or not (nameOk(r.by) or r.by == "?") or type(r.d) ~= "string" or not r.d:match("^%d%d%d%d%-%d%d%-%d%d$") or not int(r.i, 0, 99999999) or not textOk(r.z, 80)
        or not (r.o == 0 or r.o == 1) or not int(r.oa, 0, limitTime()) or not int(r.x, 0, limitTime())
        or not isList(r.m, LIM.members) or not isList(r.c, LIM.costs) or not isList(r.g, LIM.gone) then return false end
    local seen = {}
    for _, m in ipairs(r.m) do
        if not isList(m, 2) or not nameOk(m[1]) or seen[m[1]] or not int(m[2], 0, MAX_AMOUNT) then return false end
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

-- Whether raid s belongs into the guild's book: recorded in this guild; one without a guild's name when half of its players stand in the roster.
local function ofGuild(s)
    if type(s.guild) == "string" and s.guild ~= "" then return s.guild == ns.GuildDataName() end
    local n, inside = 0, 0
    for name in pairs(s.members or {}) do
        n = n + 1
        if ns.IsVerifiedMember(name) then inside = inside + 1 end
    end
    return n > 0 and inside * 2 >= n
end

local function put(p, r)
    local old = p.raids[r.id]
    r.at = math.max(math.floor(ns.ServerTime()), type(old) == "table" and (tonumber(old.at) or 0) + 1 or 1)
    p.raids[r.id] = r
end

-- Before raid s leaves the archive for age: its record stays, in the book of the raid's own guild.
function PB.Keep(s)
    local data = ns.GuildDataOf(s.guild)
    if not data or not ns.PointsSession(s) then return end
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
    local id = idOf(p, s.id)
    if p.raids[id] then
        put(p, { v = 1, id = id, t0 = math.floor(tonumber(s.start) or 1), sys = rp.sys, del = 1 })
        p.raids[id].h = hashOf(p.raids[id])
        touched(data == AmisiaDB)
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

-- Whether record r counts: the last word on "Zählt für Punkte" of its recorder or of another one in the group.
local function isOff(r, grp)
    local best = r.oa > 0 and r or nil
    for _, o in ipairs(grp) do
        if o.w ~= r.w and o.oa > 0 and (not best or o.oa > best.oa or (o.oa == best.oa and o.o > best.o)) then best = o end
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

-- What the records of one night make: earn { { name, n, w, by, t, z } } of system sys and cost { { id, name, item, t, pool, n } }.
function PB.Merge(list, sys)
    local earn, cost = {}, {}
    for _, grp in ipairs(groups(list)) do
        local sums, of = {}, {}
        for _, r in ipairs(grp) do
            if r.sys == sys and not isOff(r, grp) then
                sums[r.w] = sums[r.w] or {}
                of[r.w] = of[r.w] or r
                for _, m in ipairs(r.m) do sums[r.w][m[1]] = (sums[r.w][m[1]] or 0) + m[2] end
            end
        end
        local best = {}
        for _, w in ipairs(ns.SortedKeys(sums)) do
            for name, n in pairs(sums[w]) do
                local b = best[name]
                if not b or n > b.n or (n == b.n and w == PB.Me()) then best[name] = { name = name, n = n, w = w, by = of[w].by, t = of[w].t0, z = of[w].z } end
            end
        end
        for _, name in ipairs(ns.SortedKeys(best)) do if best[name].n ~= 0 then earn[#earn + 1] = best[name] end end
        for _, c in ipairs(costRows(grp)) do
            if POOLS[c.pool] == sys then
                c.z = grp[1].z
                cost[#cost + 1] = c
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
    if not p or next(p.raids) == nil then return {} end
    local sessions = ns.Sessions()
    if cache.p == p and cache.gen == gen and cache.n == #sessions and cache.last == sessions[#sessions] then return cache.nights end
    local own = {}
    for _, s in ipairs(sessions) do own[idOf(p, s.id)] = true end
    local nights = {}
    for id, r in pairs(p.raids) do
        if not r.del and not own[id] and counts(p, r.sys, r.t0, r.x) then
            local k = ("%s:%d"):format(r.d, r.i)
            nights[k] = nights[k] or {}
            table.insert(nights[k], r)
        end
    end
    cache = { p = p, gen = gen, n = #sessions, last = sessions[#sessions], nights = nights, alone = {} }
    return nights
end

-- Merge of a night no own recording belongs to, kept until the book changes.
function PB.Alone(key, sys)
    local k = key .. sys
    local a = cache.alone[k]
    if not a then
        local earn, cost = PB.Merge(cache.nights[key], sys)
        a = { earn, cost }
        cache.alone[k] = a
    end
    return a[1], a[2]
end

function PB.Live(s)
    local p = book(true)
    return p and build(p, s)
end

---------------------------------------------------------------------------
-- Keeping: what the start standing holds goes, very long books are folded into it
---------------------------------------------------------------------------
local function prune(p)
    local keep = {}
    for _, e in ipairs(p.adj) do if counts(p, POOLS[e.pool] or "dkp", tonumber(e.t) or 0, e.x) then keep[#keep + 1] = e end end
    if #keep ~= #p.adj then p.adj = keep end
    for id, r in pairs(p.raids) do if not counts(p, r.sys, r.t0, r.x) then p.raids[id] = nil end end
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

-- A new start for the whole guild: everybody at 0, or (undo) at the standings before the last one plus what came since.
function PB.NewStart(undo)
    local p = book(true)
    local t = math.floor(ns.ServerTime())
    local lists = { dkp = {}, epgp = {} }
    if undo then
        local b = p.before
        if type(b) ~= "table" or t - (tonumber(b.at) or 0) > LIM.undoDays * 86400 then return false end
        for sys, map in pairs(lists) do
            for _, r in ipairs(type(b[sys]) == "table" and b[sys] or {}) do map[r[1]:lower()] = { name = r[1], a = r[2], b = r[3] } end
            for _, e in pairs(ns.PointsKit.standings(sys)) do
                local x = ns.PointsEntryOf(map, e.name)
                if x then x.a, x.b = x.a + e.a, x.b + e.b else map[e.name:lower()] = { name = e.name, a = e.a, b = e.b } end
            end
        end
        p.before = nil
    else
        p.before = { at = t, dkp = rowsOf(ns.PointsKit.standings("dkp")), epgp = rowsOf(ns.PointsKit.standings("epgp")) }
    end
    for sys, map in pairs(lists) do p.base[sys] = { asOf = math.max(t, startOf(p, sys) + 1), by = ns.UnitFullName("player") or "?", list = map } end
    p.shared = nil
    prune(p)
    touched(true)
    return true
end

function PB.CanUndo()
    local p = book()
    return p ~= nil and type(p.before) == "table" and ns.ServerTime() - (tonumber(p.before.at) or 0) <= LIM.undoDays * 86400
end

-- An alt set (main) or taken off the list ("").
function PB.NoteAlt(alt, main)
    local p = book(true)
    if not p then return end
    local old = p.alts[alt:lower()]
    p.alts[alt:lower()] = { alt = alt, main = main or "", at = math.max(math.floor(ns.ServerTime()), type(old) == "table" and (tonumber(old.at) or 0) + 1 or 1) }
    touched(true)
end

local function cfgNow()
    local v = {}
    for _, k in ipairs(SETTINGS) do v[k] = ns.Get("points." .. k) end
    return v
end

local applying = false
local function applyCfg(p, say)
    local c = p.cfg
    if type(c) ~= "table" or type(c.v) ~= "table" then return end
    local changed = false
    applying = true
    for _, k in ipairs(SETTINGS) do
        if c.v[k] ~= nil and c.v[k] ~= ns.Get("points." .. k) and ns.Set("points." .. k, c.v[k]) then changed = true end
    end
    applying = false
    if changed and say then ns.msg(L["Punkte-Einstellungen von %s übernommen: %s."]:format(c.by or "?", ns.PointsSystemName(c.v.system))) end
end

ns.Listen("SETTING", function(path)
    if applying or type(path) ~= "string" then return end
    local key = path:match("^points%.(%w+)$")
    local known = false
    for _, k in ipairs(SETTINGS) do known = known or k == key end
    if not known or not ns.MayOfficerView() then return end
    local p = book(true)
    if not p then return end
    p.cfg = { at = math.max(math.floor(ns.ServerTime()), type(p.cfg) == "table" and (tonumber(p.cfg.at) or 0) + 1 or 1), by = ns.UnitFullName("player") or "?", v = cfgNow() }
    touched(true)
end)

---------------------------------------------------------------------------
-- Checksums per week
---------------------------------------------------------------------------
local function cfgHash(c)
    local out = {}
    for _, k in ipairs(SETTINGS) do out[#out + 1] = k .. "=" .. tostring(c.v[k]) end
    return ns.Checksum(table.concat(out, "\n")):sub(9, 16)
end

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
            if startOf(p, sys) > 0 then
                add(0, ("b%s%d%s"):format(sys, b.asOf, baseHash(b)), "b", function()
                    return { sys = sys, asOf = b.asOf, by = nameOk(b.by) and b.by or "?", list = rowsOf(b.list) }
                end)
            end
        end
        if type(p.cfg) == "table" then
            add(0, ("c%d%s"):format(p.cfg.at, cfgHash(p.cfg)), "c", function() return { at = p.cfg.at, by = nameOk(p.cfg.by) and p.cfg.by or "?", v = p.cfg.v } end)
        end
        for _, low in ipairs(ns.SortedKeys(p.alts)) do
            local e = p.alts[low]
            add(0, ("t%s\t%s\t%d"):format(low, e.main, e.at), "t", function() return { e.alt, e.main, e.at } end)
        end
    end
    if wk ~= 0 then
        for _, e in ipairs(p.adj) do
            add(weekOf(e.t), "a" .. e.id, "a", function() return { e.id, e.name, e.pool, e.n, e.t, nameOk(e.by) and e.by or "?", e.reason or "", e.x or 0 } end)
        end
        for _, id in ipairs(ns.SortedKeys(p.raids)) do
            local r = p.raids[id]
            add(weekOf(r.t0), "r" .. id .. r.h, "r", function() return r end)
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
    if not counts(p, POOLS[r[3]], r[5], r[8]) then return false end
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

local function takeRaid(p, r)
    if not checkRaid(r) then return nil end
    if not counts(p, r.sys, r.t0, r.x) then return false end
    for _, s in ipairs(ns.Sessions()) do if idOf(p, s.id) == r.id then return false end end
    r.h = hashOf(r)
    local old = p.raids[r.id]
    if type(old) == "table" and (old.at > r.at or (old.at == r.at and old.h >= r.h)) then return false end
    if type(old) == "table" and old.h == r.h then
        old.at = r.at
        return false
    end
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
    if #r.list == 0 then
        local rows = rowsOf(ns.PointsKit.standings(r.sys))
        if #rows > 0 then
            if type(p.before) ~= "table" or p.before.at < own then p.before = {} end
            p.before.at, p.before[r.sys] = r.asOf, rows
            ns.msg(L["%s hat die Punkte der Gilde neu begonnen (%s)."]:format(r.by ~= "?" and r.by or name, ns.PointsSystemName(r.sys)))
        end
    end
    p.base[r.sys] = new
    prune(p)
    return true
end

local function takeCfg(p, r)
    if type(r) ~= "table" or not int(r.at, 1, limitTime()) or not (r.by == "?" or nameOk(r.by)) or type(r.v) ~= "table" then return nil end
    local v = {}
    for _, k in ipairs(SETTINGS) do
        local x = r.v[k]
        if type(x) == "number" and x == x and math.abs(x) <= 1000000 or type(x) == "boolean" or (type(x) == "string" and #x <= 16) then v[k] = x end
    end
    local new = { at = r.at, by = r.by, v = v }
    local old = p.cfg
    if type(old) == "table" and (old.at > new.at or (old.at == new.at and cfgHash(old) >= cfgHash(new))) then return false end
    p.cfg = new
    applyCfg(p, true)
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
    if pushing then push() end
    local p = book(true)
    local any, alts = false, false
    local function each(list, max, fn)
        if list == nil then return end
        if not isList(list, max) then stats.refused = stats.refused + 1 return end
        for _, r in ipairs(list) do
            local ok = fn(p, r, name)
            if ok == nil then stats.refused = stats.refused + 1 elseif ok then
                any = true
                stats.taken = stats.taken + 1
                if fn == takeAlt then alts = true end
            end
        end
    end
    -- the start standing first: what it holds is not taken
    each(tbl.b, 2, takeBase)
    each(tbl.c, 1, takeCfg)
    each(tbl.t, LIM.blobAlts, takeAlt)
    each(tbl.a, LIM.blobAdj, takeAdj)
    each(tbl.r, LIM.blobRaids, takeRaid)
    if not any then return false end
    touched(false)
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
    for _, s in ipairs(ns.Sessions()) do if s ~= ns.Active() and ns.PointsSession(s) then list[#list + 1] = s end end
    local step
    step = function()
        i = i + 1
        local s = list[i]
        if not s or p ~= AmisiaDB.points then
            running = false
            if again then again = false lookOver(done) elseif done then done() end
            return
        end
        if s ~= ns.Active() and ofGuild(s) then
            local r = build(p, s)
            local old = r and p.raids[r.id]
            if r and counts(p, r.sys, r.t0, r.x) and not (type(old) == "table" and old.h == r.h) then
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
    return p ~= nil and (#p.adj > 0 or next(p.raids) ~= nil or next(p.base) ~= nil or next(p.alts) ~= nil or type(p.cfg) == "table")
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
    job.at, job.round = now(), job.round + 1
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
    if job and now() - job.at > LIM.wait then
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
                synced = { name = name, at = time() }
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
        take(tbl, name)
        if not job or tbl.e ~= 1 then return end
        -- more of this week: asked for again with what is held now
        if tbl.m == 1 and job.round < LIM.rounds then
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
local PER = { b = 1, c = 1, t = LIM.blobAlts, a = LIM.blobAdj, r = LIM.blobRaids }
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
local function serveOne()
    if #serve == 0 or now() - servedAt < LIM.serveGap or not canTalk() then return end
    local e = table.remove(serve, 1)
    servedAt = now()
    if e.what == "L" then return sendWeeks(e.name) end
    for _, tbl in ipairs(pack(book(true), e.req)) do
        seq = seq + 1
        if ns.CommSendBlob("KB", KEY .. tbl.w, tbl, "WHISPER", e.name, { low = true, ttl = 50, when = canTalk, key = ("KB:%s:%d"):format(e.low, seq) }) then
            stats.sent = stats.sent + 1
        end
    end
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
            seq = seq + 1
            tbl.p = 1
            if ns.CommSendBlob("KB", KEY .. "0", tbl, "WHISPER", name, { ttl = 30, when = canTalk, key = ("KBp:%d"):format(seq) }) then pushedAt = now() end
        end
    end
end

---------------------------------------------------------------------------
-- The clock
---------------------------------------------------------------------------
local helloAt, tellAt
ns.OnEvent("PLAYER_LOGIN", function() knowAll() helloAt = now() + LIM.login + ns.Spread(LIM.loginSpread, ns.UnitFullName("player")) end)
ns.Listen("DATA_CHANGED", function()
    gen = gen + 1
    local p = book()
    if p and ns.PointsStored() and not dirtyAt then dirtyAt = now() + LIM.settle + ns.Spread(LIM.settleSpread, ns.UnitFullName("player")) end
end)
ns.Listen("POINTS", function() gen = gen + 1 end)
ns.Listen("RECORDING", function(_, old) if old and book() then touched(true) end end)

-- What stands in the file from before the book: the alts and, where points were given, the settings.
local function begin(p)
    if p.v == 1 then return end
    p.v = 1
    local a = AmisiaDB.alts
    for _, e in ipairs(type(a) == "table" and type(a.list) == "table" and a.list or {}) do
        if type(e) == "table" and nameOk(e.alt) and nameOk(e.main) and not p.alts[e.alt:lower()] then
            p.alts[e.alt:lower()] = { alt = e.alt, main = e.main, at = 1 }
        end
    end
    if type(p.cfg) ~= "table" and ns.PointsStored() and ns.Get("points.system") ~= "roll" then p.cfg = { at = 1, by = "?", v = cfgNow() } end
    gen = gen + 1
end

ns.Listen("GUILD_DATA", function()
    peers, order, job, serve, told, toldGuild, synced = {}, {}, nil, {}, {}, nil, nil
    gen = gen + 1
    local p = book()
    if p then
        applyCfg(p)
        if ns.AltsFromBook then ns.AltsFromBook(p.alts) end
    end
    knowAll()
    helloAt = now() + LIM.settle
end)

function PB.Tick()
    if (dirtyAt and now() >= dirtyAt) or (helloAt and now() >= helloAt) then
        if canTalk() then
            local hello = helloAt and now() >= helloAt
            dirtyAt = nil
            local p = book()
            -- an empty book asks at the login only
            if hello then helloAt = own() ~= EMPTY and now() + LIM.again or nil end
            if p then begin(p) end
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
    if type(p.cfg) ~= "table" or not int(p.cfg.at, 1) or type(p.cfg.v) ~= "table" then p.cfg = nil end
    gen = gen + 1
end
ns.OnEvent("ADDON_LOADED", function(name) if name == ns.ADDON and AmisiaDB and AmisiaDB.points ~= nil then PB.Loaded(AmisiaDB.points) end end)

PB._test = { fold = fold, build = build, check = checkRaid, take = take, job = function() return job end }
end)
