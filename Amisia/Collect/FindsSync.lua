-- Finds to the author (F-356, D-259, docs/specs/2026-12-22-funde-an-den-autor.md): a player who said yes once sends what he saw himself of the
-- game (quests, vendors, world drops, the loot of bosses he opened) to the author's character, by whisper, while both are online. Only game data:
-- no name, guild, recipe, soft-reserve or raid goes along; the level he took a quest at stays out too. Round by round, 16 records at most:
--   UH <proto> <nonce> <version> <records waiting> <key:digest,...> <account mark>   player -> author: this I have
--   UW <nonce> W <mask of 4 hex> | B <seconds> | N | D <taken>        author -> player: this I want | busy | not now | taken
--   blob UK { v, l = locale, r = { key, record, ... } }               player -> author, only for an open UW W
-- A key is q/s/w and the id (the records of Collector.lua) or d and the kill id (Drops.lua); the digest leaves out what differs between two
-- honest players (day, exact place, texts in their language). The author's client keeps the finds apart in AmisiaDB.finds.box, never merges them
-- and never passes them on; tools/build_finds.py takes them on the N100 and Data/FindsDone.lua says what it holds. A sender is kept as a salted
-- checksum of the name the server gave, for counting and blocking only; the account mark (random, so also salted here) makes the characters
-- of one honest account one witness.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local Fi = {}
ns.Finds = Fi

local PROTO, BLOB_V = 1, 1
local KEY = "0000-00-04:"
local LIM = {
    first = 300, firstSpread = 300,        -- the first round 5 to 10 minutes after the login
    tick = 15, gap = 4,                    -- seconds between two looks, and between two rounds
    uwWait = 45, dWait = 150,              -- the answer to UH, the word that a blob was taken
    retry = 3600, triesDay = 4,            -- the author does not answer: again after an hour, so often a day
    refused = 43200,                       -- after an N
    batch = 16, entryBytes = 200,          -- records and bytes of the list in one UH
    dayBytes = 30720,                      -- what a player sends a day
    step = 20,                             -- records looked at per frame
    ask = 25, askAgain = 30,               -- the question after the login; again when it would disturb
    thanks = 25,
    -- the author's side
    open = 4, busy = 120,                  -- players served at once
    boxMax = 3000, senderBytes = 40960, allBytes = 307200,   -- records kept; bytes a day from one, from all
    senderMax = 500,                       -- records kept of one sender
    enough = 3,                            -- players who say the same: no more needed
}
Fi.LIMITS = LIM

local stats = { rounds = 0, sent = 0, taken = 0, bad = 0, refused = 0, unasked = 0 }
function Fi.Stats() return stats end

local function epoch() return math.floor(time()) end
local function now() return GetTime() end
local function hex4(s) return ns.Checksum(s):sub(13, 16) end
local function on() return ns.Get("collect.author") == true end

-- The saved table
local function state()
    if type(AmisiaDB) ~= "table" then return nil end
    local f = AmisiaDB.finds
    if type(f) ~= "table" then
        f = {}
        AmisiaDB.finds = f
    end
    f.v = 1
    if type(f.sent) ~= "table" then f.sent = {} end
    if type(f.day) ~= "table" then f.day = {} end
    return f
end

local function today(f)
    local d = ns.DropsToday()
    if f.day.d ~= d then f.day = { d = d, bytes = 0, tries = 0 } end
    return f.day
end

-- Who the author is
local function realmId()
    local guid = ns.Plain(UnitGUID and UnitGUID("player"))
    return type(guid) == "string" and tonumber(guid:match("^Player%-(%d+)%-")) or nil
end
local function onRealm(a) return a.realm == nil or a.realm == realmId() end

-- The author's character as seen from here (client, faction, realm), nil when it cannot be reached or is oneself.
function Fi.Author()
    local Fb = ns.Feedback
    if not Fb or Fb.IsAuthor() then return nil end
    for _, a in ipairs(Fb.Targets()) do if onRealm(a) then return a end end
    return nil
end

function Fi.IsAuthor()
    local a = ns.Feedback and ns.Feedback.AuthorNamed(ns.UnitFullName("player"))
    return a ~= nil and onRealm(a)
end

-- A guild mate's finds reach the author through the guild exchange.
local function inHisGuild(a) return ns.InGuild() and ns.IsVerifiedMember(a.name) ~= false end

-- Records and digests
local function list(t) return table.concat(ns.SortedKeys(t), ",") end
local function known(v) return (v == "" or v == 0) and "0" or "1" end

local DIGEST = {
    q = function(r)
        return table.concat({ r.giver, known(r.gpos), r.ender, known(r.epos), table.concat(r.rewards, ","), table.concat(r.choices, ","),
            r.qlevel, r.fac, r.pre, known(r.obj) }, ";")
    end,
    s = function(r) return known(r.pos) .. ";" .. list(r.items) end,
    w = function(r) return table.concat({ r.class, r.inst, list(r.items) }, ";") end,
}

-- A kill as text, "npc;instance;difficulty;day;encounter;source;item:count,...", and back (nil when it is no valid record).
local function killText(r, items)
    local it = {}
    for _, id in ipairs(ns.SortedKeys(items)) do it[#it + 1] = id .. ":" .. items[id] end
    return table.concat({ r.npc, r.inst, r.diff, r.day, r.enc or 0, r.src, table.concat(it, ",") }, ";")
end
local function killOf(s)
    if type(s) ~= "string" or #s > 400 then return nil end
    local npc, inst, diff, day, enc, src, items = s:match("^(%d+);(%d+);(%d+);(%d+);(%d+);([GE]);([%d:,]+)$")
    if not npc then return nil end
    local r = { npc = tonumber(npc), inst = tonumber(inst), diff = tonumber(diff), day = tonumber(day), enc = tonumber(enc), src = src,
                o = "00000000", it = {} }
    for e in (items .. ","):gmatch("([^,]*),") do
        local id, n = e:match("^(%d+):(%d+)$")
        id = tonumber(id)
        if not id or r.it[id] then return nil end
        r.it[id] = tonumber(n)
    end
    if r.enc == 0 then r.enc = nil end
    if not ns.DropsValidRecord(r, ns.DropsToday()) or killText(r, r.it) ~= s then return nil end
    return r
end

local function splitKey(key)
    if type(key) ~= "string" then return nil end
    local kind, id = key:match("^([qsw])(%d+)$")
    id = tonumber(id)
    if kind then return id and id >= 1 and id <= 9999999 and key == kind .. id and kind or nil, id end
    id = key:match("^d(%x%x%x%x%x%x%x%x)$")
    return id and "d" or nil, id
end

local ownNames
-- The digest of a record text of kind, nil for an invalid one or one that says nothing.
-- Whether a record says anything the builds could use.
local SAYS = {
    q = function(r) return r.giver ~= 0 or r.ender ~= 0 or #r.rewards > 0 or #r.choices > 0 end,
    s = function(r) return next(r.items) ~= nil end,
    w = function(r) return next(r.items) ~= nil end,
}
local function digestOf(kind, s)
    if kind == "d" then
        local r = killOf(s)
        return r and hex4(table.concat({ r.npc, r.inst, r.diff, (s:match("([^;]*)$")) }, ";")), r
    end
    local r = ns.CollectParse(kind, s)
    if not r or r.own ~= 0 or not SAYS[kind](r) then return nil end
    return hex4(DIGEST[kind](r)), r
end
Fi.Digest = digestOf

-- The first names of the account's characters, in lower case.
function ownNames()
    local out = {}
    local function add(n)
        n = type(n) == "string" and n:match("^(%S+)")
        if n and #n >= 3 then out[#out + 1] = n:lower() end
    end
    add(ns.UnitFullName("player"))
    for n in pairs(ns.AccountChars()) do add(n) end
    return out
end

-- What this client saw itself of key, as it is sent; nil when there is nothing.
local function ownText(key)
    local kind, id = splitKey(key)
    if not kind then return nil end
    if kind == "d" then
        local d = ns.DropsDB()
        local r = d and d.k[id]
        if not r or not r.mine or type(r.oi) ~= "table" or next(r.oi) == nil then return nil end
        return killText(r, r.oi), kind
    end
    local c = ns.CollectDB()
    local s = ns.CollectOwnOnly(kind, c and c[kind][id])
    -- a quest text may call the player by his name: then no texts go
    if s and kind == "q" then
        for _, name in ipairs(ownNames()) do
            if s:lower():find(name, 1, true) then return ns.CollectNoTexts(kind, s), kind end
        end
    end
    return s, kind
end
Fi.OwnText = ownText

-- The player's side
-- Whether a round may go now: he said yes, the author can be reached, nothing the player does is disturbed.
local function quiet()
    if not AmisiaDB or not on() or not Fi.Author() then return false end
    if not ns.CommAvailable() or not ns.CommPacking() or ns.CommHeld() then return false end
    if type(IsInInstance) == "function" and ns.Plain((IsInInstance())) == true then return false end
    local _, kind = GetInstanceInfo()
    kind = ns.Plain(kind)
    if kind ~= nil and kind ~= "none" then return false end
    if InCombatLockdown() or ns.InBattlefield() then return false end
    if ns.Active and ns.Active() ~= nil then return false end
    return not inHisGuild(Fi.Author())
end
Fi.CanTalk = quiet

local todo, todoGen            -- { { key, digest, day } } the newest first; the state of the collectors they were read at
local preparing = false
local round                    -- { nonce, list, stage = "UH"/"UK", deadline, sending = { [key] = true } }
local nextRound

local function generation() return ns.CollectOwnChanges() + ns.DropsAdded() end

-- Reads what is still to be sent, a few records a frame.
local function prepare()
    if preparing then return end
    preparing = true
    local keys, gen = {}, generation()
    local c, d = ns.CollectDB(), ns.DropsDB()
    for _, kind in ipairs({ "q", "s", "w" }) do for id in pairs(c and c[kind] or {}) do keys[#keys + 1] = kind .. id end end
    for id, r in pairs(d and d.k or {}) do if r.mine then keys[#keys + 1] = "d" .. id end end
    local f, out, seen, at = state(), {}, {}, 0
    local step
    step = function()
        for _ = 1, LIM.step do
            at = at + 1
            local key = keys[at]
            if not key then
                for k in pairs(f.sent) do if not seen[k] then f.sent[k] = nil end end
                table.sort(out, function(a, b)
                    if a.day ~= b.day then return a.day > b.day end
                    return a.key < b.key
                end)
                todo, todoGen, preparing = out, gen, false
                return
            end
            local s, kind = ownText(key)
            local dig, r = nil, nil
            if s then dig, r = digestOf(kind, s) end
            if dig then
                seen[key] = true
                if f.sent[key] ~= dig then out[#out + 1] = { key = key, digest = dig, day = r.day } end
            end
        end
        C_Timer.After(0, step)
    end
    step = ns.Perf.Wrap("Timer FindsSync", step)
    step()
end

-- The first records of the list that fit one UH.
local function batch()
    local out, size = {}, 0
    for _, e in ipairs(todo or {}) do
        local n = #e.key + #e.digest + 2
        if #out >= LIM.batch or size + n > LIM.entryBytes then break end
        out[#out + 1] = e
        size = size + n
    end
    return out
end

local function tell(kind, fields, target, key, when)
    return ns.CommSend(kind, fields, "WHISPER", target, { anyone = true, low = true, ttl = 40, when = when, key = key })
end

-- The same for every character of this account: a checksum of its random client id.
local function accountMark()
    local d = ns.DropsDB()
    return ns.Checksum("finds:" .. tostring(d and d.me)):sub(1, 8)
end

local function startRound()
    local f, a = state(), Fi.Author()
    local day = f and today(f)
    if not a or round or day.bytes >= LIM.dayBytes then return false end
    local l = batch()
    if #l == 0 then return false end
    local nonce = ("%04x"):format(math.random(0, 65535))
    local entries = {}
    for i, e in ipairs(l) do entries[i] = e.key .. ":" .. e.digest end
    if not tell("UH", { tostring(PROTO), nonce, ns.VERSION, tostring(math.min(#todo, 99999)), table.concat(entries, ","), accountMark() }, a.name, "UH", quiet) then
        return false
    end
    stats.rounds = stats.rounds + 1
    round = { nonce = nonce, list = l, stage = "UH", deadline = now() + LIM.uwWait, author = a.name }
    return true
end

local function later(seconds)
    round = nil
    local f = state()
    if f then f.next = epoch() + seconds end
end

-- The records of the round are with the author (or he does not need them): never again in this form. When he took fewer than were sent
-- nothing counts as sent: the next UH tells what is missing.
local function finishRound(taken)
    local f, r = state(), round
    round = nil
    if not f or not r then return end
    if r.count and taken < r.count then
        today(f).tries = today(f).tries + 1
        return later(LIM.retry)
    end
    local gone = {}
    for _, e in ipairs(r.list) do
        if not r.sending or r.sending[e.key] ~= false then
            f.sent[e.key] = e.digest
            gone[e] = true
        end
    end
    local keep = {}
    for _, e in ipairs(todo or {}) do if not gone[e] then keep[#keep + 1] = e end end
    todo = keep
    today(f).tries = 0
    f.total = (tonumber(f.total) or 0) + taken
    if not f.thanked and f.total >= LIM.thanks then
        f.thanked = true
        ns.msg(L["Danke! Schon %d deiner Funde sind beim Autor angekommen und helfen, Amisia aktuell zu halten."]:format(f.total))
    end
    C_Timer.After(LIM.gap, function() nextRound() end)
end

nextRound = function()
    local f = state()
    if not f or round or not quiet() or epoch() < (tonumber(f.next) or 0) then return end
    if today(f).tries >= LIM.triesDay then return end
    if not todo or (#todo == 0 and todoGen ~= generation()) then return prepare() end
    startRound()
end

local function fromAuthor(sender)
    return ns.Feedback.AuthorNamed(ns.StripOwnRealm(sender) or sender) ~= nil
end

-- The blob with the wanted records; what does not fit stays for a later round, a single record that never fits counts as sent.
local function sendWanted(wanted)
    local n = #wanted
    while n > 0 do
        local r = {}
        for i = 1, n do
            local s = ownText(wanted[i].key)
            if s and digestOf(wanted[i].key:sub(1, 1), s) == wanted[i].digest then
                r[#r + 1] = wanted[i].key
                r[#r + 1] = s
            end
        end
        if #r == 0 then return finishRound(0) end
        local ok, why, bytes = ns.CommSendBlob("UK", KEY .. tonumber(round.nonce, 16), { v = BLOB_V, l = GetLocale(), r = r }, "WHISPER", round.author,
            { anyone = true, low = true, ttl = LIM.dWait - 20, when = quiet, key = "UK" })
        if ok then
            round.sending = {}
            for i, e in ipairs(wanted) do round.sending[e.key] = i <= n end
            round.stage, round.deadline, round.count = "UK", now() + LIM.dWait, #r / 2
            local day = today(state())
            day.bytes = day.bytes + (tonumber(bytes) or 0)
            stats.sent = stats.sent + #r / 2
            return
        end
        if why ~= L["Daten zu groß."] then return later(LIM.retry) end
        n = math.floor(n / 2)
    end
    finishRound(0)
end

ns.CommOn("UW", function(sender, f, chan)
    if chan ~= "WHISPER" or not round or f[1] ~= round.nonce or not fromAuthor(sender) then return end
    local what = f[2]
    if what == "B" then return later(math.max(60, math.min(tonumber(f[3]) or LIM.busy, 3600))) end
    if what == "N" then return later(LIM.refused) end
    if what == "D" and round.stage == "UK" then return finishRound(math.min(tonumber(f[3]) or 0, #round.list)) end
    if what ~= "W" or round.stage ~= "UH" then return end
    local mask, wanted = tonumber(f[3], 16) or 0, {}
    for i, e in ipairs(round.list) do
        if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then wanted[#wanted + 1] = e end
    end
    if #wanted == 0 then return finishRound(0) end
    sendWanted(wanted)
end)

local firstAt
-- the spread from the own drop key: a random draw at the login would shift the other parts' random delays
ns.OnEvent("PLAYER_LOGIN", function()
    local d = ns.DropsDB()
    firstAt = now() + LIM.first + (d and type(d.me) == "string" and tonumber(d.me:sub(1, 4), 16) or 0) % (LIM.firstSpread + 1)
end)

function Fi.Tick()
    if round and now() > round.deadline then
        -- no answer: he is not online, or something got lost
        local day = today(state())
        day.tries = day.tries + 1
        ns.CommCancel("UH")
        ns.CommCancel("UK")
        later(LIM.retry)
    end
    if firstAt and now() >= firstAt then nextRound() end
end
C_Timer.NewTicker(LIM.tick, ns.Perf.Wrap("Ticker FindsSync", function() Fi.Tick() end))

-- The author's side
local open = {}        -- [lower name] = { nonce, keys = { [key] = digest }, at, sid }
local same             -- [key .. digest] = how many senders said it

local function box()
    local f = state()
    if not f then return nil end
    local b = f.box
    if type(b) ~= "table" then
        b = {}
        f.box = b
    end
    if type(b.salt) ~= "string" or #b.salt ~= 16 then
        b.salt = ns.Checksum(("%s:%s:%s"):format(tostring({}), tostring(time()), tostring(GetTime())))
    end
    if type(b.t) ~= "table" then b.t = {} end
    if type(b.blocked) ~= "table" then b.blocked = {} end
    local d = ns.DropsToday()
    if b.day ~= d then b.day, b.bytes = d, 0 end
    return b
end

-- A kept record: "<epoch>;<digest>;<record>".
local function kept(v)
    if type(v) ~= "string" then return nil end
    local at, dig, rec = v:match("^(%d+);(%x%x%x%x);(.+)$")
    return tonumber(at), dig, rec
end

local function countSame()
    if same then return same end
    same = {}
    for _, s in pairs(box().t) do
        for key, v in pairs(s.r) do
            local _, dig = kept(v)
            same[key .. dig] = (same[key .. dig] or 0) + 1
        end
    end
    return same
end

-- Records kept, and the players they are from.
function Fi.Count()
    local n, who = 0, 0
    local b = AmisiaDB and AmisiaDB.finds and AmisiaDB.finds.box
    for _, s in pairs(b and b.t or {}) do
        local m = ns.Count(s.r)
        n = n + m
        if m > 0 then who = who + 1 end
    end
    return n, who
end

local function senderId(b, low) return ns.Checksum(b.salt .. ":" .. low):sub(1, 8) end

-- Whether the author's own play goes first: no answer then, the player tries again in an hour.
local function ownPlay()
    if ns.Active and ns.Active() ~= nil then return true end
    if type(IsInInstance) == "function" and ns.Plain((IsInInstance())) == true then return true end
    return ns.InBattlefield()
end

local function wants(b, sid, key, dig)
    local kind, id = splitKey(key)
    local s = b.t[sid]
    if s and s.r[key] and select(2, kept(s.r[key])) == dig then return false end
    if (countSame()[key .. dig] or 0) >= LIM.enough then return false end
    if kind == "d" then
        local d = ns.DropsDB()
        return not (d and d.k[id] and d.k[id].mine)
    end
    local own = ownText(key)
    return not own or digestOf(kind, own) ~= dig
end

local function plainName(sender)
    local name = ns.FullName(ns.StripOwnRealm(sender) or sender)
    return name and #name <= 60 and name:lower() or nil
end

ns.CommOn("UH", function(sender, f, chan)
    if chan ~= "WHISPER" or not Fi.IsAuthor() then return end
    local low, b = plainName(sender), box()
    if not low or not b or ownPlay() then return end
    local nonce, sid = f[2], senderId(b, low)
    if b.blocked[sid] then stats.refused = stats.refused + 1 return end
    local function answer(...) return tell("UW", { nonce, ... }, sender, "UW:" .. low) end
    local s = b.t[sid]
    if tonumber(f[1]) ~= PROTO or b.bytes >= LIM.allBytes or Fi.Count() >= LIM.boxMax
        or (s and (ns.Count(s.r) >= LIM.senderMax or (s.day == b.day and (s.bytes or 0) >= LIM.senderBytes))) then
        stats.refused = stats.refused + 1
        return answer("N")
    end
    local t, busy = now(), 0
    for k, o in pairs(open) do
        if t - o.at > LIM.dWait then open[k] = nil elseif k ~= low then busy = busy + 1 end
    end
    if busy >= LIM.open then return answer("B", tostring(LIM.busy)) end
    local keys, mask, bit = {}, 0, 1
    for e in (f[5] .. ","):gmatch("([^,]*),") do
        local key, dig = e:match("^(%w+):(%x%x%x%x)$")
        dig = dig and dig:lower()
        if splitKey(key) and not keys[key] and wants(b, sid, key, dig) then
            keys[key] = dig
            mask = mask + bit
        end
        bit = bit * 2
    end
    open[low] = mask > 0 and { nonce = nonce, keys = keys, at = t, sid = sid, v = f[3], c = senderId(b, "account:" .. f[6]) } or nil
    answer("W", ("%04x"):format(mask))
end)

-- Whether Core/Comm.lua may take packed data of this sender, who need not be a guild member: only the answer to an open question of the author's.
function Fi.Expects(sender, key)
    local low = type(sender) == "string" and plainName(sender)
    local o = low and open[low]
    return o ~= nil and now() - o.at <= LIM.dWait and key == KEY .. tonumber(o.nonce, 16) and Fi.IsAuthor()
end

-- A blob checked whole: every record was asked for, is valid, heard (own mask 0), of its announced digest and not of the future. Texts in
-- another language than this client's are left out. nil when anything does not fit.
local function check(tbl, o)
    if type(tbl) ~= "table" or tbl.v ~= BLOB_V or type(tbl.l) ~= "string" or not tbl.l:match("^%l%l%u%u$") or type(tbl.r) ~= "table" then return nil end
    local n = #tbl.r
    if n == 0 or n % 2 ~= 0 or n > 2 * LIM.batch or ns.Count(tbl.r) ~= n then return nil end
    local out, seen, limit = {}, {}, ns.DropsToday() + 1
    for i = 1, n, 2 do
        local key, s = tbl.r[i], tbl.r[i + 1]
        local kind = splitKey(key)
        if not kind or seen[key] or not o.keys[key] then return nil end
        local dig, r = digestOf(kind, s)
        if dig ~= o.keys[key] or r.day > limit then return nil end
        seen[key] = true
        if kind ~= "d" and tbl.l ~= GetLocale() then s = ns.CollectNoTexts(kind, s) end
        out[#out + 1] = { key = key, digest = dig, text = s }
    end
    return out
end

ns.CommOnBlob("UK", function(sender, tbl, chan, key)
    if chan ~= "WHISPER" or not Fi.Expects(sender, key) then
        stats.unasked = stats.unasked + 1
        return
    end
    local low, b = plainName(sender), box()
    local o = open[low]
    open[low] = nil
    local got = check(tbl, o)
    if not got then
        stats.bad = stats.bad + 1
        got = {}
    end
    local s = b.t[o.sid] or { r = {} }
    if s.day ~= b.day then s.day, s.bytes = b.day, 0 end
    local at, n = epoch(), Fi.Count()
    local seen = countSame()
    local took = 0
    for _, e in ipairs(got) do
        if s.r[e.key] or (n + took < LIM.boxMax and ns.Count(s.r) < LIM.senderMax) then
            local _, before = kept(s.r[e.key])
            if before then seen[e.key .. before] = seen[e.key .. before] - 1 end
            s.r[e.key] = ("%d;%s;%s"):format(at, e.digest, e.text)
            seen[e.key .. e.digest] = (seen[e.key .. e.digest] or 0) + 1
            local size = #e.key + #e.text + 24   -- with what the saved file adds
            s.bytes, b.bytes = s.bytes + size, b.bytes + size
            took = took + 1
        end
    end
    s.v, s.at, s.c = o.v, at, o.c
    if took > 0 or b.t[o.sid] then b.t[o.sid] = s end
    stats.taken = stats.taken + took
    tell("UW", { o.nonce, "D", tostring(took) }, sender, "UW:" .. low)
    if took > 0 then ns.FireSoon("FEEDBACK") end
end)

-- Drops what a sender (his mark, as the N100's report names it) sent and takes nothing more of him; again: lets him in.
function Fi.Block(sid)
    local b = Fi.IsAuthor() and box()
    if not b or type(sid) ~= "string" or not sid:match("^%x%x%x%x%x%x%x%x$") then return nil end
    sid = sid:lower()
    if b.blocked[sid] then
        b.blocked[sid] = nil
        return false
    end
    b.blocked[sid], b.t[sid], same = true, nil, nil
    return true
end

-- On load: the shape, and out goes what the N100 already holds (Data/FindsDone.lua: up to when).
function Fi.Loaded(root)
    if type(root.finds) ~= "table" then return end
    local f = state()
    if type(f.box) ~= "table" then return end
    local b, done = box(), tonumber(ns.FINDS_DONE) or 0
    if done > epoch() + 86400 then done = 0 end   -- a clock ran wrong: rather twice than lost
    same = nil
    for sid, s in pairs(b.t) do
        if type(sid) ~= "string" or type(s) ~= "table" or type(s.r) ~= "table" then
            b.t[sid] = nil
        else
            for key, v in pairs(s.r) do
                local at = kept(v)
                if not at or at <= done or not splitKey(key) then s.r[key] = nil end
            end
            if next(s.r) == nil and s.day ~= b.day then b.t[sid] = nil end
        end
    end
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then Fi.Loaded(AmisiaDB) end
end)

-- The one question
local function disturbs()
    local news = ns._whatsNew and ns._whatsNew.frame()
    local other = _G.AmisiaConfirmFrame   -- another question of Amisia's is open
    return InCombatLockdown() or ns.CommHeld() or (news and news:IsShown()) or (other and other:IsShown()) or false
end
local rosterTries = 0

function Fi.ShouldAsk()
    local f, a = state(), Fi.Author()
    return f ~= nil and not f.asked and not on() and a ~= nil and not inHisGuild(a)
end

function Fi.Ask()
    local a = Fi.Author()
    -- the guild list is not there yet: whether he is a guild mate of the author's is not known
    if a and ns.InGuild() and ns.IsVerifiedMember(a.name) == nil and rosterTries < 20 then
        rosterTries = rosterTries + 1
        C_Timer.After(LIM.askAgain, Fi.Ask)
        return false
    end
    if not Fi.ShouldAsk() then return false end
    if disturbs() then
        C_Timer.After(LIM.askAgain, Fi.Ask)
        return false
    end
    -- asked is asked: closing the window without a choice is a no
    state().asked = true
    ns.W.Confirm(L["Hilfst du mit, Amisia aktuell zu halten?"],
        L["Amisia kann das, was du im Spiel siehst (Quests, Händler, Beute von Bossen und Mobs, jeweils mit Ort), im Hintergrund an den Autor des Addons schicken. Nichts über deine Gilde, deine Berufe oder deine Raids, und dein Name wird nicht gespeichert. Du kannst es jederzeit unter Einstellungen > Quellen-Sammler ändern."],
        L["Ja, gern"], function()
            ns.Set("collect.author", true)
            ns.msg(L["Danke! Deine Funde gehen ab jetzt im Hintergrund an den Autor."])
        end, nil, L["Nein"])
    return true
end

local entered = false
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    if entered then return end
    entered = true
    C_Timer.After(LIM.ask, Fi.Ask)
end)

-- One line for /amisia quellen.
function Fi.Line()
    if Fi.IsAuthor() then
        local n, who = Fi.Count()
        return L["Funde: %d Sätze von %d Spielern warten auf den Datenbau."]:format(n, who)
    end
    if not Fi.Author() then return L["Funde an den Autor: von hier nicht erreichbar (anderer Server, andere Fraktion oder anderes Spiel)."] end
    local f = state()
    return L["Funde an den Autor: %s, %d angekommen, %s warten."]:format(on() and L["an"] or L["aus"], tonumber(f and f.total) or 0,
        todo and tostring(#todo) or "?")
end

table.insert(ns.COLLECT_SETTINGS.items, { key = "collect.author", type = "toggle", label = L["Funde an den Autor schicken"], default = false,
    tip = L["Quests, Händler und Beute, die du selbst gesehen hast, gehen im Hintergrund an den Autor von Amisia, damit die Daten aktuell bleiben. Ohne Namen, Gilde, Berufe, Soft-Reserves und Raids. Nur auf seinem Server und seiner Fraktion."] })
ns.RegisterSettings(ns.COLLECT_SETTINGS)

Fi._test = { round = function() return round end, todo = function() return todo end, open = function() return open end,
             start = function() firstAt = 0 end, killText = killText }
end)
