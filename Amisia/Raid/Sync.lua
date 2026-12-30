-- Raid sync: the running raid is kept by one client, the keeper (loot lead with officer rank), who sends it after every change as
-- one whole snapshot with a revision and checksum: public part (awards, tombstones, plus-one) to the raid, officer part (notes,
-- first winners, bench, kill headers) by whisper to verified officers. Followers compare (ST) and ask (RQ). Only verified officers
-- of the own guild in the own group count as keepers; a message's claim about its sender is never trusted. A snapshot is checked
-- whole and replaces the raid's awards. (term, rev) orders snapshots; a new keeper first gathers the newest state; followers never
-- take an older one (NW). A keeper's own changes stay in a journal and go as wishes. Wire format: docs/ARCHITECTURE.md.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local CLAIM_KEEP = 900
local ST_EVERY = 240          -- the keeper's only repetition in the raid
local TICK_EVERY = 5
local SEND_AFTER, SEND_LATEST = 3, 10
local RQ_SPREAD = 2.75        -- a request goes 0 to 3 s after the reason (the queue ticks every 0.25 s)
local SP_FRESH = 15           -- a snapshot of this revision arrived this recently: no request
local SO_WAIT = 20            -- seconds an officer waits for the officer part before asking
local TAKEOVER_WAIT = 10      -- seconds a new keeper gathers (longer while the lockdown holds the queue)
local GATHER_GAP = 20
local NOTICE_GAP = 20
local RAIDER_TERM_STEP = 8    -- a raider's notice lifts the term by at most this much
local ANSWERS_MAX, ANSWER_WINDOW = 6, 60
local DATA_TTL = 1800         -- snapshots wait out a boss fight in the queue
local ZERO = "0000000000000000"
local MAX_AWARDS, MAX_GONE, MAX_BENCH, MAX_KILLS, MAX_PLUS = 400, 400, 40, 400, 80
local MAX_TERM, MAX_REV = 999999, 999999
local MAX_LINEAGE = 16        -- terms a snapshot names in its lineage
local MAX_JOURNAL = 400       -- own keeper changes remembered per raid
local SAME_FIGHT = 120
local KINDS = { MS = true, OS = true, SR = true, ["-"] = true }
local TARGETS = { player = true, bank = true, de = true }
local KILL_SRC = { enc = true, kill = true, loot = true, hand = true }

local claims = {}         -- lower name -> { name, key, at }: claims of verified officers
local seen = {}           -- key -> { e, r, name }: the highest (term, revision) heard of
local officers = {}       -- lower name -> name: verified officers that spoke Amisia this session
local role, roleKey, keeperName   -- "keeper" | "follower" | nil for the raid key roleKey
local keptKey             -- the raid key this client last kept (for the hand-over note)
local claiming, claimKey = false, nil
local lastST
local takeover            -- { key, token, deadline, cands, best }: a new keeper gathers newer states
local lastGather = {}
local gatherDue = {}
local noticed = {}
local sendFirst, sendToken
local lastSent = {}
local pend = {}           -- key -> { sp, so, from, sender, token }: an officer waits for both parts
local lastSP = {}
local badRev = {}         -- key -> revision of a refused snapshot (never asked for again)
local rqBusy = {}
local lostAsked = {}
local warnedSize = false
local ticker
local stats = { applied = 0, refused = 0, wishes = 0, taken = 0, conflicts = 0 }

-- wishes: changes of officers that do not keep the raid
local OP_TTL = 1800
local RETRY_AFTER, MAX_TRIES = 30, 5
local MAX_PENDING, MAX_CONFLICTS = 200, 20
local FIELDS = { "name", "kind", "note", "to", "plus" }
-- F-354: the plus-one choice on the wire, one field behind the old ones and only where the lead chose (older clients ignore it,
-- it is no part of the checksum): 1 counts, 2 does not. sp.pc = 1 says the keeper knows the choice at all.
local PLUS = { yes = 1, no = 2, "yes", "no" }
local deferred = {}       -- wishes that came while this client took the keeper role over
local answered = {}       -- "sender:opid" -> { kind, fields }: the keeper's answers of this session
local answeredCount = 0
local deniedSaid = {}     -- key -> true: "takes no changes" was said for this raid
local fullSaid = {}       -- key -> true: "too many waiting changes" was said for this raid
local flush

local function now() return GetTime() end
local function me() return ns.UnitFullName("player") end

local noted = {}
local function debugOnce(reason, text)
    if not ns.Get("sync.debug") then return end
    local t = now()
    if noted[reason] and t - noted[reason] < 60 then return end
    noted[reason] = t
    DEFAULT_CHAT_FRAME:AddMessage("|cff999999Amisia Sync: " .. text .. "|r")
end

-- The key of a raid on every client: raid night and instance ("2026-10-05:409"), not s.id.
function ns.RaidKey(s)
    if type(s) ~= "table" or type(s.date) ~= "string" then return nil end
    return ("%s:%d"):format(s.date, tonumber(s.instanceID) or 0)
end

local function isKey(v) return type(v) == "string" and v:match("^%d%d%d%d%-%d%d%-%d%d:%d+$") ~= nil end
local function isHash(v) return type(v) == "string" and #v == 16 and v:match("^%x+$") ~= nil end

local function running()
    local s = ns.Active and ns.Active()
    if not s then return nil end
    return s, ns.RaidKey(s)
end

-- The raid a snapshot of key is for: the running recording, else the newest raid with that key within record.resumeHours; never a new raid.
local function sessionFor(key)
    local s, k = running()
    if s and k == key then return s end
    local list = ns.Sessions()
    for i = #list, 1, -1 do
        local o = list[i]
        if ns.RaidKey(o) == key then
            if time() - (o.last or o.start or 0) <= (ns.Get("record.resumeHours") or 2) * 3600 then return o end
            return nil
        end
    end
    return nil
end

local function ready() return ns.RaidSyncReady() and ns.CommPacking() end

local function officerSelf() return ns.IsOfficerView() and ns.SelfIsOfficer() end

-- Keeper choice: the same order on every client
local MASTER = (Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter) or 2

local function masterLooter()
    local _, method, partyID, raidID = ns.LootMethod()
    if method ~= MASTER then return nil end
    if raidID then
        local name = ns.Plain((GetRaidRosterInfo(raidID)))
        return type(name) == "string" and ns.FullName(name) or nil
    end
    if partyID == 0 then return me() end
    return nil
end

local function raidIndex(name)
    local roster = ns.GroupRoster()
    for i = 1, GetNumGroupMembers() or 0 do
        local n = ns.Plain((GetRaidRosterInfo(i)))
        if type(n) == "string" and ns.SameNameIn(n, name, roster) then return i end
    end
    return nil
end

local function isLeader(name)
    if ns.SameName(name, me()) then return ns.Plain(UnitIsGroupLeader("player")) == true end
    local i = raidIndex(name)
    return i ~= nil and ns.Plain(UnitIsGroupLeader("raid" .. i)) == true
end

-- 1 master looter, 2 raid leader, 3 anyone else.
local function rankOf(name, ml)
    if ml and ns.SameName(ml, name) then return 1 end
    if isLeader(name) then return 2 end
    return 3
end

-- Whether this client claims the keeper role: sync on, packing, loot lead, officer rank, recording.
local function selfClaims()
    if not ready() or not running() then return false end
    -- polled every few seconds: an empty guild roster is not asked for from here
    return (ns.IsLootLead() and ns.SelfIsOfficer(true)) and true or false
end

local function touchClaim(name)
    local c = type(name) == "string" and claims[name:lower()]
    if c then c.at = now() end
end

local function candidates(key)
    local out, mine = {}, me()
    if claiming and claimKey == key then out[1] = mine end
    local t = now()
    -- the lockdown holds every state in the queue (and may hide roster names): nothing expires
    local held = ns.CommHeld()
    for low, c in pairs(claims) do
        if not held and (t - c.at > CLAIM_KEEP or not ns.InMyGroup(c.name)) then
            claims[low] = nil
        elseif c.key == key and not ns.SameName(c.name, mine) then
            out[#out + 1] = c.name
        end
    end
    return out
end

local function elect(key)
    local ml = masterLooter()
    local best, bestRank
    for _, name in ipairs(candidates(key)) do
        local r = rankOf(name, ml)
        if not best or r < bestRank or (r == bestRank and name:lower() < best:lower()) then best, bestRank = name, r end
    end
    return best, bestRank
end

-- Terms, revisions and the lineage
local function whole(v, hi) return type(v) == "number" and v == math.floor(v) and v >= 0 and v <= hi end

local function termOf(s)
    local sync = type(s) == "table" and type(s.sync) == "table" and s.sync or nil
    return sync and whole(sync.term, MAX_TERM) and sync.term or 0
end
local function revOf(s)
    local sync = type(s) == "table" and type(s.sync) == "table" and s.sync or nil
    return sync and whole(sync.rev, MAX_REV) and sync.rev or 0
end
local function pubOnly(s) return type(s) == "table" and type(s.sync) == "table" and s.sync.pub == true end
-- The revision a new keeper gathers against: one below the own when that lacks the officer part, so an officer holding the
-- same revision whole sends it.
local function gatherRev(s) return pubOnly(s) and math.max(0, revOf(s) - 1) or revOf(s) end

local function order(e1, r1, e2, r2)
    if e1 ~= e2 then return e1 < e2 and -1 or 1 end
    if r1 ~= r2 then return r1 < r2 and -1 or 1 end
    return 0
end

local function noteSeen(key, e, r, name)
    if not whole(e, MAX_TERM) or not whole(r, MAX_REV) then return end
    local cur = seen[key]
    if not cur or order(e, r, cur.e, cur.r) > 0 then seen[key] = { e = e, r = r, name = name } end
end

-- The lineage of a state: lower keeper name -> { term, rev }, the newest term of that keeper it descends from and its
-- revision of it. A keeper's state always holds its own earlier changes and revisions only rise, so one entry per keeper
-- tells everything it contains.
local function lineage(s)
    if type(s.sync.lin) ~= "table" then s.sync.lin = {} end
    return s.sync.lin
end

local function linOk(name, v)
    return type(name) == "string" and #name <= 48 and not name:find("[%c|]") and type(v) == "table" and whole(v[1], MAX_TERM)
        and whole(v[2], MAX_REV)
end

local function linNote(lin, name, e, r)
    local low = tostring(name):lower()
    local cur = lin[low]
    if not linOk(low, cur) or order(e, r, cur[1], cur[2]) > 0 then lin[low] = { e, r } end
end

local function linWire(lin)
    local out = {}
    for name, v in pairs(type(lin) == "table" and lin or {}) do
        if linOk(name, v) then out[#out + 1] = { v[1], name, v[2] } end
    end
    table.sort(out, function(x, y)
        if x[1] ~= y[1] then return x[1] > y[1] end
        return x[2] < y[2]
    end)
    while #out > MAX_LINEAGE do table.remove(out) end
    return out
end

local function linFrom(l)
    local out = {}
    for _, x in ipairs(type(l) == "table" and l or {}) do linNote(out, x[2], x[1], x[3]) end
    return out
end

local function stamp(s)
    linNote(lineage(s), me(), termOf(s), revOf(s))
end

local function included(lin, e)
    local v = type(lin) == "table" and lin[me():lower()]
    if not linOk("x", v) or not whole(e.term, MAX_TERM) or not whole(e.rev, MAX_REV) then return false end
    return v[1] > e.term or (v[1] == e.term and v[2] >= e.rev)
end

local function dayRange(date)
    local y, mo, d = tostring(date or ""):match("^(%d+)%-(%d+)%-(%d+)$")
    if not y then return nil end
    local day = time({ year = tonumber(y), month = tonumber(mo), day = tonumber(d), hour = 0, min = 0, sec = 0 })
    if type(day) ~= "number" then return nil end
    return day - 86400, day + 3 * 86400
end

local function num(v) return tonumber(v) or 0 end
local function plainText(v, max)
    v = tostring(v or "?"):gsub("[%c|]", "")
    if #v > max then v = v:sub(1, max) end
    return v ~= "" and v or "?"
end

-- The snapshot of raid s: public part sp and officer part so (positional fields: see the design). sp.h is the checksum over both.
function ns.SyncBuild(s)
    local key = ns.RaidKey(s)
    local sync = type(s.sync) == "table" and s.sync or {}
    local function sec(v) return math.floor(num(v)) end
    local t0 = sec(s.start)
    local a, g, n = {}, {}, {}
    local function extra(x)
        if x.note or x.orig or x.manual then n[x.id] = { x.note or "", x.orig or "", x.manual and 1 or 0 } end
    end
    for _, x in ipairs(s.awards or {}) do
        a[#a + 1] = { x.id, x.name, x.item, sec(x.t) - t0, x.kind or "-", plainText(x.src, 80), x.to or "player", num(x.v),
                      x.edited and (sec(x.edited) - t0) or 0, PLUS[x.plus] }
        extra(x)
    end
    for _, x in ipairs(s.gone or {}) do
        g[#g + 1] = { x.id, x.item, sec(x.t) - t0, sec(x.deleted or x.t) - t0, x.name, x.kind or "-", plainText(x.src, 80),
                      x.to or "player", num(x.v), PLUS[x.plus] }
        extra(x)
    end
    local plus, count = { s = ns.PlusScope and ns.PlusScope() or "raid", n = {} }, 0
    -- one line per player under the main and every linked alt, so a raider without the alt list finds the number under the name
    -- he plays now. Under the cap each player's main first, then the names that won, then the other linked alts.
    local function put(name, c)
        if count < MAX_PLUS and plus.n[name] == nil then
            plus.n[name] = c
            count = count + 1
        end
    end
    local list = ns.PlusList()
    for _, e in ipairs(list) do put(e.name, e.n) end
    for pass = 1, 2 do
        for _, e in ipairs(list) do
            local others = {}
            for name in pairs(e.names or {}) do
                if name ~= e.name and (pass == 2 or (e.won and e.won[name])) then others[#others + 1] = name end
            end
            table.sort(others)
            for _, name in ipairs(others) do put(name, e.n) end
        end
    end
    local b, benched = {}, {}
    for name, e in pairs(type(s.bench) == "table" and s.bench or {}) do
        if type(e) == "table" then benched[#benched + 1] = { name = name, e = e, t = sec(e.t ~= nil and e.t or s.start) } end
    end
    table.sort(benched, function(x, y)
        if x.t ~= y.t then return x.t < y.t end
        return tostring(x.name) < tostring(y.name)
    end)
    for i = 1, math.min(#benched, MAX_BENCH) do
        local e = benched[i].e
        b[benched[i].name] = { benched[i].t, e.class or "", e.self and 1 or 0, e.by or "-", e.note or "" }
    end
    -- kill headers within the raid's days; above 400 the oldest wipes stay out (every recorder reads its fights itself), then the oldest kills
    local lo, hi = dayRange(s.date)
    local x = {}
    for _, k in ipairs(ns.Kills and ns.Kills(s) or {}) do
        local from, to = sec(k.start or k.t), sec(k.t)
        if lo and from >= lo and from <= hi and to >= lo and to <= hi then
            x[#x + 1] = { num(k.enc), plainText(k.name, 80), from, to, k.ok and 1 or 0, num(k.size), num(k.diff),
                          KILL_SRC[k.src] and k.src or "hand", num(k.n) }
        end
    end
    for _, wipes in ipairs({ true, false }) do
        local i = 1
        while #x > MAX_KILLS and i <= #x do
            if not wipes or x[i][5] == 0 then table.remove(x, i) else i = i + 1 end
        end
    end
    local sp = { k = key, r = num(sync.rev), e = termOf(s), by = me(), d = s.date, i = num(s.instanceID), z = plainText(s.zone, 80),
                 t0 = t0, a = a, g = g, p = plus, pc = 1 }
    -- the lineage only for officers: only an officer keeps the raid and has a journal
    local so = { k = key, r = sp.r, n = n, b = b, x = x, l = linWire(sync.lin) }
    sp.h = ns.SyncHashOf(sp, so)
    return sp, so
end

local function row(tag, r, last)
    local parts = { tag }
    for i = 1, last do
        local v = r[i]
        parts[#parts + 1] = v == nil and "" or tostring(v)
    end
    return table.concat(parts, "\t")
end

-- The checksum of a snapshot: a fixed text of the awards and tombstones (by id, with note, first winner and "by hand" of the
-- officer part), the bench (by name) and the kill headers.
function ns.SyncHashOf(sp, so)
    local n = so and so.n or {}
    local lines = {}
    local function extra(id)
        local e = type(n[id]) == "table" and n[id] or {}
        return "\t" .. tostring(e[1] or "") .. "\t" .. tostring(e[2] or "") .. "\t" .. tostring(e[3] or 0)
    end
    local function sorted(list)
        local c = {}
        for i, v in ipairs(list or {}) do c[i] = v end
        table.sort(c, function(x, y) return tostring(x[1]) < tostring(y[1]) end)
        return c
    end
    for _, r in ipairs(sorted(sp.a)) do lines[#lines + 1] = row("A", r, 9) .. extra(r[1]) end
    for _, r in ipairs(sorted(sp.g)) do lines[#lines + 1] = row("G", r, 9) .. extra(r[1]) end
    local b, names = so and so.b or {}, {}
    for name in pairs(b) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do lines[#lines + 1] = row("B\t" .. name, b[name], 5) end
    for _, r in ipairs(so and so.x or {}) do lines[#lines + 1] = row("X", r, 9) end
    return ns.Checksum(table.concat(lines, "\n"))
end

local function text(v, max) return type(v) == "string" and #v <= max and not v:find("[%c|]") end
local function nameOk(v) return text(v, 48) and ns.FullName(v) ~= nil end
local int = ns.Int
local function idOk(v) return type(v) == "string" and #v == 12 and v:match("^%x+$") ~= nil end
local function noteOk(v, max) return v == "" or (type(v) == "string" and ns.CleanNote(v, max) == v) end
local function flag(v) return v == 0 or v == 1 end

local function isList(v, max)
    if type(v) ~= "table" then return nil end
    local n = 0
    for k in pairs(v) do
        if type(k) ~= "number" then return nil end
        n = n + 1
    end
    if n > max or n ~= #v then return nil end
    return n
end

local function map(v, max)
    if type(v) ~= "table" then return nil end
    local n = 0
    for k in pairs(v) do
        if type(k) ~= "string" then return nil end
        n = n + 1
    end
    if n > max then return nil end
    return n
end

-- SyncCheck's reasons (German words the code returns and the tests compare) for the screen.
local WHY_TEXT = {
    Daten = L["Daten##Abbild"], ["Schlüssel"] = L["Schlüssel##Abbild"], Kopf = L["Kopf##Abbild"],   -- l10n-ok: reason codes
    Raid = L["Raid##Abbild"], Zeit = L["Zeit##Abbild"], Anzahl = L["Anzahl##Abbild"], Kennung = L["Kennung##Abbild"],   -- l10n-ok: reason codes
    Vergabe = L["Vergabe##Abbild"], Grabstein = L["Grabstein##Abbild"], ["Plus-Eins"] = L["Plus-Eins##Abbild"],   -- l10n-ok: reason codes
    Offiziersteil = L["Offiziersteil##Abbild"], Notiz = L["Notiz##Abbild"], Ersatzbank = L["Ersatzbank##Abbild"],   -- l10n-ok: reason codes
    Kill = L["Kill##Abbild"], ["Prüfsumme"] = L["Prüfsumme##Abbild"], ["kein Raid"] = L["kein Raid##Abbild"],   -- l10n-ok: reason codes
}
local function whyText(why) return WHY_TEXT[why] or tostring(why) end

-- true, or nil and the reason. so may be nil (a raider checks the public part alone); with so the checksum is checked too. s:
-- the raid it is for (its key must match).
function ns.SyncCheck(sp, so, s)
    if type(sp) ~= "table" then return nil, "Daten" end
    local key = sp.k
    if not isKey(key) or (s and ns.RaidKey(s) ~= key) then return nil, "Schlüssel" end   -- l10n-ok: reason code
    if not int(sp.r, 0, MAX_REV) or not int(sp.e, 0, MAX_TERM) or not isHash(sp.h) or not nameOk(sp.by) then return nil, "Kopf" end
    if type(sp.d) ~= "string" or key:sub(1, 10) ~= sp.d or not int(sp.i, 0, 99999999) or not text(sp.z, 80) then return nil, "Raid" end
    local lo, hi = dayRange(sp.d)
    if not lo then return nil, "Raid" end
    local span = hi - lo
    local function at(v) return int(v, lo, hi) end
    if not at(sp.t0) then return nil, "Zeit" end   -- l10n-ok: reason code
    local t0 = sp.t0
    local function rel(v, zero) return int(v, -span, span) and ((zero and v == 0) or at(t0 + v)) end
    if not isList(sp.a, MAX_AWARDS) or not isList(sp.g, MAX_GONE) then return nil, "Anzahl" end
    local ids = {}
    for _, r in ipairs(sp.a) do
        if type(r) ~= "table" or not idOk(r[1]) or ids[r[1]] then return nil, "Kennung" end
        ids[r[1]] = true
        if not nameOk(r[2]) or not int(r[3], 1, 999999) or not rel(r[4]) or not KINDS[r[5]] or not text(r[6], 80) or r[6] == ""
            or not TARGETS[r[7]] or not int(r[8], 0, 999999) or not rel(r[9], true) or (r[10] ~= nil and not int(r[10], 1, 2)) then
            return nil, "Vergabe"   -- l10n-ok: reason code
        end
    end
    for _, r in ipairs(sp.g) do
        if type(r) ~= "table" or not idOk(r[1]) or ids[r[1]] then return nil, "Kennung" end
        ids[r[1]] = true
        if not int(r[2], 1, 999999) or not rel(r[3]) or not rel(r[4]) or not nameOk(r[5]) then return nil, "Grabstein" end
        if (r[6] ~= nil and not KINDS[r[6]]) or (r[7] ~= nil and not (text(r[7], 80) and r[7] ~= ""))
            or (r[8] ~= nil and not TARGETS[r[8]]) or (r[9] ~= nil and not int(r[9], 0, 999999))
            or (r[10] ~= nil and not int(r[10], 1, 2)) then
            return nil, "Grabstein"
        end
    end
    if type(sp.p) ~= "table" or (sp.p.s ~= "raid" and sp.p.s ~= "week") or not map(sp.p.n, MAX_PLUS) then return nil, "Plus-Eins" end
    for name, c in pairs(sp.p.n) do
        if not nameOk(name) or not int(c, 0, 999) then return nil, "Plus-Eins" end
    end
    if so == nil then return true end
    if type(so) ~= "table" or so.k ~= key or so.r ~= sp.r then return nil, "Offiziersteil" end
    if not map(so.n, MAX_AWARDS + MAX_GONE) or not map(so.b, MAX_BENCH) or not isList(so.x, MAX_KILLS) then return nil, "Offiziersteil" end
    if so.l ~= nil then
        if not isList(so.l, MAX_LINEAGE) then return nil, "Offiziersteil" end
        for _, x in ipairs(so.l) do
            if type(x) ~= "table" or not int(x[1], 0, MAX_TERM) or not nameOk(x[2]) or not int(x[3], 0, MAX_REV) then
                return nil, "Offiziersteil"
            end
        end
    end
    for id, e in pairs(so.n) do
        if not ids[id] or type(e) ~= "table" or not noteOk(e[1], 60) or not (e[2] == "" or nameOk(e[2])) or not flag(e[3]) then
            return nil, "Notiz"
        end
    end
    for name, e in pairs(so.b) do
        if not nameOk(name) or name:find("%d") or type(e) ~= "table" or not at(e[1])
            or not (type(e[2]) == "string" and #e[2] <= 20 and e[2]:match("^%u*$")) or not flag(e[3])
            or not (e[4] == "-" or nameOk(e[4])) or not noteOk(e[5], 40) then
            return nil, "Ersatzbank"
        end
    end
    for _, r in ipairs(so.x) do
        if type(r) ~= "table" or not int(r[1], 0, 99999999) or not text(r[2], 80) or r[2] == "" or not at(r[3]) or not at(r[4])
            or not flag(r[5]) or not int(r[6], 0, 100) or not int(r[7], 0, 1000) or not KILL_SRC[r[8]] or not int(r[9], 0, 100) then
            return nil, "Kill"
        end
    end
    if ns.SyncHashOf(sp, so) ~= sp.h then return nil, "Prüfsumme" end   -- l10n-ok: reason code
    return true
end

-- Applying a snapshot: new tables first, then the swap; s and its lists keep their identity
local function sameKill(k, r)
    if (k.ok and 1 or 0) ~= r[5] then return false end
    if r[1] ~= 0 then
        if k.enc ~= r[1] then return false end
    elseif tostring(k.name or ""):lower() ~= r[2]:lower() then
        return false
    end
    return math.abs((k.t or 0) - r[4]) <= SAME_FIGHT
end

local function fill(list, items)
    for i = #list, 1, -1 do list[i] = nil end
    for i, v in ipairs(items) do list[i] = v end
end

local function insertByTime(out, x)
    local pos = #out + 1
    for j, o in ipairs(out) do
        if (o.t or 0) > (x.t or 0) then pos = j break end
    end
    table.insert(out, pos, x)
end

local relayer, firstWishes
local journalToWishes

local apply
do
local listed = setmetatable({}, { __mode = "k" })   -- kills a keeper's snapshot named: one entered by hand goes when he deleted it
function apply(s, sp, so, from)
    local t0 = sp.t0
    local n = so and so.n or {}
    local first = type(s.sync) ~= "table" or not s.sync.keeper or not ns.SameName(s.sync.keeper, from)
    local known = {}
    for _, r in ipairs(sp.a) do known[r[1]] = true end
    for _, r in ipairs(sp.g) do known[r[1]] = true end
    local pool = {}
    for _, x in ipairs(s.awards or {}) do if x.id then pool[x.id] = x end end
    for _, x in ipairs(s.gone or {}) do if x.id then pool[x.id] = x end end
    local function extra(x)
        local e = so and n[x.id]
        if e then
            x.note = e[1] ~= "" and e[1] or nil
            x.orig = e[2] ~= "" and e[2] or nil
            x.manual = e[3] == 1 or nil
        elseif not so and pool[x.id] then
            -- the public part alone knows no officer fields: what this client holds stays (an officer in the raider view would else
            -- lose them and send them lost as the next keeper; audit 2026-11-07)
            local old = pool[x.id]
            x.note, x.orig, x.manual = old.note, old.orig, old.manual
        end
    end
    -- a keeper before 2.165.0 sends no choice: what this client holds stays
    local function plusOf(id, code)
        if sp.pc ~= 1 then return pool[id] and pool[id].plus or nil end
        return PLUS[code]
    end
    local newA, newG = {}, {}
    for _, r in ipairs(sp.a) do
        local x = { id = r[1], name = r[2], item = r[3], t = t0 + r[4], kind = r[5], src = r[6], to = r[7],
                    v = r[8] > 0 and r[8] or nil, edited = r[9] ~= 0 and (t0 + r[9]) or nil,
                    plus = plusOf(r[1], r[10]) }
        extra(x)
        newA[#newA + 1] = x
    end
    for _, r in ipairs(sp.g) do
        local x = { id = r[1], item = r[2], t = t0 + r[3], deleted = t0 + r[4], name = r[5], kind = r[6] or "-", src = r[7] or "?",
                    to = r[8] or "player", v = (r[9] or 0) > 0 and r[9] or nil, plus = plusOf(r[1], r[10]) }
        extra(x)
        newG[#newG + 1] = x
    end
    for _, x in ipairs(s.awards or {}) do
        if not known[x.id] then insertByTime(newA, x) end
    end
    for _, x in ipairs(s.gone or {}) do
        if not known[x.id] then newG[#newG + 1] = x end
    end
    local ownA, ownB = {}, {}
    if first then
        for _, x in ipairs(s.awards or {}) do
            if not known[x.id] then ownA[#ownA + 1] = x end
        end
        if so then
            for name, e in pairs(s.bench or {}) do
                if not so.b[name] then ownB[name] = e end
            end
        end
    end
    local newB, addKills
    local named = {}
    if so then
        newB = {}
        local count = 0
        for name, e in pairs(so.b) do
            newB[name] = { t = e[1], class = e[2], self = e[3] == 1 or nil, by = e[4] ~= "-" and e[4] or nil, note = e[5] ~= "" and e[5] or nil }
            count = count + 1
        end
        -- the first snapshot of a keeper keeps the own entries it does not have (the bench holds 40)
        if first then
            for name, e in pairs(s.bench or {}) do
                if not newB[name] and count < MAX_BENCH then
                    newB[name] = e
                    count = count + 1
                end
            end
        end
        addKills = {}
        for _, r in ipairs(so.x) do
            -- of two alike (entered twice) each header names one
            local found
            for _, k in ipairs(s.kills or {}) do
                if sameKill(k, r) then
                    found = k
                    if not named[k] then break end
                end
            end
            if found then
                listed[found], named[found] = true, true
            else
                addKills[#addKills + 1] = { enc = r[1], name = r[2], start = r[3], t = r[4], ok = r[5] == 1, size = r[6], diff = r[7],
                                            src = r[8], n = r[9], who = {} }
            end
        end
    end
    local function keep(list)
        for i, x in ipairs(list) do
            local old = known[x.id] and pool[x.id]
            if old and old ~= x then
                for k in pairs(old) do old[k] = nil end
                for k, v in pairs(x) do old[k] = v end
                list[i] = old
            end
        end
    end
    keep(newA)
    keep(newG)
    s.awards = s.awards or {}
    s.gone = s.gone or {}
    fill(s.awards, newA)
    fill(s.gone, newG)
    if so then
        s.bench = type(s.bench) == "table" and s.bench or {}
        for k in pairs(s.bench) do s.bench[k] = nil end
        for k, v in pairs(newB) do s.bench[k] = v end
        s.kills = s.kills or {}
        -- not from a new keeper, who may have missed it, nor from a list cut at its limit
        if not first and #so.x < MAX_KILLS then
            for i = #s.kills, 1, -1 do
                local k = s.kills[i]
                if k.src == "hand" and listed[k] and not named[k] then table.remove(s.kills, i) end
            end
        end
        for _, k in ipairs(addKills) do
            s.kills[#s.kills + 1] = k
            listed[k] = true
        end
        table.sort(s.kills, function(x, y)
            if (x.t or 0) ~= (y.t or 0) then return (x.t or 0) < (y.t or 0) end
            return (x.start or x.t or 0) < (y.start or y.t or 0)
        end)
    end
    local plus = { s = sp.p.s, n = {} }
    for name, c in pairs(sp.p.n) do plus.n[name] = c end
    s.sync = type(s.sync) == "table" and s.sync or {}
    s.sync.key, s.sync.rev, s.sync.hash, s.sync.keeper, s.sync.at, s.sync.plus = sp.k, sp.r, sp.h, from, time(), plus
    s.sync.term = sp.e
    -- a state taken without the officer part: the checksum is the keeper's, but this client lacks the officer fields (officer
    -- view: asked for again; a new keeper gathers them first)
    s.sync.pub = (not so) or nil
    if so then s.sync.lin = linFrom(so.l) end
    stats.applied = stats.applied + 1
    if role ~= "keeper" and so then journalToWishes(s) end
    relayer(s)
    if first then firstWishes(s, ownA, ownB) end
    if role == "follower" then flush() end
    ns.Fire("DATA_CHANGED")
    ns.Fire("SYNC_STATE")
end
end

local function stFields(s, key, claim)
    local sync = s and type(s.sync) == "table" and s.sync or nil
    local flags = "-"
    if claim then
        local ml = masterLooter()
        flags = (ml and ns.SameName(ml, me())) and "KM" or "K"
    end
    return { key, tostring(revOf(s)), (sync and isHash(sync.hash)) and sync.hash or ZERO, flags, tostring(termOf(s)) }
end

local function sendST(s, key, claim, target)
    if not ns.CommAvailable() or not key then return end
    if target then
        ns.CommSend("ST", stFields(s, key, claim), "WHISPER", target, { key = "STW:" .. target:lower(), ttl = 120 })
        return
    end
    ns.CommSend("ST", stFields(s, key, claim), "RAID", nil, { key = "ST:" .. key, ttl = 600 })
    if claim then lastST = now() end
end

local function broadcast(s)
    local key = ns.RaidKey(s)
    if not key or not ready() then return end
    s.sync = type(s.sync) == "table" and s.sync or { rev = 0 }
    stamp(s)
    local sp, so = ns.SyncBuild(s)
    s.sync.key, s.sync.hash, s.sync.keeper, s.sync.at = key, sp.h, me(), time()
    s.sync.pub = nil
    local ok, why = ns.CommSendBlob("SP", key, sp, "RAID", nil, { key = "SP:" .. key, ttl = DATA_TTL })
    if not ok then
        if why == L["Daten zu groß."] and not warnedSize then   -- Comm's reason (translated)
            warnedSize = true
            ns.msg(L["Der Raid-Stand ist zu groß für den Abgleich."])
        end
        return
    end
    for low, name in pairs(officers) do
        if not ns.SameName(name, me()) and ns.InMyGroup(name) and ns.IsVerifiedOfficer(name) ~= false then
            ns.CommSendBlob("SO", key, so, "WHISPER", name, { key = "SO:" .. key .. ":" .. low, ttl = DATA_TTL })
        end
    end
    lastSent[key] = s.sync.rev
    sendST(s, key, true)
end

-- Plans the snapshot: 3 s after the last change, at most 10 s after the first; soon: right away.
local function schedule(s, soon)
    local t = now()
    sendFirst = sendFirst or t
    local due = soon and t or math.min(t + SEND_AFTER, sendFirst + SEND_LATEST)
    local token = {}
    sendToken = token
    C_Timer.After(math.max(0, due - t), function()
        if sendToken ~= token then return end
        sendToken, sendFirst = nil, nil
        local cur, key = running()
        if role == "keeper" and cur and key == roleKey then broadcast(cur) end
    end)
end

local update
local adopt, onOP
local replayOwn

local function journal(s)
    if type(s.sync.mine) ~= "table" then s.sync.mine = {} end
    return s.sync.mine
end

local function finishTakeover()
    local t = takeover
    takeover = nil
    local s, key = running()
    if role ~= "keeper" or not s or key ~= roleKey then
        deferred = {}
        return
    end
    s.sync = type(s.sync) == "table" and s.sync or {}
    s.sync.key = key
    local old = journal(s)
    local own = lineage(s)[me():lower()]
    local ownRev = revOf(s)
    local best, from = t and t.key == key and t.best, nil
    if best and order(best.sp.e, best.sp.r, termOf(s), gatherRev(s)) > 0 and ns.SyncCheck(best.sp, best.so, s) then
        apply(s, best.sp, best.so, best.from)
        from = best.from
    end
    local replay = {}
    if from then
        local lin = lineage(s)
        s.sync.mine = {}
        for _, e in ipairs(old) do
            if type(e) == "table" and type(e.op) == "table" and not included(lin, e) then replay[#replay + 1] = e end
        end
        if linOk("x", own) then linNote(lin, me(), own[1], own[2]) end
    end
    -- the term and revision carry on above everything seen (the revision also above the own), so no follower takes the new state
    -- for old
    local sn = seen[key]
    s.sync.term = math.min(MAX_TERM, math.max(termOf(s), sn and sn.e or 0) + 1)
    s.sync.rev = math.min(MAX_REV, math.max(revOf(s), ownRev, sn and sn.r or 0) + 1)
    s.sync.keeper = me()
    stamp(s)
    adopt(s)
    for _, e in ipairs(replay) do replayOwn(s, key, e, from) end
    sendToken, sendFirst = nil, nil
    broadcast(s)
    local list = deferred
    deferred = {}
    for _, d in ipairs(list) do onOP(d[1], d[2], d[3], d[4]) end
end

-- A new keeper gathers first: it asks the raid (and by whisper every officer it knows and the old keeper) for any state newer
-- than its own, waits 10 s (in the lockdown until 10 s after it), takes the newest and only then sends its own, one term
-- above everything seen. So a keeper that missed changes (relog, lost connection, keeper change) never sends an older raid
-- over them.
local function beginKeeper(s, key, old)
    keptKey = key
    lastGather[key], gatherDue[key] = now(), nil
    sendToken, sendFirst = nil, nil
    local token = {}
    takeover = { key = key, token = token, deadline = now() + TAKEOVER_WAIT, cands = {} }
    local fields = { key, tostring(gatherRev(s)), "PO", tostring(termOf(s)), "G" }
    ns.CommSend("RQ", fields, "RAID", nil, { key = "RQG:" .. key })
    local asked = {}
    local function whisper(name)
        if type(name) ~= "string" or ns.SameName(name, me()) or asked[name:lower()] or not ns.InMyGroup(name) then return end
        asked[name:lower()] = true
        ns.CommSend("RQ", fields, "WHISPER", name, { key = "RQG:" .. key .. ":" .. name:lower() })
    end
    whisper(old)
    for _, name in pairs(officers) do whisper(name) end
    whisper(seen[key] and seen[key].name)
    takeover.asked = asked
    local function wait()
        if not takeover or takeover.token ~= token then return end
        if ns.CommHeld() then takeover.deadline = math.max(takeover.deadline, now() + TAKEOVER_WAIT) end
        if now() >= takeover.deadline then return finishTakeover() end
        C_Timer.After(1, wait)
    end
    -- re-arms itself: /amisia leistung (F-184)
    wait = ns.Perf.Wrap("Timer Sync takeover", wait)
    C_Timer.After(1, wait)
end

local function gatherAnswered(name)
    local t = takeover
    if not t or not t.asked or not t.asked[name:lower()] then return end
    t.asked[name:lower()] = nil
    if next(t.asked) == nil then finishTakeover() end
end

local function regather()
    local s, key = running()
    if role ~= "keeper" or not s or key ~= roleKey or takeover or not gatherDue[key] then return end
    local sn = seen[key]
    if not sn or order(sn.e, sn.r, termOf(s), revOf(s)) <= 0 then
        gatherDue[key] = nil
        return
    end
    if lastGather[key] and now() - lastGather[key] < GATHER_GAP then return end
    beginKeeper(s, key, nil)
end

-- A state of key (term e, revision r) from name: a keeper that is behind gathers again. Officers count with their term; a
-- raider's notice lifts the term by at most 8.
local function heardNewer(key, e, r, name, officer)
    local s, k = running()
    if role ~= "keeper" or not s or k ~= key or roleKey ~= key then return end
    if not whole(e, MAX_TERM) or not whole(r, MAX_REV) or order(e, r, termOf(s), revOf(s)) <= 0 then return end
    if officer then
        noteSeen(key, e, r, name)
    else
        noteSeen(key, math.min(e, termOf(s) + RAIDER_TERM_STEP), r, nil)
    end
    gatherDue[key] = true
    regather()
end

local function handOver(new)
    sendToken, sendFirst, takeover = nil, nil, nil
    if not new or ns.SameName(new, me()) then return end
    if ns.Get("sync.notify") == false then return end
    local r = rankOf(new, masterLooter())
    ns.msg(L["%s hält jetzt den Raid-Stand%s. Deine Änderungen gehen an ihn."]:format(new,
        r == 1 and L[" (Plündermeister)"] or r == 2 and L[" (Schlachtzugsleiter)"] or ""))
end

update = function()
    local s, key = running()
    local claimNow = selfClaims()
    if claimNow ~= claiming or (claimNow and key ~= claimKey) then
        local oldKey = claimKey
        claiming, claimKey = claimNow, claimNow and key or nil
        if claimNow then
            sendST(s, key, true)
        elseif oldKey then
            -- the claim ends: one state without K takes it back on every client
            sendST(sessionFor(oldKey), oldKey, false)
        end
    end
    local k = (key and ready()) and elect(key) or nil
    local newRole = k and (ns.SameName(k, me()) and "keeper" or "follower") or nil
    local same = (k == nil and keeperName == nil) or (k ~= nil and keeperName ~= nil and ns.SameName(k, keeperName))
    if newRole == role and key == roleKey and same then return end
    local oldRole, oldKeeper, oldKey = role, keeperName, roleKey
    role, roleKey, keeperName = newRole, key, k
    if oldRole == "keeper" and (newRole ~= "keeper" or key ~= oldKey) then
        sendToken, sendFirst, takeover = nil, nil, nil
        deferred = {}   -- their senders ask the next keeper
    end
    if newRole == "follower" and keptKey and keptKey == key then
        keptKey = nil
        handOver(k)
    end
    if newRole == "keeper" and (oldRole ~= "keeper" or key ~= oldKey) then
        beginKeeper(s, key, oldKey == key and oldKeeper or nil)
    end
    if newRole == "follower" then flush() end
    ns.Fire("SYNC_STATE")
end

function ns.SyncKeeperName()
    local _, key = running()
    if not key or key ~= roleKey then return nil end
    return keeperName
end

function ns.SyncIsKeeper() return role == "keeper" and ns.SyncKeeperName() ~= nil end

function ns.SyncStats()
    local out = {}
    for k, v in pairs(stats) do out[k] = v end
    return out
end

-- Changes of the keeper: Awards.lua, Bench.lua and RaidLog.lua report every change here. op: "add" (info.a), "edit" (info.id,
-- info.fields, info.was), "delete", "restore" (info.id), "rename" (info.from, info.to, info.ids), "bench+" (info.name, info.e),
-- "bench-" (info.name), "kill+"/"kill-" (info.k). On the keeper a change of the running raid counts the award's revision (a.v)
-- and the raid's (rev) and plans a snapshot; on an officer that does not keep the raid it becomes a wish to the keeper.
local wishFrom, wishesOf, remember
function ns.SyncNote(op, s, info)
    if ns.AwardsIsQuiet and ns.AwardsIsQuiet() then return end
    local cur, key = running()
    if type(s) ~= "table" or s ~= cur or not ready() then return end
    update()
    info = type(info) == "table" and info or {}
    if role ~= "keeper" or roleKey ~= key or takeover then
        if ns.IsOfficerView() then wishFrom(s, key, op, info) end
        return
    end
    s.sync = type(s.sync) == "table" and s.sync or {}
    local ws = wishesOf(s, op, info)
    local bases = {}
    for i, w in ipairs(ws) do
        local a = w.op ~= "add" and w.id and ns.FindAward(s, w.id)
        bases[i] = num(a and a.v)
    end
    local function bump(id)
        local a = id and ns.FindAward(s, id)
        if a then a.v = num(a.v) + 1 end
    end
    if type(info.a) == "table" then info.a.v = num(info.a.v) + 1 end
    bump(info.id)
    for _, id in ipairs(info.ids or {}) do bump(id) end
    s.sync.key = key
    s.sync.rev = math.min(MAX_REV, revOf(s) + 1)
    s.sync.at = time()
    stamp(s)
    for i, w in ipairs(ws) do remember(s, w, bases[i]) end
    schedule(s)
end

-- Wishes: an officer's change goes to the keeper, who decides and sends the result
-- A wish waits in s.sync.pending as { opid, op, base, t, tries, at, to }: op is the change in the own form ({ op = "add", id,
-- a } | { op = "edit", id, fields, was } | { op = "delete", id, was } | { op = "restore", id, fields } | { op = "bench+", name,
-- e } | { op = "bench-", name } | { op = "kill+"|"kill-", k }), base the award's revision it was made on, at/to when and to
-- whom it went last. fields and was hold name, kind, note and to (false: no value).
local function copy(t)
    local c = {}
    for k, v in pairs(type(t) == "table" and t or {}) do c[k] = v end
    return c
end

local serverTime = ns.ServerTime

-- A wish id: the time and a running number (no math.random, whose sequence the award ids use). Unique per client; the keeper
-- keeps answers per sender and id.
local opSeq
local function newOpid(s)
    opSeq = (opSeq or math.floor(now() * 1000)) % 65536 + 1
    local id = ("%08x%04x"):format(serverTime() % 4294967296, opSeq % 65536)
    local sync = type(s.sync) == "table" and s.sync or {}
    for _, list in ipairs({ sync.pending, sync.mine }) do
        for _, p in ipairs(type(list) == "table" and list or {}) do
            if type(p) == "table" and p.opid == id then return newOpid(s) end
        end
    end
    return id
end

local function syncOf(s)
    if type(s.sync) ~= "table" then s.sync = {} end
    s.sync.key = s.sync.key or ns.RaidKey(s)
    return s.sync
end

local function pendingOf(s)
    local sync = syncOf(s)
    if type(sync.pending) ~= "table" then sync.pending = {} end
    return sync.pending
end

local function awardCopy(a)
    return { id = a.id, name = a.name, item = a.item, t = math.floor(num(a.t)), kind = a.kind or "-", src = plainText(a.src, 80),
             to = a.to or "player", note = a.note, orig = a.orig, manual = a.manual and true or nil, plus = a.plus }
end

local function fieldsOf(a)
    local out = {}
    for _, k in ipairs(FIELDS) do
        if a[k] == nil then out[k] = false else out[k] = a[k] end
    end
    return out
end

local function norm(v)
    if v == nil or v == false then return "" end
    return tostring(v)
end

local function editFields(f)
    local out = {}
    for k, v in pairs(type(f) == "table" and f or {}) do
        if v == false then
            if k == "note" or k == "plus" then out[k] = "" end
        else
            out[k] = v
        end
    end
    return out
end

local function waitingFor(s, id)
    local list = type(s) == "table" and type(s.sync) == "table" and type(s.sync.pending) == "table" and s.sync.pending or {}
    for _, p in ipairs(list) do
        if type(p.op) == "table" and p.op.id == id then return true end
    end
    return false
end

local function wire(key, p)
    local o = p.op
    local t = { k = key, o = p.opid, b = num(p.base), op = o.op, id = o.id }
    local function strings(f)
        if type(f) ~= "table" then return nil end
        local out = {}
        for _, k in ipairs(FIELDS) do
            if f[k] ~= nil then out[k] = norm(f[k]) end
        end
        return out
    end
    if o.op == "add" then
        local a = o.a
        t.a = { a.id, a.name, a.item, a.t, a.kind, a.src, a.to, a.note or "", a.orig or "", a.manual and 1 or 0, PLUS[a.plus] }
    elseif o.op == "edit" or o.op == "restore" then
        t.f, t.w = strings(o.fields), strings(o.was)
    elseif o.op == "delete" then
        t.w = strings(o.was)
    elseif o.op == "bench+" then
        local e = o.e
        t.n, t.e = o.name, { math.floor(num(e.t)), e.class or "", e.self and 1 or 0, e.by or "-", e.note or "" }
    elseif o.op == "bench-" then
        t.n = o.name
    elseif o.op == "kill+" or o.op == "kill-" then
        local k = o.k
        t.x = { k.enc, k.name, k.start, k.t, k.ok and 1 or 0 }
    end
    return t
end

local function sendWish(key, p)
    if not keeperName then return end
    if ns.CommSendBlob("OP", key, wire(key, p), "WHISPER", keeperName, { key = "OP:" .. p.opid, ttl = OP_TTL }) then
        p.tries = num(p.tries) + 1
        p.at = now()
        p.to = keeperName
    end
end

-- Sends the waiting wishes of the running raid to the keeper: unsent ones and those of an earlier keeper at once, others
-- again 30 s after the last try (5 tries; force starts anew). In the lockdown the queue holds them and no tries are used up.
-- A waiting wish as this client wrote it (the saved file may have been edited by hand).
local NEEDS = { add = "a", ["bench+"] = "e", ["kill+"] = "k", ["kill-"] = "k" }
local function wellFormed(p)
    if type(p) ~= "table" or not idOk(p.opid) or type(p.op) ~= "table" or type(p.op.op) ~= "string" then return false end
    local need = NEEDS[p.op.op]
    return need == nil or type(p.op[need]) == "table"
end

flush = function(force)
    local s, key = running()
    if not s or role ~= "follower" or roleKey ~= key or not keeperName or not ready() then return end
    local list = type(s.sync) == "table" and s.sync.pending
    if type(list) ~= "table" or #list == 0 then return end
    local held, t = ns.CommHeld(), now()
    for _, p in ipairs(list) do
        if wellFormed(p) then
            if force or not p.to or not ns.SameName(p.to, keeperName) then p.tries = 0 end
            if num(p.tries) == 0 then
                sendWish(key, p)
            elseif held then
                p.at = t
            elseif num(p.tries) < MAX_TRIES and (type(p.at) ~= "number" or p.at > t or t - p.at >= RETRY_AFTER) then
                sendWish(key, p)
            end
        end
    end
end

local function merge(list, s, w)
    for i = #list, 1, -1 do
        local p = list[i]
        local o = wellFormed(p) and p.op or {}
        if w.id and o.id == w.id then
            if num(p.tries) > 0 then return false end
            if o.op == "add" then
                local a, _, gone = ns.FindAward(s, w.id)
                if w.op == "delete" or gone or not a then
                    table.remove(list, i)
                    return true
                end
                if w.op == "edit" then
                    o.a = awardCopy(a)
                    return true
                end
            elseif o.op == "edit" and w.op == "edit" and type(o.fields) == "table" and type(o.was) == "table" then
                for k, v in pairs(w.fields) do
                    if o.fields[k] == nil then o.was[k] = w.was[k] end
                    o.fields[k] = v
                end
                return true
            end
            return false
        elseif w.name and o.name == w.name and (w.op == "bench+" or w.op == "bench-") and (o.op == "bench+" or o.op == "bench-") then
            if num(p.tries) > 0 then return false end
            p.op = w
            return true
        end
    end
    return false
end

local function queueWish(s, key, w, base, noMerge)
    local list = pendingOf(s)
    stats.wishes = stats.wishes + 1
    if noMerge or not merge(list, s, w) then
        local a = w.id and ns.FindAward(s, w.id)
        list[#list + 1] = { opid = newOpid(s), op = w, base = base or num(a and a.v), t = serverTime(), tries = 0 }
        while #list > MAX_PENDING do
            local old = table.remove(list, 1)
            if role == "follower" and keeperName then
                sendWish(key, old)
            elseif not fullSaid[key] then
                fullSaid[key] = true
                ns.msg(L["Zu viele wartende Änderungen für den Raid-Stand. Die älteste wird nicht abgeglichen."])
            end
        end
    end
    flush()
    ns.Fire("SYNC_STATE")
end

-- A change as wishes (the form of s.sync.pending). A rename is one change of the name per award.
wishesOf = function(s, op, info)
    local w
    if op == "rename" then
        local out = {}
        for _, id in ipairs(info.ids or {}) do
            local a = ns.FindAward(s, id)
            if a then out[#out + 1] = { op = "edit", id = id, fields = { name = a.name }, was = { name = info.from } } end
        end
        return out
    elseif op == "add" and type(info.a) == "table" then
        w = { op = "add", id = info.a.id, a = awardCopy(info.a) }
    elseif op == "edit" and info.id then
        w = { op = "edit", id = info.id, fields = copy(info.fields), was = copy(info.was) }
    elseif op == "delete" and info.id then
        local a = ns.FindAward(s, info.id)
        w = { op = "delete", id = info.id, was = a and fieldsOf(a) or {} }
    elseif op == "restore" and info.id then
        w = { op = "restore", id = info.id }
    elseif op == "bench+" and type(info.name) == "string" and type(info.e) == "table" then
        local e = info.e
        w = { op = "bench+", name = info.name, e = { t = math.floor(num(e.t)), class = e.class or "", self = e.self and true or nil,
                                                    by = e.by, note = e.note } }
    elseif op == "bench-" and type(info.name) == "string" then
        w = { op = "bench-", name = info.name }
    elseif (op == "kill+" or op == "kill-") and type(info.k) == "table" then
        local k = info.k
        -- every recorder reads the boss fights itself: only kills entered by hand are wished
        if op == "kill+" and k.src ~= "hand" then return {} end
        w = { op = op, k = { enc = math.floor(num(k.enc)), name = plainText(k.name, 80), start = math.floor(num(k.start or k.t)),
                             t = math.floor(num(k.t)), ok = k.ok ~= false } }
    end
    return { w }
end

wishFrom = function(s, key, op, info)
    for _, w in ipairs(wishesOf(s, op, info)) do queueWish(s, key, w) end
end

-- A change of this keeper into its journal: the wish it would be, the award's revision before it, and the term and revision of
-- the state that holds it first.
remember = function(s, w, base)
    if type(w) ~= "table" then return end
    local list = journal(s)
    list[#list + 1] = { opid = newOpid(s), op = w, base = num(base), term = termOf(s), rev = revOf(s), t = serverTime() }
    while #list > MAX_JOURNAL do table.remove(list, 1) end
end

-- A former keeper's journal on the new keeper's state: what its lineage holds is done, the rest goes to the new keeper as
-- wishes (edits and deletions too, on their old revision).
journalToWishes = function(s)
    local list = type(s.sync) == "table" and s.sync.mine
    if type(list) ~= "table" or #list == 0 then return end
    local lin, wishes = s.sync.lin, pendingOf(s)
    s.sync.mine = {}
    for _, e in ipairs(list) do
        if type(e) == "table" and type(e.op) == "table" and not included(lin, e) then
            local opid = idOk(e.opid) and e.opid or newOpid(s)
            for _, p in ipairs(wishes) do
                if p.opid == opid then opid = newOpid(s) break end
            end
            wishes[#wishes + 1] = { opid = opid, op = e.op, base = num(e.base), t = serverTime(), tries = 0 }
            stats.wishes = stats.wishes + 1
        end
    end
    while #wishes > MAX_PENDING do table.remove(wishes, 1) end
end

local function localApply(s, o)
    if o.op == "add" then
        if not ns.FindAward(s, o.id) then
            local a = o.a
            local x = ns.AddAwardTo(s, { id = a.id, name = a.name, item = a.item, kind = a.kind, src = a.src, t = a.t, to = a.to,
                                         note = a.note, manual = a.manual, plus = a.plus })
            if x then x.orig = a.orig end
        end
    elseif o.op == "edit" then
        local _, _, gone = ns.FindAward(s, o.id)
        if gone == false then ns.EditAward(s, o.id, editFields(o.fields)) end
    elseif o.op == "delete" then
        ns.DeleteAward(s, o.id)
    elseif o.op == "restore" then
        ns.RestoreAward(s, o.id)
        if o.fields then ns.EditAward(s, o.id, editFields(o.fields)) end
    elseif o.op == "bench+" and type(s.bench) == "table" then
        s.bench[o.name] = copy(o.e)
    elseif o.op == "bench-" and type(s.bench) == "table" then
        s.bench[o.name] = nil
    end
end

-- The own waiting wishes on top of a new snapshot, so the page shows what this officer did until the keeper confirms or refuses.
relayer = function(s)
    local list = type(s.sync) == "table" and s.sync.pending
    if type(list) ~= "table" or #list == 0 then return end
    ns.AwardsQuiet(function()
        for _, p in ipairs(list) do
            if type(p.op) == "table" then
                local ok, err = pcall(localApply, s, p.op)
                if not ok then ns.ReportError(err) end
            end
        end
    end)
end

-- The first snapshot of a raid or of a new keeper: every own living award it knows neither as award nor tombstone, and every
-- own bench entry it lacks, goes to the keeper as a wish (unless one waits). Nothing entered before a keeper was there is lost.
firstWishes = function(s, ownA, ownB)
    if role ~= "follower" or not ns.IsOfficerView() or not ready() then return end
    local cur, key = running()
    if s ~= cur then return end
    local waiting = {}
    for _, p in ipairs(type(s.sync.pending) == "table" and s.sync.pending or {}) do
        local o = type(p.op) == "table" and p.op or {}
        if o.id then waiting[o.id] = true end
        if o.name then waiting["bench:" .. o.name] = true end
    end
    for _, x in ipairs(ownA) do
        local a, _, gone = ns.FindAward(s, x.id)
        if a and not gone and not waiting[x.id] then wishFrom(s, key, "add", { a = a }) end
    end
    for name, e in pairs(ownB) do
        if not waiting["bench:" .. name] and type(s.bench) == "table" and s.bench[name] then wishFrom(s, key, "bench+", { name = name, e = e }) end
    end
end

adopt = function(s)
    local list = type(s.sync) == "table" and s.sync.pending
    if type(list) ~= "table" or #list == 0 then return end
    for _, p in ipairs(list) do
        local a = type(p.op) == "table" and p.op.id and ns.FindAward(s, p.op.id)
        if type(p.op) == "table" then remember(s, p.op, a and num(a.v) or 0) end
        if a then a.v = num(a.v) + 1 end
    end
    s.sync.pending = {}
end

-- The keeper takes a wish: checked whole, applied with the book's own functions, quietly
-- A time of a wish: whole seconds within the raid's days, as SyncCheck wants every snapshot time.
local function timeOk(v, s)
    local lo, hi = dayRange(s.date)
    return lo ~= nil and int(v, lo, hi)
end

local function parseAward(r, s)
    if type(r) ~= "table" or not idOk(r[1]) or not nameOk(r[2]) or not int(r[3], 1, 999999) or not timeOk(r[4], s)
        or not KINDS[r[5]] or not text(r[6], 80) or r[6] == "" or not TARGETS[r[7]] or not noteOk(r[8], 60)
        or not (r[9] == "" or nameOk(r[9])) or not flag(r[10])
        or (r[11] ~= nil and not int(r[11], 1, 2)) then
        return nil
    end
    return { id = r[1], name = r[2], item = r[3], t = r[4], kind = r[5], src = r[6], to = r[7], note = r[8] ~= "" and r[8] or nil,
             orig = r[9] ~= "" and r[9] or nil, manual = r[10] == 1 or nil, plus = PLUS[r[11]] }
end

local function parseFields(f)
    if type(f) ~= "table" then return nil end
    local out = {}
    for k, v in pairs(f) do
        if k == "name" then
            if not nameOk(v) then return nil end
        elseif k == "kind" then
            if not KINDS[v] then return nil end
        elseif k == "to" then
            if not TARGETS[v] then return nil end
        elseif k == "note" then
            if not noteOk(v, 60) then return nil end
        elseif k == "plus" then
            if v ~= "" and v ~= "yes" and v ~= "no" then return nil end
        else
            return nil
        end
        out[k] = v
    end
    return out
end

local function parseWas(w)
    local out = {}
    if type(w) ~= "table" then return out end
    for _, k in ipairs(FIELDS) do
        if type(w[k]) == "string" and #w[k] <= 80 then out[k] = w[k] end
    end
    return out
end

-- A conflict: the award changed since the officer's revision, and a field of the wish was changed to something else than both
-- what the officer saw and what he wants.
local function conflicting(a, base, fields, was)
    if base >= num(a.v) then return false end
    for k, mine in pairs(fields) do
        local cur = norm(a[k])
        if cur ~= norm(mine) and (was[k] == nil or cur ~= norm(was[k])) then return true end
    end
    return false
end

local function touched(a, was)
    for _, k in ipairs(FIELDS) do
        if was[k] ~= nil and norm(a[k]) ~= norm(was[k]) then return true end
    end
    return false
end

local function editQuiet(s, a, fields)
    local before = fieldsOf(a)
    local x = ns.AwardsQuiet(ns.EditAward, s, a.id, editFields(fields))
    if not x then return nil end
    for _, k in ipairs(FIELDS) do
        if norm(a[k]) ~= norm(before[k]) then return true end
    end
    return false
end

local function findKill(s, r)
    for _, k in ipairs(s.kills or {}) do
        if sameKill(k, r) then return k end
    end
    return nil
end

-- "OK" and the award's revision, or the reason of a refusal and the current revision.
local function take(s, name, w)
    local op, base = w.op, w.b
    if type(base) ~= "number" then return "BAD", 0 end
    local changed, id = false, nil
    local jw, jbase = nil, 0    -- the change for the journal and the award's revision before it
    if op == "add" then
        local x = parseAward(w.a, s)
        if not x then return "BAD", 0 end
        local a = ns.FindAward(s, x.id)
        if a then return "OK", num(a.v) end
        a = ns.AwardsQuiet(ns.AddAwardTo, s, { id = x.id, name = x.name, item = x.item, kind = x.kind, src = x.src, t = x.t, to = x.to,
                                               note = x.note, manual = x.manual, plus = x.plus })
        if not a or a.id ~= x.id then return "BAD", 0 end
        a.orig = x.orig
        a.v = 0
        id, changed = a.id, true
        jw = { op = "add", id = a.id, a = awardCopy(a) }
    elseif op == "edit" or op == "delete" or op == "restore" then
        if not idOk(w.id) then return "BAD", 0 end
        local fields
        if w.f ~= nil then
            fields = parseFields(w.f)
            if not fields then return "BAD", 0 end
        end
        local was = parseWas(w.w)
        local a, _, gone = ns.FindAward(s, w.id)
        if not a then return "GONE", 0 end
        id, jbase = a.id, num(a.v)
        local before = fieldsOf(a)
        if op == "edit" then
            if gone then return "GONE", num(a.v) end
            if not fields then return "BAD", 0 end
            if conflicting(a, base, fields, was) then return "CONFLICT", num(a.v) end
            changed = editQuiet(s, a, fields)
            if changed == nil then return "BAD", num(a.v) end
            jw = { op = "edit", id = a.id, fields = copy(fields), was = before }
        elseif op == "delete" then
            if gone then return "OK", num(a.v) end
            if base < num(a.v) and touched(a, was) then return "CONFLICT", num(a.v) end
            ns.AwardsQuiet(ns.DeleteAward, s, a.id)
            changed = true
            jw = { op = "delete", id = a.id, was = before }
        else
            jw = { op = "restore", id = a.id, fields = fields and copy(fields) or nil }
            if gone then
                ns.AwardsQuiet(ns.RestoreAward, s, a.id)
                changed = true
            end
            if fields then
                local c = editQuiet(s, a, fields)
                if c == nil then return "BAD", num(a.v) end
                changed = changed or c
            end
        end
    elseif op == "bench+" then
        local e = w.e
        if not nameOk(w.n) or w.n:find("%d") or type(e) ~= "table" or not (type(e[2]) == "string" and #e[2] <= 20 and e[2]:match("^%u*$"))
            or not flag(e[3]) or not (e[4] == "-" or nameOk(e[4])) or not noteOk(e[5], 40) then
            return "BAD", 0
        end
        local entry = ns.AwardsQuiet(ns.BenchAdd, s, w.n, { note = e[5] ~= "" and e[5] or nil, class = e[2] ~= "" and e[2] or nil,
                                                            self = e[3] == 1 })
        if not entry then return "BAD", 0 end
        if e[3] ~= 1 then entry.by = e[4] ~= "-" and e[4] or name end
        changed = true
        jw = { op = "bench+", name = w.n, e = { t = math.floor(num(entry.t)), class = entry.class or "", self = entry.self and true or nil,
                                               by = entry.by, note = entry.note } }
    elseif op == "bench-" then
        if not nameOk(w.n) then return "BAD", 0 end
        if ns.IsBenched(s, w.n) then
            ns.AwardsQuiet(ns.BenchRemove, s, w.n)
            changed = true
            jw = { op = "bench-", name = w.n }
        end
    elseif op == "kill+" or op == "kill-" then
        local r = w.x
        -- the times as a snapshot checks them: a kill outside the raid's days would make every following snapshot invalid
        if type(r) ~= "table" or not int(r[1], 0, 99999999) or not text(r[2], 80) or r[2] == "" or not timeOk(r[3], s)
            or not timeOk(r[4], s) or not flag(r[5]) then
            return "BAD", 0
        end
        local k = findKill(s, r)
        if op == "kill+" and not k then
            ns.AwardsQuiet(ns.AddKill, s, { name = r[2], enc = r[1], start = r[3], t = r[4], ok = r[5] == 1 })
            changed = true
        elseif op == "kill-" and k then
            ns.AwardsQuiet(ns.DeleteKill, s, k)
            changed = true
        end
        if changed then jw = { op = op, k = { enc = r[1], name = r[2], start = r[3], t = r[4], ok = r[5] == 1 } } end
    else
        return "BAD", 0
    end
    local a = id and ns.FindAward(s, id)
    if changed then
        if a then a.v = num(a.v) + 1 end
        local sync = syncOf(s)
        sync.rev = math.min(MAX_REV, revOf(s) + 1)
        sync.at = time()
        if id then
            sync.by = type(sync.by) == "table" and sync.by or {}
            sync.by[id] = name
        end
        stamp(s)
        remember(s, jw, jbase)
        stats.taken = stats.taken + 1
        schedule(s)
        ns.Fire("SYNC_STATE")
    end
    return "OK", num(a and a.v)
end

-- A wish at the keeper. Only from a verified officer of the guild in the group (caller checks guild member in the group; here:
-- officer rank). Not keeping the running raid: no answer, the officer tries again or finds the keeper.
onOP = function(name, sender, w, key)
    local s, k = running()
    if role ~= "keeper" or not s or roleKey ~= k then return end
    if takeover then
        if #deferred < MAX_PENDING then deferred[#deferred + 1] = { name, sender, w, key } end
        return
    end
    local opid = w.o
    local memo = name:lower() .. ":" .. opid
    local function reply(kind, fields)
        answeredCount = answeredCount + 1
        if answeredCount > 1000 then answered, answeredCount = {}, 1 end
        answered[memo] = { kind, fields }
        ns.CommSend(kind, fields, "WHISPER", sender, { ttl = OP_TTL })
    end
    if ns.IsVerifiedOfficer(name) ~= true then return reply("NO", { key, opid, "DENIED", "0" }) end
    if key ~= k then return reply("NO", { key, opid, "NORAID", "0" }) end
    local done = answered[memo]
    if done then
        ns.CommSend(done[1], done[2], "WHISPER", sender, { ttl = OP_TTL })
        return
    end
    local ok, verdict, rev = pcall(take, s, name, w)
    if not ok then
        ns.ReportError(verdict)
        verdict, rev = "BAD", 0
    end
    rev = tostring(math.max(0, math.min(999999, math.floor(num(rev)))))
    if verdict == "OK" then
        reply("OK", { key, opid, rev })
    else
        reply("NO", { key, opid, verdict, rev })
    end
end

local function findPending(s, opid)
    local list = type(s.sync) == "table" and s.sync.pending
    if type(list) ~= "table" then return nil end
    for i, p in ipairs(list) do
        if p.opid == opid then return p, i, list end
    end
    return nil
end

local function addConflict(s, p, by, why, rev)
    local sync = syncOf(s)
    sync.conflicts = type(sync.conflicts) == "table" and sync.conflicts or {}
    local o = p.op
    local mine
    if o.op == "delete" then
        mine = { deleted = true }
    elseif o.op == "add" then
        mine = fieldsOf(o.a)
    else
        mine = copy(o.fields)
    end
    table.insert(sync.conflicts, { opid = p.opid, id = o.id, op = o.op, mine = mine, by = by, at = serverTime(), why = why, rev = rev,
                                   wish = o })
    while #sync.conflicts > MAX_CONFLICTS do table.remove(sync.conflicts, 1) end
    stats.conflicts = stats.conflicts + 1
    if ns.Get("sync.notify") ~= false then
        local a = o.id and ns.FindAward(s, o.id)
        local item = (a and a.item) or (o.a and o.a.item)
        ns.msg(L["Konflikt bei %s: %s hat die Vergabe %s. Siehe Seite Vergaben."]:format(ns.ItemName(item or 0), by,
            why == "GONE" and L["gelöscht"] or L["zuerst geändert"]))
    end
end

-- An own journal entry the adopted state lacks: taken again like a wish (on its old revision); a conflict with the adopted
-- state is kept as a conflict of this client.
replayOwn = function(s, key, e, by)
    local p = { opid = idOk(e.opid) and e.opid or newOpid(s), op = e.op, base = num(e.base) }
    if not wellFormed(p) then return end
    local ok, verdict, rev = pcall(function() return take(s, me(), wire(key, p)) end)
    if not ok then
        ns.ReportError(verdict)
        return
    end
    if verdict == "CONFLICT" or verdict == "GONE" then addConflict(s, p, by or me(), verdict, tonumber(rev) or 0) end
end

local function wishKeeper(p, name)
    return (p.to and ns.SameName(p.to, name)) or (keeperName ~= nil and ns.SameName(keeperName, name))
end

function ns.SyncPendingCount(s)
    s = s or ns.Active()
    local list = type(s) == "table" and type(s.sync) == "table" and type(s.sync.pending) == "table" and s.sync.pending or {}
    local stuck = 0
    for _, p in ipairs(list) do
        if num(p.tries) >= MAX_TRIES then stuck = stuck + 1 end
    end
    return #list, stuck
end

-- Whether a change of this award still waits for the keeper. Only in the running raid: afterwards nobody answers any more, the change is
-- simply the own state (a raid without another Amisia officer showed "wartet" on every award for good).
function ns.SyncWaiting(s, id) return s ~= nil and s == running() and waitingFor(s, id) end

function ns.SyncConflicts(s)
    return type(s) == "table" and type(s.sync) == "table" and type(s.sync.conflicts) == "table" and s.sync.conflicts or {}
end

-- Resolves a conflict: take sends the own change again on the keeper's current revision (it wins unless the keeper changed the
-- award once more); otherwise the conflict is dropped and the keeper's state stays. A change of an award the keeper deleted
-- restores it with the change.
function ns.SyncResolve(s, opid, takeIt)
    local list = ns.SyncConflicts(s)
    local c, idx
    for i, x in ipairs(list) do
        if x.opid == opid then c, idx = x, i break end
    end
    if not c then return nil, L["Kein Konflikt."] end
    if takeIt then
        local cur, key = running()
        if s ~= cur then return nil, L["Der Raid läuft nicht mehr; Änderungen bleiben lokal."] end
        local o = type(c.wish) == "table" and c.wish or {}
        local a, _, gone = ns.FindAward(s, o.id)
        if not a then return nil, L["Vergabe nicht mehr vorhanden."] end
        local w
        if o.op == "edit" or o.op == "restore" then
            if gone then
                w = { op = "restore", id = o.id, fields = copy(o.fields) }
            elseif c.why == "GONE" then
                ns.AwardsQuiet(ns.EditAward, s, o.id, editFields(o.fields))
                w = { op = "add", id = o.id, a = awardCopy(a) }
            else
                w = { op = "edit", id = o.id, fields = copy(o.fields), was = {} }
            end
        elseif o.op == "delete" then
            w = { op = "delete", id = o.id, was = {} }
        else
            return nil, L["Diese Änderung kann nicht erneut gesendet werden."]
        end
        table.remove(list, idx)
        if role == "keeper" and roleKey == key and not takeover then
            take(s, me(), wire(key, { opid = newOpid(s), op = w, base = math.max(num(c.rev), num(a.v)) }))
        else
            if w.op ~= "add" then ns.AwardsQuiet(localApply, s, w) end
            queueWish(s, key, w, math.max(num(c.rev), num(a.v)), true)
        end
    else
        table.remove(list, idx)
    end
    ns.Fire("DATA_CHANGED")
    ns.Fire("SYNC_STATE")
    return true
end

-- Following
-- Asks the keeper for the snapshot after 0 to 3 s; want: the revision announced (no request when a snapshot of it arrived in
-- the last 15 s, or when it was refused).
local function request(key, part, target, want)
    if rqBusy[key] then return end
    rqBusy[key] = true
    C_Timer.After(math.random() * RQ_SPREAD, function()
        rqBusy[key] = nil
        if not ready() then return end
        if want and badRev[key] == want then return end
        local l = lastSP[key]
        if want and l and l.r >= want and now() - l.at < SP_FRESH then return end
        -- the keeper's snapshot is coming in right now (its state came first): not asked for again; a set that gets lost asks by itself
        if want and ns.CommIncoming and ns.CommIncoming(target, "SP", key) then return end
        local s = sessionFor(key)
        ns.CommSend("RQ", { key, tostring(math.floor(num(s and type(s.sync) == "table" and s.sync.rev))), part }, "WHISPER", target,
            { key = "RQ:" .. key })
    end)
end

local function hasState(s)
    return type(s.sync) == "table" and type(s.sync.rev) == "number"
end

-- The keeper sent an older state than this client holds: tell him (NW), at most every 20 s, so he gathers the newer one
-- instead of sending the older over it.
local function notice(s, key, target)
    local t = now()
    if noticed[key] and t - noticed[key] < NOTICE_GAP then return end
    noticed[key] = t
    ns.CommSend("NW", { key, tostring(revOf(s)), isHash(s.sync.hash) and s.sync.hash or ZERO, tostring(termOf(s)) }, "WHISPER", target,
        { key = "NW:" .. key })
end

local function compare(s, key, e, rev, hash, sender)
    if badRev[key] == rev then return end
    local sync = hasState(s) and s.sync or nil
    local o = sync and order(e, rev, termOf(s), revOf(s)) or 1
    if o < 0 then return notice(s, key, sender) end
    if officerSelf() then
        if o > 0 or sync.hash ~= hash or pubOnly(s) then request(key, "PO", sender, rev) end
    elseif ns.Get("sync.raiderAwards") ~= false then
        if o > 0 then request(key, "P", sender, rev) end
    end
end

local function fromKeeper(name, key)
    local k = elect(key)
    return k ~= nil and ns.SameName(k, name) and not ns.SameName(k, me())
end

-- 1: the snapshot is newer than the own state (or the same with another checksum: the keeper wins), 0: the same, -1: older
-- (never taken).
local function newer(s, sp)
    if not hasState(s) then return 1 end
    local o = order(sp.e, sp.r, termOf(s), revOf(s))
    if o == 0 and (sp.h ~= s.sync.hash or (pubOnly(s) and officerSelf())) then return 1 end
    return o
end

local function refuse(key, r, why)
    badRev[key] = r
    stats.refused = stats.refused + 1
    debugOnce("refused", L["Ungültiges Abbild verworfen (%s)."]:format(whyText(why)))
end

local function done(key)
    lostAsked[key] = nil
end

local function combine(s, sp, so, from, sender)
    local ok, why = ns.SyncCheck(sp, so, s)
    if not ok then return refuse(sp.k, sp.r, why) end
    local o = newer(s, sp)
    if o > 0 then
        apply(s, sp, so, from)
    elseif o < 0 then
        notice(s, sp.k, sender)
    end
    done(sp.k)
end

-- A part of a state gathered by this new keeper: both parts of a responder, checked whole; the newest above the own state is
-- kept for the end of the gathering.
local function gatherPart(name, part, tbl)
    local t = takeover
    local low = name:lower()
    local c = t.cands[low] or {}
    t.cands[low] = c
    c[part] = tbl
    if not c.sp or not c.so or c.sp.r ~= c.so.r then return end
    t.cands[low] = nil
    local s = sessionFor(t.key)
    local ok, why = false, "kein Raid"   -- l10n-ok: reason code
    if s ~= nil then ok, why = ns.SyncCheck(c.sp, c.so, s) end
    if not ok then
        stats.refused = stats.refused + 1
        debugOnce("refused", L["Ungültiges Abbild verworfen (%s)."]:format(whyText(why)))
    else
        noteSeen(t.key, c.sp.e, c.sp.r, name)
        if order(c.sp.e, c.sp.r, termOf(s), gatherRev(s)) > 0 and (not t.best or order(c.sp.e, c.sp.r, t.best.sp.e, t.best.sp.r) > 0) then
            t.best = { sp = c.sp, so = c.so, from = name }
        end
    end
    gatherAnswered(name)
end

local function onSP(name, sender, sp)
    local key = sp.k
    local s = sessionFor(key)
    if not s then return end
    if takeover and takeover.key == key and role == "keeper" then return gatherPart(name, "sp", sp) end
    if not fromKeeper(name, key) then return end
    touchClaim(name)
    -- only a whole revision: a malformed one broke the next request() compare (l.r >= want)
    if whole(sp.r, MAX_REV) then lastSP[key] = { r = sp.r, at = now() } end
    local ok, why = ns.SyncCheck(sp, nil, s)
    if not ok then return refuse(key, sp.r, why) end
    noteSeen(key, sp.e, sp.r, name)
    local o = newer(s, sp)
    if o < 0 then notice(s, key, sender) end
    if o <= 0 then return done(key) end
    if officerSelf() then
        local p = pend[key]
        if p and p.so and p.so.r == sp.r and ns.SameName(p.from, name) then
            pend[key] = nil
            return combine(s, sp, p.so, name, sender)
        end
        local token = {}
        pend[key] = { sp = sp, from = name, token = token }
        C_Timer.After(SO_WAIT, function()
            local q = pend[key]
            if q and q.token == token and q.sp and not q.so and ready() and not (ns.CommIncoming and ns.CommIncoming(sender, "SO", key)) then
                ns.CommSend("RQ", { key, tostring(math.floor(num(type(s.sync) == "table" and s.sync.rev))), "O" }, "WHISPER", sender,
                    { key = "RQ:" .. key })
            end
        end)
    elseif ns.Get("sync.raiderAwards") ~= false then
        apply(s, sp, nil, name)
        done(key)
    end
end

local function onSO(name, sender, so, key)
    local s = sessionFor(key)
    if not s or type(so) ~= "table" then return end
    if takeover and takeover.key == key and role == "keeper" then return gatherPart(name, "so", so) end   -- l10n-ok: comm part name
    if not officerSelf() or not fromKeeper(name, key) then return end
    touchClaim(name)
    local p = pend[key]
    if p and p.sp and p.sp.r == so.r and ns.SameName(p.from, name) then
        pend[key] = nil
        return combine(s, p.sp, so, name, sender)
    end
    -- a late officer part of an older revision never pushes out a newer public part that waits for its own (its timer asks for
    -- that one; audit 2026-11-07)
    if p and p.sp and ns.SameName(p.from, name) and type(p.sp.r) == "number" and type(so.r) == "number" and p.sp.r > so.r then
        return
    end
    pend[key] = { so = so, from = name }
end

-- Messages
ns.CommOn("ST", function(sender, f)
    if not ready() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    local key, rev, hash, flags = f[1], tonumber(f[2]), f[3], f[4]
    local e = tonumber(f[5])
    if not whole(e, MAX_TERM) then e = 0 end
    ns.TrustWait(name, "officer", function(ok)
        if not ok or not ns.InMyGroup(name) or not ready() then return end
        local low = name:lower()
        if flags:find("K", 1, true) then
            claims[low] = { name = name, key = key, at = now() }
        else
            claims[low] = nil
        end
        noteSeen(key, e, rev, name)
        update()
        heardNewer(key, e, rev, name, true)
        local s, k = running()
        if not s or k ~= key or role ~= "follower" or not keeperName or not ns.SameName(keeperName, name) then return end
        compare(s, key, e, rev, hash, sender)
    end)
end)

ns.CommOn("NW", function(sender, f, chan)
    if not ready() or chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    local key, rev, e = f[1], tonumber(f[2]), tonumber(f[4])
    ns.TrustWait(name, "member", function(ok)
        if not ok or not ns.InMyGroup(name) or not ready() then return end
        local officer = ns.IsVerifiedOfficer(name) == true
        heardNewer(key, e, rev, name, officer)
        local s = sessionFor(key)
        if officer and takeover and takeover.key == key and s and whole(e, MAX_TERM) and whole(rev, MAX_REV)
            and order(e, rev, termOf(s), gatherRev(s)) <= 0 then
            gatherAnswered(name)
        end
    end)
end)

-- Every verified officer that says hello gets the officer part; a hello without "L" ends a claim; the keeper tells a new
-- raid member his state.
-- F-202: an officer without the raid module takes no officer part.
ns.CommOn("HI", function(sender, f, chan, raw)
    if not ns.CommAvailable() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if not ok then return end
        local noRaid = type(f[5]) == "string" and f[5]:match("^%l*$") and not f[5]:find("r", 1, true)
        if ns.IsVerifiedOfficer(name) == true and tostring(raw):sub(1, 1) == tostring(ns.SYNC_PROTO) and not noRaid then officers[name:lower()] = name end
        if not tostring(f[3]):find("L", 1, true) and claims[name:lower()] then
            claims[name:lower()] = nil
            update()
        end
        if role == "keeper" and ready() and ns.InMyGroup(name) then
            local s, key = running()
            if s and key == roleKey then sendST(s, key, true, sender) end
        end
    end)
end)

-- Whether one more whispered answer fits the window (ANSWERS_MAX per ANSWER_WINDOW s); counts it. (A do block: the main
-- chunk is at Lua's 200 locals.)
local rateOk
do
    local answers = {}
    function rateOk()
        local t, recent = now(), {}
        for _, at in ipairs(answers) do
            if t - at < ANSWER_WINDOW then recent[#recent + 1] = at end
        end
        answers = recent
        if #answers >= ANSWERS_MAX then return false end
        answers[#answers + 1] = t
        return true
    end
end

local function answer(name, sender, key, part)
    local s = sessionFor(key)
    if not s or type(s.sync) ~= "table" then return end
    local keeper = role == "keeper" and roleKey == key
    if not keeper then
        local k = elect(key)
        if not (k and ns.SameName(k, name)) then return end
    end
    local officer = ns.IsVerifiedOfficer(name) == true
    if officer then officers[name:lower()] = name end
    if not rateOk() then
        if keeper then schedule(s) end
        return
    end
    local sp, so = ns.SyncBuild(s)
    local low = name:lower()
    if part:find("P", 1, true) then
        ns.CommSendBlob("SP", key, sp, "WHISPER", sender, { key = "SPW:" .. key .. ":" .. low, ttl = DATA_TTL })
    end
    if part:find("O", 1, true) and officer then
        ns.CommSendBlob("SO", key, so, "WHISPER", sender, { key = "SO:" .. key .. ":" .. low, ttl = DATA_TTL })
    end
end

-- A new keeper gathers: an officer with a newer state than the asker's (term e, revision r) sends it whole by whisper; the
-- others stay quiet.
local function answerGather(name, sender, key, e, r)
    local s = sessionFor(key)
    if not s or not officerSelf() or ns.SameName(name, me()) or not whole(e, MAX_TERM) or not whole(r, MAX_REV) then return end
    officers[name:lower()] = name
    -- a state taken without the officer part is offered too when newer than asked: its public changes would else be lost; a new
    -- keeper that lacks only the officer part asks one revision lower (gatherRev), so the same revision held whole comes (review
    -- 2026-11-07)
    if not hasState(s) or order(termOf(s), revOf(s), e, r) <= 0 then
        local sync = type(s.sync) == "table" and s.sync or {}
        ns.CommSend("NW", { key, tostring(revOf(s)), isHash(sync.hash) and sync.hash or ZERO, tostring(termOf(s)) }, "WHISPER", sender,
            { key = "NWG:" .. key })
        return
    end
    if not rateOk() then return end
    local sp, so = ns.SyncBuild(s)
    local low = name:lower()
    ns.CommSendBlob("SP", key, sp, "WHISPER", sender, { key = "SPG:" .. key .. ":" .. low, ttl = DATA_TTL })
    ns.CommSendBlob("SO", key, so, "WHISPER", sender, { key = "SOG:" .. key .. ":" .. low, ttl = DATA_TTL })
end

ns.CommOn("RQ", function(sender, f)
    if not ready() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    local key, part = f[1], f[3]
    local gather = f[5] == "G"
    -- the public part also for raiders of the guild in the group; the officer part only for officers
    ns.TrustWait(name, part == "P" and "member" or "officer", function(ok)
        if not ok or not ns.InMyGroup(name) or not ready() then return end
        if gather then return answerGather(name, sender, key, tonumber(f[4]), tonumber(f[2])) end
        answer(name, sender, key, part)
    end)
end)

ns.CommOnBlob("SP", function(sender, tbl, chan, key)
    if not ready() then return end
    local name = ns.TrustName(sender)
    if not name or type(tbl) ~= "table" or tbl.k ~= key then return end
    ns.TrustWait(name, "officer", function(ok)
        if ok and ns.InMyGroup(name) and ready() then onSP(name, sender, tbl) end
    end)
end)

ns.CommOnBlob("SO", function(sender, tbl, chan, key)
    if not ready() or chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name or type(tbl) ~= "table" or tbl.k ~= key then return end
    ns.TrustWait(name, "officer", function(ok)
        if ok and ns.InMyGroup(name) and ready() then onSO(name, sender, tbl, key) end
    end)
end)

-- A wish: by whisper, from a guild member in the group (the keeper checks the rank and answers DENIED without it). Guests
-- outside the guild get no answer.
ns.CommOnBlob("OP", function(sender, tbl, chan, key)
    if not ready() or chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name or type(tbl) ~= "table" or tbl.k ~= key or not idOk(tbl.o) then return end
    ns.TrustWait(name, "member", function(ok)
        if ok and ns.InMyGroup(name) and ready() then onOP(name, sender, tbl, key) end
    end)
end)

ns.CommOn("OK", function(sender, f)
    if not ready() then return end
    local name = ns.TrustName(sender)
    local s = name and sessionFor(f[1])
    if not s then return end
    touchClaim(name)
    local p, i, list = findPending(s, f[2])
    if not p or not wishKeeper(p, name) then return end
    table.remove(list, i)
    ns.Fire("SYNC_STATE")
end)

ns.CommOn("NO", function(sender, f)
    if not ready() then return end
    local name = ns.TrustName(sender)
    local s = name and sessionFor(f[1])
    if not s then return end
    touchClaim(name)
    local p, i, list = findPending(s, f[2])
    if not p or not wishKeeper(p, name) then return end
    table.remove(list, i)
    local why = f[3]
    if why == "CONFLICT" or why == "GONE" then
        addConflict(s, p, name, why, tonumber(f[4]) or 0)
        s.sync.hash = nil
        request(f[1], officerSelf() and "PO" or "P", sender, nil)
    elseif why == "DENIED" then
        if not deniedSaid[f[1]] then
            deniedSaid[f[1]] = true
            ns.msg(L["%s nimmt deine Änderungen nicht an (kein Offiziersrang laut Gildenliste)."]:format(name))
        end
    else
        debugOnce("no:" .. why, L["Änderung abgelehnt (%s)."]:format(why))
    end
    ns.Fire("DATA_CHANGED")
    ns.Fire("SYNC_STATE")
end)

ns.Listen("COMM_BLOB_LOST", function(sender, art, key)
    if (art ~= "SP" and art ~= "SO") or not ready() then return end
    local name = ns.TrustName(sender)
    local s, k = running()
    if not name or not s or k ~= key or role ~= "follower" or not keeperName or not ns.SameName(keeperName, name) then return end
    local rev = num(type(s.sync) == "table" and s.sync.rev)
    if lostAsked[key] == rev then return end
    lostAsked[key] = rev
    request(key, officerSelf() and "PO" or "P", sender, nil)
end)

local function tick()
    if ns.CommHeld() then
        for _, c in pairs(claims) do c.at = now() end
    end
    update()
    local s, key = running()
    if claiming and s and key == claimKey and (not lastST or now() - lastST >= ST_EVERY) then sendST(s, key, true) end
    regather()
    flush()
end

ns.Listen("RECORDING", function(s, old)
    if s then
        if not ticker then ticker = C_Timer.NewTicker(TICK_EVERY, ns.Perf.Wrap("Ticker Sync", tick)) end
        claiming, claimKey = false, nil
        update()
        return
    end
    local key = old and ns.RaidKey(old)
    if key and role == "keeper" and roleKey == key and type(old.sync) == "table" and lastSent[key] ~= old.sync.rev then
        sendToken, sendFirst = nil, nil
        broadcast(old)
    end
    update()
    if ticker then ticker:Cancel(); ticker = nil end
end)

for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PARTY_LOOT_METHOD_CHANGED", "PARTY_LEADER_CHANGED" }) do
    ns.OnEvent(event, function() C_Timer.After(0.5, update) end)
end

ns.Listen("SETTING", function(path)
    if type(path) == "string" and (path:find("^sync%.") or path:find("^need%.") or path == "loot.lead" or path == "ui.view") then update() end
    -- back in the officer view with a state taken without the officer part: asked for at once (the keeper repeats its state only
    -- every 4 minutes)
    if path == "ui.view" and role == "follower" and keeperName and officerSelf() then
        local s, key = running()
        if s and key == roleKey and pubOnly(s) then request(key, "PO", keeperName, nil) end
    end
end)

-- State for the pages and the command
-- Verified officers of the group with Amisia (without this client).
local function officerCount()
    local n = 0
    for _, name in pairs(officers) do
        if not ns.SameName(name, me()) and ns.InMyGroup(name) then n = n + 1 end
    end
    return n
end

local function ago(t)
    local d = math.max(0, time() - num(t))
    if d < 60 then return ("%d s"):format(d) end
    if d < 3600 then return ("%d min"):format(math.floor(d / 60)) end
    return ("%d h"):format(math.floor(d / 3600))
end

local function plural(n, one, many) return ("%d %s"):format(n, n == 1 and one or many) end

function ns.SyncStatus(s)
    local cur = running()
    s = s or cur
    local tip = {}
    if not ns.CommAvailable() or ns.Get("sync.enabled") == false then
        tip[1] = ns.CommAvailable() and L["Der Abgleich ist in den Einstellungen ausgeschaltet."] or L["Addon-Nachrichten sind nicht verfügbar."]
        return L["Sync: aus"], "grey", tip
    end
    if not ns.CommPacking() then
        tip[1] = L["Dem Client fehlen die Pack-Funktionen; der Raid-Abgleich ist aus. Versionsprüfung geht weiter."]
        return L["Sync: dieser Client kann nicht packen"], "grey", tip
    end
    if not s or s ~= cur then
        tip[1] = L["Abgeglichen wird nur der laufende Raid."]
        return L["Sync: älterer Raid, Änderungen bleiben lokal"], "grey", tip
    end
    local sync = type(s.sync) == "table" and s.sync or {}
    local n, stuck = ns.SyncPendingCount(s)
    local keeper = ns.SyncKeeperName()
    tip[#tip + 1] = L["Hüter: %s"]:format(keeper or L["keiner##Hüter"])
    tip[#tip + 1] = L["Stand %d · Prüfsumme %s"]:format(num(sync.rev), isHash(sync.hash) and sync.hash or "-")
    tip[#tip + 1] = L["Wartende Änderungen: %d"]:format(n)
    tip[#tip + 1] = L["Konflikte: %d"]:format(#ns.SyncConflicts(s))
    tip[#tip + 1] = L["Schlange: %s%s"]:format(plural(ns.CommQueueSize(), L["Nachricht"], L["Nachrichten"]), ns.CommHeld() and L[" (Kampfsperre)"] or "")
    if ns.CommHeld() and ns.CommQueueSize() > 0 then
        return L["Sync: wartet auf Kampfende (%s)"]:format(plural(ns.CommQueueSize(), L["Nachricht"], L["Nachrichten"])), "gold", tip
    end
    if stuck > 0 then
        return L["Sync: %s nicht abgeglichen"]:format(plural(stuck, L["Änderung"], L["Änderungen"])), "gold", tip
    end
    if not keeper then
        table.insert(tip, 1, L["Die Lootleitung hat kein Amisia 2.1 oder keinen Offiziersrang. Jeder Offizier arbeitet für sich."])
        return L["Sync: kein Hüter im Raid"], "grey", tip
    end
    if ns.SyncIsKeeper() then
        return L["Sync: du bist Hüter · %s"]:format(plural(officerCount(), L["Offizier"], L["Offiziere"])), "green", tip
    end
    if n > 0 then
        return L["Sync: %s auf %s"]:format(n == 1 and L["1 Änderung wartet"] or L["%d Änderungen warten"]:format(n), keeper), "gold", tip
    end
    return L["Sync: Hüter %s · Stand %d · vor %s"]:format(keeper, num(sync.rev), ago(sync.at)), "grey", tip
end

-- "/amisia sync jetzt": the keeper sends the snapshot at once; a follower sends his waiting wishes again and asks the keeper.
-- Returns "keeper" | "follower", or nil and the reason.
function ns.SyncNow()
    if not ready() then return nil, L["Der Raid-Abgleich ist aus."] end
    local s, key = running()
    if not s then return nil, L["Keine laufende Aufnahme."] end
    update()
    if role == "keeper" and roleKey == key and not takeover then
        sendToken, sendFirst = nil, nil
        broadcast(s)
        return "keeper"
    end
    if role == "follower" and keeperName then
        flush(true)
        local sync = type(s.sync) == "table" and s.sync or {}
        ns.CommSend("RQ", { key, tostring(math.floor(num(sync.rev))), officerSelf() and "PO" or "P" }, "WHISPER", keeperName,
            { key = "RQ:" .. key })
        return "follower"
    end
    return nil, L["Kein Hüter im Raid."]
end

-- Whether "Jetzt abgleichen" can do something for raid s (page Vergaben's sync line): officer view, raid sync on, s the
-- running recording.
function ns.SyncNowPossible(s)
    local cur = running()
    return ns.IsOfficerView() and ready() and cur ~= nil and cur == s or false
end

-- "/amisia sync jetzt" and the page Vergaben link "Jetzt abgleichen" (D-167): ns.SyncNow and what it did, in the chat.
function ns.SyncNowSay()
    if not ns.IsOfficerView() then
        ns.msg(L["Nur in der Offiziersansicht."])
        return
    end
    local result, why = ns.SyncNow()
    if result == "keeper" then
        ns.msg(L["Raid-Stand gesendet."])
    elseif result == "follower" then
        local n = ns.SyncPendingCount()
        ns.msg(L["Beim Hüter nachgefragt%s."]:format(n > 0 and L[", %s erneut gesendet"]:format(plural(n, L["Änderung"], L["Änderungen"])) or ""))
    else
        ns.msg(why)
    end
end
ns.RegisterSyncCommand("jetzt", function() ns.SyncNowSay() end)   -- l10n-ok: sub-word, English "now" in Comm.lua

do
    local items = ns.SYNC_SETTINGS.items
    local at = 2
    for i, it in ipairs(items) do
        if it.key == "sync.enabled" then at = i + 1 end
    end
    table.insert(items, at, { key = "sync.raiderAwards", type = "toggle", label = L["Vergaben des Raids von der Lootleitung empfangen"], default = true, tip = L["Übernimmt die Vergaben, die die Lootleitung im Raid einträgt, in deine eigene Aufnahme."] })
    local before = #items + 1
    for i, it in ipairs(items) do
        if it.key == "sync.officerRanks" then before = i end
    end
    table.insert(items, before, { key = "sync.notify", type = "toggle", label = L["Hüterwechsel und Konflikte im Chat melden"], default = true,
        officer = true, tip = L["Sagt dir im Chat, wenn ein anderer Client die Aufnahme des Raids führt (Hüter) oder zwei Stände sich widersprechen."] })
    local ORDER = { "sync.enabled", "sync.raiderAwards", "sync.versionCheck", "sync.outdatedWarn", "sync.notify",
                    "sync.officerRanks", "sync.debug" }
    local rank = {}
    for i, key in ipairs(ORDER) do rank[key] = i end
    for i, it in ipairs(items) do it.at = i end
    table.sort(items, function(x, y)
        local a, b = rank[x.key] or (100 + x.at), rank[y.key] or (100 + y.at)
        return a < b
    end)
    for _, it in ipairs(items) do it.at = nil end
    ns.RegisterSettings(ns.SYNC_SETTINGS)
end

ns.RegisterSyncCommand("", function()
    local status, _, tip = ns.SyncStatus()
    ns.msg(status)
    for _, l in ipairs(tip or {}) do DEFAULT_CHAT_FRAME:AddMessage("  " .. l) end
end)

ns.RegisterSyncCommand("an", function()
    ns.Set("sync.enabled", true)
    ns.msg(L["Raid-Abgleich an."])
end)

ns.RegisterSyncCommand("aus", function()   -- l10n-ok: sub-word, English "off" in Comm.lua
    ns.Set("sync.enabled", false)
    ns.msg(L["Raid-Abgleich aus."])
end)

-- "/amisia sync selbsttest": packs the running or newest raid's snapshot, unpacks and compares; says size and parts (checks
-- the client's pack functions in game).
ns.RegisterSyncCommand("selbsttest", function()
    if not ns.Get("ui.expert") then
        ns.msg(L["Nur im Expertenmodus."])
        return
    end
    if not ns.CommPacking() then
        ns.msg(L["Selbsttest: dieser Client kann nicht packen (C_EncodingUtil fehlt). Der Raid-Abgleich ist aus."])
        return
    end
    local s = ns.Active()
    if not s then
        local list = ns.Sessions()
        s = list[#list]
    end
    if not s then
        ns.msg(L["Selbsttest: noch kein Raid aufgezeichnet."])
        return
    end
    local sp, so = ns.SyncBuild(s)
    local pp, err = ns.CommPack(sp)
    local po = pp and ns.CommPack(so)
    if not pp or not po then
        ns.msg(L["Selbsttest: Packen fehlgeschlagen%s."]:format(err and (" (" .. tostring(err) .. ")") or ""))
        return
    end
    local bp, bo = ns.CommUnpack(pp), ns.CommUnpack(po)
    local same = type(bp) == "table" and type(bo) == "table" and ns.SyncHashOf(bp, bo) == sp.h
    local valid, why = false, nil
    if same then valid, why = ns.SyncCheck(bp, bo, s) end
    local np, no = #ns.CommChunks(pp), #ns.CommChunks(po)
    ns.msg(L["Selbsttest: Abbild gepackt und entpackt, %s. Öffentlicher Teil %d Zeichen in %d Teilen, Offiziersteil %d Zeichen in %d Teilen%s."]:format(
        same and L["gleich"] or L["NICHT gleich"], #pp, np, #po, no,
        same and not valid and L[", aber ungültig (%s)"]:format(whyText(why)) or ""))
end)
end)
