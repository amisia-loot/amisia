-- Source exchange: guild members share the collector's records (Collector.lua) quietly, pulling only what they miss, like DropSync.lua. Kinds
-- q/s/w fall into 64 buckets (id % 64). CV announces (checksum and count per kind); a different checksum asks that sender for its buckets
-- (CQ, answered by CI), then the differing buckets (CR, up to 12 of one kind, per bucket the own records as 4 hex, or "*"); the answer is a CK
-- blob with only what the asker lacks. Checksums leave out day and own mask. Both sides pull, neither pushes: an unasked blob is dropped. Every
-- heard record is checked like a saved one (canonical form, asked bucket, no own mask, no day after tomorrow); one bad record drops the blob;
-- heard stays heard. Guild only, lowest queue priority, never in an instance, battleground, combat, lockdown or while a raid syncs, fixed byte caps.
-- Collect protocol 2 (1 had no own mask): pulls only from the own protocol. Since collector version 3 (F-135) quests go out in the version 2 layout
-- (ns.CollectWire, checksums ns.CollectWireBody), so older clients read them and the turn-in NPC name and objective never leave; version 3 blobs are read, those texts left out.
local ADDON, ns = ...
ns.Load(function()

ns.COLLECT_PROTO = 2
ns.COLLECT_BLOB_V = 2

local L = {
    firstMin = 90, firstSpread = 120,   -- the first announcement 90 to 210 s after the login
    every = 1800,                       -- later ones at most every 30 minutes, after new records
    tick = 5,
    ciWait = 60, crWait = 180,          -- seconds the bucket list and a blob may take (a sender answers
    retries = 2,                        -- a pull that missed answers is tried again this often
    missMax = 2, missWait = 600,        -- after this many missed blobs a pull stops and waits
    askKeep = 600,
    -- Throughput (2026-10-07, test_collect_flow.lua): a sender sends at most 120 parts in 10 minutes (about 29 KB, a
    -- tenth of Comm's own rate) and one blob per 30 s (two blobs, about 9 KB a minute to one asker: under half of Comm's
    -- 20 KB a minute per sender at the receiver). 192 KB per session, half per asker. A blob stays at 20 parts and 60
    -- records: clients of 2.9 drop bigger ones (Comm's CK part cap, checkBlob).
    crPerHour = 90,
    serveGap = 30, partsWindow = 600, partsMax = 120,
    blobParts = 20, blobRecords = 60,
    sessionBytes = 196608, askerShare = 2,
    peerKeep = 3600, peersMax = 10, pullJitter = 30,
    serveMax = 12, serveKeep = 1200, servePeers = 2, activeKeep = 120,
    busyWait = 120,
    doneWait = 3600,                    -- CW once the asker's share (or the session's bytes) is spent
    cwReserve = 1024,                   -- bytes a CW may go beyond the session's cap
    minParts = 5,                       -- a blob waits for at least this much room in the parts window
    answerMargin = 15,                  -- a blob must leave this long before the asker's wait ends
    senderMax = 1500,                   -- records taken from one sender in a session (new or merged)
    knownMax = 45, ciEntries = 20,
    crBuckets = 12, crChars = 220,      -- buckets and characters of one request
    buckets = 64,
}
ns.COLLECTSYNC_LIMITS = L

local KINDS = { "q", "s", "w" }
local KIND_INDEX = { q = 1, s = 2, w = 3 }
local PART_OVERHEAD = 45

local stats = { bytes = 0, cv = 0, cq = 0, ci = 0, cr = 0, cw = 0, served = 0, blobs = 0, records = 0, new = 0, merged = 0,
                missed = 0, bad = 0, unasked = 0, refused = 0, pulls = 0, capped = 0, busy = 0, other = 0 }
local crTimes = {}
local crFirst = {}        -- "<kind><bb>" of a request's first bucket -> when it was sent (Comm takes one per
local KEY_GAP = 61
-- lower name -> when the last CQ went to that sender: Comm takes one CQ per kind in 60 s per asker and drops the rest
-- silently, so a cut-off pull restarted within a minute would ask unheard. A sender is asked again only after the gap.
local cqAt = {}
local asked = {}          -- "<kind><first bb>|lower name" -> { at, kind, b (first bucket), bs = { [bucket] = true } }
local peers = {}          -- { name, low, kinds, at, nb, retry }
local pull                -- { name, low, kinds, at, retry, missed, wants, wi, kind, stage, parts, n, got, crs, akey, deadline }
local serve = {}          -- { name, low, kind, b (first bucket), ids, at }
local askers = {}         -- lower name -> { bytes, at, served }
local lastBlob
local partsLog = {}
local senderNew = {}
local firstAt, announced, lastCV, ownAtCV, learnedAtCV, reannounced, emptyAtFirst
local learned = 0
-- Checksum pairs (sender's, own) of a bucket or kind that were pulled once and gave nothing: two clients with the
-- same record in different values never meet in checksums; this stops repeated pulls. Session only, no names.
local settled, nSettled = {}, 0

local function now() return GetTime() end
local report = ns.ReportError
local function hex4(s) return ns.Checksum(s):sub(13, 16) end
local function debugLine(text)
    if ns.Get("sync.debug") then DEFAULT_CHAT_FRAME:AddMessage("|cff999999" .. ns.L["Amisia Quellen: %s"]:format(text) .. "|r") end
end

-- When the exchange may talk
local battlefield = ns.InBattlefield

function ns.CollectSyncCanTalk()
    if not AmisiaDB or not ns.Get("collect.share") then return false end
    if not ns.CommAvailable() or not ns.CommPacking() then return false end
    if type(IsInGuild) ~= "function" or ns.Plain(IsInGuild()) ~= true then return false end
    if type(IsInInstance) == "function" and ns.Plain((IsInInstance())) == true then return false end
    local _, kind = GetInstanceInfo()
    kind = ns.Plain(kind)
    if kind ~= nil and kind ~= "none" then return false end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then return false end
    if ns.CommHeld() then return false end
    if (ns.Active and ns.Active() ~= nil and ns.RaidSyncReady()) or battlefield() then return false end
    return true
end
local canTalk = function() return ns.CollectSyncCanTalk() end

-- Sending within the session's bytes and each asker's share
local function askerOf(low)
    local a = askers[low]
    if not a then
        a = { bytes = 0 }
        askers[low] = a
    end
    return a
end
local function afford(n, low)
    if stats.bytes + n > L.sessionBytes then return false end
    if low and askerOf(low).bytes + n > L.sessionBytes / L.askerShare then return false end
    return true
end
local function charge(n, low)
    stats.bytes = stats.bytes + n
    if low then askerOf(low).bytes = askerOf(low).bytes + n end
end

local function send(kind, fields, chan, target, key, low, reserve)
    local n = #"Amisia" + #tostring(ns.SYNC_PROTO) + #kind + 1 + #table.concat(fields, "\t")
    if reserve then
        if stats.bytes + n > L.sessionBytes + L.cwReserve then return false end
    elseif not afford(n, low) then
        debugLine(ns.L["Sendegrenze erreicht."])
        return false
    end
    local ok = ns.CommSend(kind, fields, chan, target, { low = true, when = canTalk, key = key })
    if not ok then return false end
    charge(n, low)
    stats[kind:lower()] = stats[kind:lower()] + 1
    return true
end

-- The index: per kind 64 buckets with their checksums
-- record string -> 4 hex of the record without its day and own mask, in the exchange's layout
local digests, nDigests = { q = {}, s = {}, w = {} }, 0
local function digest(kind, s)
    local d = digests[kind][s]
    if d then return d end
    if nDigests > 20000 then digests, nDigests = { q = {}, s = {}, w = {} }, 0 end
    d = hex4(ns.CollectWireBody(kind, s))
    digests[kind][s] = d
    nDigests = nDigests + 1
    return d
end
local function known4(id, dig) return hex4(id .. "=" .. dig) end

local index
local function indexNow()
    local gen = ns.CollectGen()
    if index and index.gen == gen then return index end
    local c = ns.CollectDB()
    local kinds, total = {}, 0
    for _, kind in ipairs(KINDS) do
        local buckets = {}
        local n = 0
        for id, s in pairs(c and c[kind] or {}) do
            local b = id % L.buckets
            local bk = buckets[b]
            if not bk then
                bk = { ids = {}, dig = {} }
                buckets[b] = bk
            end
            bk.ids[#bk.ids + 1] = id
            bk.dig[id] = digest(kind, s)
            n = n + 1
        end
        local parts = {}
        for b = 0, L.buckets - 1 do
            local bk = buckets[b]
            if bk then
                table.sort(bk.ids)
                local list = {}
                for i, id in ipairs(bk.ids) do list[i] = id .. "=" .. bk.dig[id] end
                bk.hash = hex4(table.concat(list, ","))
                parts[#parts + 1] = ("%02x=%s"):format(b, bk.hash)
            end
        end
        kinds[kind] = { buckets = buckets, n = n, hash = n == 0 and "0000" or hex4(table.concat(parts, ",")) }
        total = total + n
    end
    index = { gen = gen, kinds = kinds, total = total }
    return index
end

local function settle(key)
    if settled[key] then return end
    if nSettled >= 4096 then settled, nSettled = {}, 0 end
    settled[key] = true
    nSettled = nSettled + 1
end
local function bucketKey(kind, b, theirs)
    local bk = indexNow().kinds[kind].buckets[b]
    return ("%s%02x:%s:%s"):format(kind, b, theirs, bk and bk.hash or "-")
end
local function kindKey(kind, theirs) return ("%s:%s:%s"):format(kind, theirs, indexNow().kinds[kind].hash) end

local function blobKey(kind, b) return ("0000-00-00:%d"):format(KIND_INDEX[kind] * 100 + b + 1) end

-- Announcing (CV)
local function sendCV()
    local ix = indexNow()
    if ix.total == 0 then return false end
    local list = {}
    for _, kind in ipairs(KINDS) do list[#list + 1] = ("%s:%s:%d"):format(kind, ix.kinds[kind].hash, ix.kinds[kind].n) end
    return send("CV", { tostring(ns.COLLECT_PROTO), tostring(ix.total), table.concat(list, ",") }, "GUILD", nil, "CV")
end

-- Checksums are worked out a few per frame well before the first announcement (all at once was a 40 ms hitch); indexNow adds what is missing.
local WARM_AFTER, WARM_PER_FRAME = 10, 25
local function warmDigests()
    local c = ns.CollectDB()
    local list = {}
    for _, kind in ipairs(KINDS) do
        for _, s in pairs(c and c[kind] or {}) do list[#list + 1] = { kind, s } end
    end
    local at = 0
    local step
    step = function()
        for _ = 1, WARM_PER_FRAME do
            at = at + 1
            local e = list[at]
            if not e then return end
            digest(e[1], e[2])
        end
        C_Timer.After(0, step)
    end
    step = ns.Perf.Wrap("Timer CollectSync checksums", step)   -- /amisia leistung (F-184)
    step()
end

local function setFirst()
    if firstAt then return end
    C_Timer.After(WARM_AFTER, warmDigests)
    local d = ns.DropsDB and ns.DropsDB()
    local spread = d and type(d.me) == "string" and tonumber(d.me:sub(5, 8), 16) or 0
    firstAt = now() + L.firstMin + spread % (L.firstSpread + 1)
end
ns.OnEvent("PLAYER_LOGIN", setFirst)

local function announce()
    if not firstAt and learned > 0 then setFirst() end
    if not firstAt or now() < firstAt or not canTalk() then return end
    local c = ns.CollectCounts()
    local total = c.q + c.s + c.w
    if not announced then
        if total == 0 then
            emptyAtFirst = true
        elseif not (emptyAtFirst and pull) and sendCV() then
            announced, lastCV, ownAtCV, learnedAtCV = true, now(), ns.CollectOwnChanges(), learned
        end
        return
    end
    if now() - lastCV < L.every then return end
    local own = ns.CollectOwnChanges() > ownAtCV
    local heard = not reannounced and learned > learnedAtCV
    if (own or heard) and sendCV() then
        if heard then reannounced = true end
        lastCV, ownAtCV, learnedAtCV = now(), ns.CollectOwnChanges(), learned
    end
end

-- Pulling: CQ, CI, CR and the CK blob
local nextKind, nextCR, startNext

local function wantsOf(kinds)
    local ix, out = indexNow(), {}
    for _, kind in ipairs(KINDS) do
        local t, m = kinds[kind], ix.kinds[kind]
        if t and t.n > 0 and (t.h ~= m.hash or t.n ~= m.n) and not settled[kindKey(kind, t.h)] then out[#out + 1] = kind end
    end
    return out
end

local function heldBy(kinds)
    local n = 0
    for _, kind in ipairs(KINDS) do n = n + (kinds[kind] and kinds[kind].n or 0) end
    return n
end

local function evictPeer()
    local worst, worstUseless, worstN
    for i, p in ipairs(peers) do
        local useless, n = #wantsOf(p.kinds) == 0, heldBy(p.kinds)
        if not worst or (useless and not worstUseless) or (useless == worstUseless and n < worstN) then
            worst, worstUseless, worstN = i, useless, n
        end
    end
    table.remove(peers, worst)
end

local function queuePeer(name, kinds, at, nb, retry)
    local low = name:lower()
    for i, p in ipairs(peers) do
        if p.low == low then table.remove(peers, i) break end
    end
    peers[#peers + 1] = { name = name, low = low, kinds = kinds, at = at or now(), nb = nb or now(), retry = retry }
    while #peers > L.peersMax do evictPeer() end
end

-- nb: when the peer may be asked again (now when not given)
local function stopPull(again, nb)
    if pull and again then queuePeer(pull.name, pull.kinds, pull.at, nb or now(), pull.retry) end
    pull = nil
end

startNext = function()
    if pull or not canTalk() then return end
    local t, ready = now(), {}
    -- the stale ones go first: removing one while collecting would shift the indices kept already
    for i = #peers, 1, -1 do
        if t - peers[i].at > L.peerKeep then table.remove(peers, i) end
    end
    for i, p in ipairs(peers) do
        if p.nb <= t and not (cqAt[p.low] and t - cqAt[p.low] < KEY_GAP) then ready[#ready + 1] = i end
    end
    while #ready > 0 do
        local pick = math.random(#ready)
        local i = ready[pick]
        local p = table.remove(peers, i)
        table.remove(ready, pick)
        for j, x in ipairs(ready) do if x > i then ready[j] = x - 1 end end
        local wants = wantsOf(p.kinds)
        if #wants > 0 then
            pull = { name = p.name, low = p.low, kinds = p.kinds, at = p.at, retry = p.retry or 0, missed = 0, wants = wants, wi = 0 }
            stats.pulls = stats.pulls + 1
            return nextKind()
        end
    end
end

nextKind = function()
    if pull.kind and pull.diff then
        local all = true
        for _, b in ipairs(pull.diff) do
            if not settled[bucketKey(pull.kind, b, pull.hs[b])] then all = false break end
        end
        if all then settle(kindKey(pull.kind, pull.kinds[pull.kind].h)) end
    end
    pull.wi = pull.wi + 1
    local kind = pull.wants[pull.wi]
    if not kind then
        if pull.missed > 0 and pull.retry < L.retries then
            queuePeer(pull.name, pull.kinds, now(), now() + 60 + math.random() * L.pullJitter, pull.retry + 1)
        end
        pull = nil
        return startNext()
    end
    pull.kind, pull.stage, pull.parts, pull.n, pull.got, pull.deadline = kind, "CI", {}, nil, 0, now() + L.ciWait
    pull.diff, pull.hs = nil, nil
    if not send("CQ", { kind }, "WHISPER", pull.name) then
        pull = nil
        return
    end
    cqAt[pull.low] = now()
end

-- An answer that did not come (timeout, bad blob): the next request, or after missMax misses the pull stops and the sender is asked again after missWait.
local function missed()
    pull.missed = pull.missed + 1
    stats.missed = stats.missed + 1
    if pull.missed >= L.missMax then
        if pull.retry < L.retries then
            queuePeer(pull.name, pull.kinds, now(), now() + L.missWait + math.random() * L.pullJitter, pull.retry + 1)
        end
        pull = nil
        return startNext()
    end
    return nextCR()
end

local function hourCount()
    local t, keep = now(), {}
    for _, at in ipairs(crTimes) do
        if t - at < 3600 then keep[#keep + 1] = at end
    end
    crTimes = keep
    return #keep
end

nextCR = function()
    if #pull.crs == 0 then return nextKind() end
    if hourCount() >= L.crPerHour then
        debugLine(ns.L["Anfragen der Stunde erreicht."])
        return stopPull(true, crTimes[1] + 3600)
    end
    -- the first bucket must not have led a request in the last minute (the sender's Comm would drop it): another goes first, or it waits
    local t, soonest = now(), math.huge
    for k, at in pairs(crFirst) do
        if t - at >= KEY_GAP then crFirst[k] = nil end
    end
    local pick
    for i, b in ipairs(pull.crs) do
        local at = crFirst[("%s%02x"):format(pull.kind, b)]
        if not at then
            pick = i
            break
        end
        soonest = math.min(soonest, at + KEY_GAP)
    end
    if not pick then
        pull.stage, pull.akey, pull.deadline = "gap", nil, soonest
        return
    end
    if pick > 1 then table.insert(pull.crs, 1, table.remove(pull.crs, pick)) end
    local buckets = indexNow().kinds[pull.kind].buckets
    local fields, bs, len = {}, {}, 0
    while #pull.crs > 0 and #fields < 2 * L.crBuckets do
        local b = pull.crs[1]
        local bk = buckets[b]
        local field = "*"
        if bk and #bk.ids > 0 and #bk.ids <= L.knownMax then
            local list = {}
            for i, id in ipairs(bk.ids) do list[i] = known4(id, bk.dig[id]) end
            field = table.concat(list, ",")
        end
        local add = 3 + #field + 2
        if #fields > 0 and len + add > L.crChars then break end
        table.remove(pull.crs, 1)
        fields[#fields + 1], fields[#fields + 2] = ("%s%02x"):format(pull.kind, b), field
        bs[b] = true
        len = len + add
    end
    local first = tonumber(fields[1]:sub(2), 16)
    if not send("CR", fields, "WHISPER", pull.name) then return stopPull(false) end
    crTimes[#crTimes + 1] = now()
    crFirst[fields[1]] = now()
    local akey = fields[1] .. "|" .. pull.low
    asked[akey] = { at = now(), kind = pull.kind, b = first, bs = bs, hs = pull.hs }
    pull.stage, pull.akey, pull.deadline = "CK", akey, now() + L.crWait
end

local function parseKinds(text)
    local kinds = {}
    for e in (text .. ","):gmatch("([^,]*),") do
        local k, h, n = e:match("^([qsw]):(%x+):(%d+)$")
        if k then kinds[k] = { h = h:lower(), n = tonumber(n) } end
    end
    return kinds
end

ns.CommOn("CV", function(sender, f, chan)
    if chan ~= "GUILD" then return end
    if tonumber(f[1]) ~= ns.COLLECT_PROTO then
        stats.other = stats.other + 1
        return
    end
    if not AmisiaDB or not ns.Get("collect.share") then return end
    local kinds = parseKinds(f[3])
    local name = ns.TrustName(sender)
    if not name then
        stats.refused = stats.refused + 1
        return
    end
    ns.TrustWait(name, "member", function(ok)
        if not ok then
            stats.refused = stats.refused + 1
            return
        end
        if pull and pull.low == name:lower() then return end
        queuePeer(name, kinds, now(), now() + math.random() * L.pullJitter)
    end)
end)

ns.CommOn("CI", function(sender, f, chan)
    if chan ~= "WHISPER" or not pull or pull.stage ~= "CI" then return end
    local name = ns.TrustName(sender)
    if not name or name:lower() ~= pull.low or f[1] ~= pull.kind then return end
    local i, n = tonumber(f[2]), tonumber(f[3])
    if pull.n and pull.n ~= n then
        stats.bad = stats.bad + 1
        pull = nil
        return startNext()
    end
    pull.n = n
    if not pull.parts[i] then
        pull.parts[i] = f[4]
        pull.got = pull.got + 1
    end
    if pull.got < n then return end
    local mine, crs, diff, hs = indexNow().kinds[pull.kind].buckets, {}, {}, {}
    for p = 1, n do
        if pull.parts[p] ~= "-" then
            for e in (pull.parts[p] .. ","):gmatch("([^,]*),") do
                local b, h = e:match("^(%x%x):(%x+):%d+$")
                b, h = tonumber(b, 16), h and h:lower()
                local m = b and mine[b]
                if b and (not m or m.hash ~= h) then
                    diff[#diff + 1], hs[b] = b, h
                    if not settled[bucketKey(pull.kind, b, h)] then crs[#crs + 1] = b end
                end
            end
        end
    end
    pull.diff, pull.hs = diff, hs
    for j = #crs, 2, -1 do
        local k = math.random(j)
        crs[j], crs[k] = crs[k], crs[j]
    end
    pull.crs, pull.stage = crs, "CR"
    nextCR()
end)

ns.CommOn("CW", function(sender, f, chan)
    if chan ~= "WHISPER" or not pull then return end
    local name = ns.TrustName(sender)
    if not name or name:lower() ~= pull.low then return end
    stats.busy = stats.busy + 1
    if pull.akey then asked[pull.akey] = nil end
    local wait = math.max(KEY_GAP, math.min(tonumber(f[1]) or L.busyWait, 3600))
    queuePeer(pull.name, pull.kinds, now(), now() + wait + math.random() * L.pullJitter)
    pull = nil
    startNext()
end)

-- A blob checked whole: { v = 2, k = kind, r = { id, record, ... } }, every record valid and canonical (quest in the
-- version 2 layout; a v = 3 blob in version 3), heard (own mask 0), no day after tomorrow, of an asked bucket, 60 at most.
-- Returns { { kind, id, record } } (turn-in NPC name and objective empty) or nil.
local BLOB_KEYS = { v = true, k = true, r = true, m = true }
local function checkBlob(tbl, ask)
    if type(tbl) ~= "table" or (tbl.v ~= ns.COLLECT_BLOB_V and tbl.v ~= 3) or tbl.k ~= ask.kind then return nil end
    if tbl.m ~= nil and tbl.m ~= true then return nil end
    for key in pairs(tbl) do
        if not BLOB_KEYS[key] then return nil end
    end
    local r = tbl.r
    if r == nil then return {} end
    if type(r) ~= "table" then return nil end
    local n = #r
    if n % 2 ~= 0 or n > 2 * L.blobRecords then return nil end
    local size = 0
    for _ in pairs(r) do size = size + 1 end
    if size ~= n then return nil end
    local out, seen = {}, {}
    local latest = (ns.DropsToday and ns.DropsToday() or 0) + 1
    for i = 1, n, 2 do
        local id, s = r[i], r[i + 1]
        if type(id) ~= "number" or id ~= math.floor(id) or id < 1 or id > 9999999 or not ask.bs[id % L.buckets] or seen[id] then return nil end
        local saved, rec = ns.CollectFromWire(ask.kind, s, tbl.v)
        if not saved or rec.own ~= 0 or rec.day > latest then return nil end
        seen[id] = true
        out[#out + 1] = { ask.kind, id, saved }
    end
    return out
end

ns.CommOnBlob("CK", function(sender, tbl, chan, key)
    if chan ~= "WHISPER" then
        stats.bad = stats.bad + 1
        return
    end
    local name = ns.TrustName(sender)
    local low = name and name:lower()
    local ask
    for akey, a in pairs(asked) do
        if low and akey:sub(-#low - 1) == "|" .. low and blobKey(a.kind, a.b) == key then
            ask = a
            ask.akey = akey
            break
        end
    end
    if not ask or now() - ask.at > L.askKeep then
        stats.unasked = stats.unasked + 1
        debugLine(ns.L["Quellen-Daten ohne Anfrage verworfen."])
        return
    end
    local list = checkBlob(tbl, ask)
    if not list then
        stats.bad = stats.bad + 1
        debugLine(ns.L["Ungültige Quellen-Daten verworfen."])
        asked[ask.akey] = nil
        if pull and pull.akey == ask.akey then missed() end
        return
    end
    stats.blobs = stats.blobs + 1
    local take, capped = {}, false
    for _, e in ipairs(list) do
        if (senderNew[low] or 0) >= L.senderMax then
            stats.capped = stats.capped + 1
            capped = true
        else
            senderNew[low] = (senderNew[low] or 0) + 1
            take[#take + 1] = e
        end
    end
    stats.records = stats.records + #take
    local n = ns.CollectPutAll(take)
    stats.new, stats.merged = stats.new + n.new, stats.merged + n.merged
    learned = learned + n.new + n.merged
    asked[ask.akey] = nil
    local changed = {}
    for id in pairs(n.changed) do changed[id % L.buckets] = true end
    if not tbl.m and not capped and ask.hs then
        for b in pairs(ask.bs) do
            if not changed[b] and ask.hs[b] then settle(bucketKey(ask.kind, b, ask.hs[b])) end
        end
    end
    if pull and pull.stage == "CK" and pull.akey == ask.akey then
        if tbl.m and n.new + n.merged > 0 then
            local bs = {}
            for b in pairs(ask.bs) do bs[#bs + 1] = b end
            table.sort(bs)
            for _, b in ipairs(bs) do pull.crs[#pull.crs + 1] = b end
        end
        nextCR()
    end
end)

-- Answering: CQ with the buckets of a kind, CR with a blob, CW when busy
local function fromMember(sender, chan, fn)
    if chan ~= "WHISPER" or not AmisiaDB or not ns.Get("collect.share") then return end
    local name = ns.TrustName(sender)
    if not name then
        stats.refused = stats.refused + 1
        return
    end
    ns.TrustWait(name, "member", function(ok)
        if not ok then
            stats.refused = stats.refused + 1
            return
        end
        if canTalk() then fn(name) end
    end)
end

local function busyFor(low)
    local t, active = now(), {}
    for x, a in pairs(askers) do
        if a.at and t - a.at < L.activeKeep then active[x] = true end
    end
    for _, s in ipairs(serve) do active[s.low] = true end
    if active[low] then return false end
    local n = 0
    for _ in pairs(active) do n = n + 1 end
    return n >= L.servePeers
end

local function shareLeft(low) return askerOf(low).bytes < L.sessionBytes / L.askerShare and stats.bytes < L.sessionBytes end
-- busy: come back in wait seconds (default busyWait); a request is never left without an answer
local function sendCW(name, low, wait)
    send("CW", { tostring(math.max(1, math.min(3600, math.floor(wait or L.busyWait)))) }, "WHISPER", name, nil, low, true)
end

ns.CommOn("CQ", function(sender, f, chan)
    fromMember(sender, chan, function(name)
        local low = name:lower()
        if not shareLeft(low) then return sendCW(name, low, L.doneWait) end
        if busyFor(low) then return sendCW(name, low) end
        askerOf(low).at = now()
        local kind = f[1]
        local buckets = indexNow().kinds[kind].buckets
        local parts, cur = {}, {}
        for b = 0, L.buckets - 1 do
            local bk = buckets[b]
            if bk then
                if #cur >= L.ciEntries then
                    parts[#parts + 1] = table.concat(cur, ",")
                    cur = {}
                end
                cur[#cur + 1] = ("%02x:%s:%d"):format(b, bk.hash, #bk.ids)
            end
        end
        if #cur > 0 then parts[#parts + 1] = table.concat(cur, ",") end
        if #parts == 0 then parts[1] = "-" end
        for i = 1, #parts do
            if not send("CI", { kind, tostring(i), tostring(#parts), parts[i] }, "WHISPER", name, nil, low) then break end
        end
    end)
end)

ns.CommOn("CR", function(sender, f, chan)
    fromMember(sender, chan, function(name)
        local low = name:lower()
        if not shareLeft(low) then return sendCW(name, low, L.doneWait) end
        local kind, b = f[1]:sub(1, 1), tonumber(f[1]:sub(2), 16)
        local buckets = indexNow().kinds[kind].buckets
        local ids = {}
        for i = 1, #f - 1, 2 do
            local bk = buckets[tonumber(f[i]:sub(2), 16)]
            local known = {}
            if f[i + 1] ~= "*" then
                for e in (f[i + 1] .. ","):gmatch("([^,]*),") do known[e:lower()] = true end
            end
            for _, id in ipairs(bk and bk.ids or {}) do
                if not known[known4(id, bk.dig[id])] then ids[#ids + 1] = id end
            end
        end
        for i = #serve, 1, -1 do
            if serve[i].low == low then table.remove(serve, i) end
        end
        if busyFor(low) or #serve >= L.serveMax then return sendCW(name, low) end
        askerOf(low).at = now()
        serve[#serve + 1] = { name = name, low = low, kind = kind, b = b, ids = ids, at = now() }
    end)
end)

-- The records of ids as a blob, each as heard (own mask 0); a quest in the version 2 layout.
local function wire(kind, ids)
    local c = ns.CollectDB()
    local t = { v = ns.COLLECT_BLOB_V, k = kind, r = {} }
    for _, id in ipairs(ids) do
        local s = c and c[kind][id] and ns.CollectWire(kind, c[kind][id])
        if s then
            t.r[#t.r + 1] = id
            t.r[#t.r + 1] = s
        end
    end
    if #t.r == 0 then t.r = nil end
    return t
end

-- The longest front of ids that packs into one blob (maxParts, 60 records); a cut one says so (m).
local function fit(kind, ids, maxParts)
    maxParts = math.min(maxParts or L.blobParts, L.blobParts)
    local n = math.min(#ids, L.blobRecords)
    for _ = 1, 8 do
        local list = {}
        for i = 1, n do list[i] = ids[i] end
        local tbl = wire(kind, list)
        if n < #ids then tbl.m = true end
        local packed = ns.CommPack(tbl)
        if not packed then return nil end
        local parts = math.ceil(#packed / 200)
        if parts <= maxParts then return tbl, packed end
        if n <= 1 then return nil end
        n = math.max(1, math.min(n - 1, math.floor(n * maxParts / parts * 0.95)))
    end
    return nil
end

local function partsRecent()
    local t, keep, n = now(), {}, 0
    for _, p in ipairs(partsLog) do
        if t - p[1] < L.partsWindow then
            keep[#keep + 1] = p
            n = n + p[2]
        end
    end
    partsLog = keep
    return n
end

local function nextServe()
    local t, best = now(), nil
    for i = #serve, 1, -1 do
        if t - serve[i].at > L.serveKeep then table.remove(serve, i) end
    end
    for i, s in ipairs(serve) do
        local last = askerOf(s.low).served or -math.huge
        if not best or last < best.last then best = { i = i, last = last } end
    end
    return best and best.i
end

-- Seconds until the parts window has room for need parts.
local function windowFree(need)
    local over = partsRecent() + need - L.partsMax
    if over <= 0 then return 0 end
    local t = now()
    for _, p in ipairs(partsLog) do
        over = over - p[2]
        if over <= 0 then return p[1] + L.partsWindow - t end
    end
    return L.partsWindow
end

-- One blob of a waiting request when the gaps allow it, sized to the asker's remaining share and the parts window; a
-- cut blob says so (m). A request that cannot be answered in time gets a CW with the wait (long once the share is spent).
local function serveOne()
    if #serve == 0 or not canTalk() then return end
    local t = now()
    if lastBlob and t - lastBlob < L.serveGap then return end
    local i = nextServe()
    if not i then return end
    local s = serve[i]
    local a = askerOf(s.low)
    local left = math.min(L.sessionBytes - stats.bytes, L.sessionBytes / L.askerShare - a.bytes)
    local maxParts = math.min(L.blobParts, math.floor(left / (200 + PART_OVERHEAD)))
    if maxParts < 1 then
        debugLine(ns.L["Sendegrenze erreicht."])
        table.remove(serve, i)
        return sendCW(s.name, s.low, L.doneWait)
    end
    local room = L.partsMax - partsRecent()
    local need = math.min(maxParts, L.minParts)
    if room < need then
        local wait = windowFree(need)
        if t + wait > s.at + L.crWait - L.answerMargin then
            table.remove(serve, i)
            sendCW(s.name, s.low, math.ceil(wait))
        end
        return
    end
    local tbl, packed = fit(s.kind, s.ids, math.min(maxParts, room))
    if not tbl then
        table.remove(serve, i)
        return sendCW(s.name, s.low, maxParts < L.blobParts and L.doneWait or L.busyWait)
    end
    local parts = math.ceil(#packed / 200)
    local estimate = #packed + parts * PART_OVERHEAD
    if not afford(estimate, s.low) then
        debugLine(ns.L["Sendegrenze erreicht."])
        table.remove(serve, i)
        return sendCW(s.name, s.low, L.doneWait)
    end
    local ok, n, bytes = ns.CommSendBlob("CK", blobKey(s.kind, s.b), tbl, "WHISPER", s.name, { low = true, when = canTalk })
    table.remove(serve, i)
    if not ok then return end
    charge(bytes or estimate, s.low)
    stats.served = stats.served + 1
    lastBlob = t
    a.served, a.at = t, t
    partsLog[#partsLog + 1] = { t, n or parts }
end

-- The clock
local function tick()
    if not AmisiaDB then return end
    local t = now()
    if pull and not canTalk() then
        stopPull(true)
    elseif pull and t > pull.deadline then
        if pull.stage == "gap" then
            nextCR()
        elseif pull.stage == "CK" then
            if pull.akey then asked[pull.akey] = nil end
            missed()
        else
            pull = nil
        end
    end
    if not pull then startNext() end
    announce()
    serveOne()
    for k, a in pairs(asked) do
        if t - a.at > L.askKeep then asked[k] = nil end
    end
    for low, at in pairs(cqAt) do
        if t - at >= KEY_GAP then cqAt[low] = nil end
    end
end

C_Timer.NewTicker(L.tick, ns.Perf.Wrap("Ticker CollectSync", function()
    local ok, err = pcall(tick)
    if not ok then report(err) end
end))

function ns.CollectSyncStats()
    local out = {}
    for k, v in pairs(stats) do out[k] = v end
    out.crHour = hourCount()
    return out
end

-- Opens a request for buckets of a kind at a sender as a pull would (tests and the self-test).
function ns.CollectSyncOpenAsk(name, kind, buckets)
    local bs = {}
    for _, b in ipairs(buckets) do bs[b] = true end
    local akey = ("%s%02x|%s"):format(kind, buckets[1], name:lower())
    asked[akey] = { at = now(), kind = kind, b = buckets[1], bs = bs }
end

function ns.CollectSyncState()
    return { pulling = pull and pull.name or nil, waiting = #peers, serving = #serve }
end
end)
