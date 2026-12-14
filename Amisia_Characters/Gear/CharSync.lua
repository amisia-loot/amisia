-- The exchange between the player's own accounts (F-305, D-229, spec docs/specs/2026-12-14-charaktere-mehrere-accounts.md):
-- the pairing of two accounts and, while both are online in one guild, the characters of each to the other. Only whispers,
-- only to a paired account; the store is Gear/CharLinks.lua.
--
-- Pairing: Y.Ask(name) sends JA (a token, the own mark) to the character that is online on the other account. There the
-- request waits for a click (a chat line and a row on the page Accounts, never a window by itself); both show the same
-- four digits. Y.Accept answers JO with the second half of the key: token + half = the key both keep.
-- Exchange: every LIM.step seconds, outside of combat and instances, Amisia looks whether a character of a paired account
-- is online (the guild roster, its GUID the known one). It sends it JL: the key and the own characters with a checksum each.
-- The other side answers the first one with its own list, drops the characters that are gone and asks for what is new or
-- changed, one at a time (JW -> blob JC). A changed list goes again after LIM.again seconds at the earliest.
-- Trust: the key (it is only ever whispered to a paired account), the guild (blob parts come from members only), and a blob
-- only as the answer to the open question.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local C, K = ns.Chars, ns.CharLinks

local Y = {}
ns.CharSync = Y

local LIM = {
    first = { 20, 40 },    -- seconds after the login, at random in between
    step = 30,
    again = 120,           -- between two lists to the same account
    greet = 600,           -- a first list without an answer goes again
    ask = 300,             -- a request for a pairing is open so long
    askGap = 31,           -- between two requests to the same character (Comm.lua drops a JA within 30 s)
    requests = 3,
    fresh = 60,            -- a character that wrote counts as online so long
    wait = 90,             -- for a character that was asked for
    tries = 3,
    served = 120, window = 600,   -- characters given per account in the window
    entry = 190,           -- bytes of the entries of one JL
    parts = 20,
}
Y.LIM = LIM
local KEY_PREFIX = "0000-00-03:"

local function enabled() return ns.Get("chars.sync") ~= false end
local function low(name) return name:lower() end

-- Whether an exchange may begin now: not in a fight, an instance or the lockdown.
local function calm()
    if not enabled() or not ns.CommReady() or ns.CommHeld() then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    return not (type(IsInInstance) == "function" and ns.Plain((IsInInstance())) == true)
end

local function tell() ns.Fire("CHAR_LINKS") end

-- The sender as the roster spells it, once it is a member of the own guild: fn(name).
local function member(sender, chan, fn)
    if chan ~= "WHISPER" or not enabled() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok) if ok then fn(name) end end)
end

---------------------------------------------------------------------------
-- The pairing
---------------------------------------------------------------------------
local asking          -- { name, token, code, at }: the own open request
local requests = {}   -- { { name, token, id, code, at } }: others' open requests, the oldest first
local askedAt = {}    -- [name] = GetTime() of the last JA to it: the other side takes one per LIM.askGap
local crossed         -- { name, token, taken, at }: the own request that was open when its name's was accepted here

-- The four digits both sides show.
local function codeOf(token) return ("%04d"):format(tonumber(ns.Checksum(token):sub(1, 6), 16) % 10000) end

local function tidy()
    local t = GetTime()
    if asking and t - asking.at >= LIM.ask then asking = nil end
    for i = #requests, 1, -1 do
        if t - requests[i].at >= LIM.ask then table.remove(requests, i) end
    end
end
-- The request and the questions of name are settled: the two are paired.
local function settled(name)
    if asking and asking.name == name then asking = nil end
    for i = #requests, 1, -1 do if requests[i].name == name then table.remove(requests, i) end end
end
-- "Warte auf ..." and the rows go from the page when their time is over.
local function tellLater() C_Timer.After(LIM.ask + 1, tell) end
function Y.Asking() tidy() return asking end
function Y.Requests() tidy() return requests end

-- Asks the account that plays name now for a pairing. Returns true, or nil and the reason.
function Y.Ask(name)
    if not enabled() then return nil, L["Der automatische Abgleich ist in den Einstellungen aus."] end
    if not ns.CommReady() or not ns.CommPacking() then return nil, L["Addon-Nachrichten sind nicht verfügbar."] end
    name = ns.FullName(tostring(name or ""):match("^%s*(.-)%s*$"))
    if not name then return nil, L["Gib den Namen des Charakters ein, der auf dem anderen Account online ist."] end
    if not ns.InGuild() then return nil, L["Dafür müssen beide Charaktere in derselben Gilde sein. Nimm sonst den Code."] end
    local m, why = ns.GuildMember(name)
    if why == "unknown" then return nil, L["Die Gildenliste ist gerade nicht lesbar. Versuch es gleich noch einmal."] end
    if not m then return nil, L["%s ist nicht in deiner Gilde. Nimm sonst den Code."]:format(name) end
    if m.name == C.Me() then return nil, L["Das bist du selbst. Gib den Charakter des anderen Accounts ein."] end
    if not m.online then return nil, L["%s ist nicht online."]:format(m.name) end
    tidy()
    local since = askedAt[m.name] and GetTime() - askedAt[m.name]
    if since and since < LIM.askGap then
        if asking and asking.name == m.name then return true end
        return nil, L["Einen Moment: in %d Sekunden kannst du %s wieder fragen."]:format(math.ceil(LIM.askGap - since), m.name)
    end
    -- asked again while the request is open: the same one, so both keep showing one number
    local token = asking and asking.name == m.name and asking.token or K.Hex(8)
    local ok, err = ns.CommSend("JA", { token, K.Id() }, "WHISPER", m.name, { key = "JA" })
    if not ok then return nil, err end
    askedAt[m.name] = GetTime()
    asking = { name = m.name, token = token, code = codeOf(token), at = GetTime() }
    tell()
    tellLater()
    return true
end

ns.CommOn("JA", function(sender, f, chan)
    member(sender, chan, function(name)
        tidy()
        for i = #requests, 1, -1 do if requests[i].name == name then table.remove(requests, i) end end
        if #requests >= LIM.requests then return end
        requests[#requests + 1] = { name = name, token = f[1], id = f[2], code = codeOf(f[1]), at = GetTime() }
        ns.msg(L["%s möchte seinen Account mit deinem koppeln (Zahl %s). Nur wenn das dein eigener Account ist: annehmen unter Charaktere > Accounts."]:format(name, requests[#requests].code))
        tell()
        tellLater()
    end)
end)

local function take(req)
    for i, r in ipairs(requests) do
        if r == req then table.remove(requests, i) return true end
    end
    return false
end

local greet
-- Answers a request (an entry of Y.Requests): the two accounts are paired. Returns true, or nil and the reason.
function Y.Accept(req)
    tidy()
    if not take(req) then return nil, L["Die Anfrage ist abgelaufen. Stell sie auf dem anderen Account noch einmal."] end
    -- the same mark on both: a copied SavedVariables folder
    if req.id == K.Id() then K.NewId() end
    local before = K.Get(req.id)
    local oldKey = before and before.key
    local half = K.Hex(8)
    local a, why = K.Pair(req.id, req.token .. half)
    if not a then tell() return nil, why end
    local ok, err = ns.CommSend("JO", { req.token, "Y", K.Id(), half }, "WHISPER", req.name)
    if not ok then
        -- as it was: the pairing there was, or nothing
        if oldKey then K.Pair(req.id, oldKey) elseif before then K.Unpair(req.id) else K.Remove(req.id) end
        return nil, err
    end
    crossed = asking and asking.name == req.name and { name = req.name, token = asking.token, taken = req.token, at = GetTime() } or nil
    settled(req.name)
    Y.Live(req.id, req.name)
    tell()
    return true
end
function Y.Decline(req)
    if not take(req) then return end
    ns.CommSend("JO", { req.token, "N" }, "WHISPER", req.name)
    tell()
end

ns.CommOn("JO", function(sender, f, chan)
    member(sender, chan, function(name)
        tidy()
        local token = f[1]
        if asking and asking.name == name and asking.token == token then
            asking = nil
        elseif crossed and crossed.name == name and crossed.token == token and f[2] == "Y" and GetTime() - crossed.at < LIM.ask then
            -- both asked and both accepted before either answer came: the lower token's key counts on both sides
            local taken = crossed.taken
            crossed = nil
            if token > taken then return end
        else
            return
        end
        if f[2] == "N" then
            ns.msg(L["%s hat die Kopplung abgelehnt."]:format(name))
            return tell()
        end
        local a, why = K.Pair(f[3], token .. f[4])
        if not a then
            ns.msg(why or L["Kopplung fehlgeschlagen."])
            return tell()
        end
        settled(name)
        ns.msg(L["Mit %s gekoppelt. Die Charaktere kommen gleich."]:format(name))
        Y.Live(f[3], name)
        greet(f[3], "Q")
    end)
end)

---------------------------------------------------------------------------
-- Who is online
---------------------------------------------------------------------------
local live = {}   -- [account id] = { name, at = GetTime() } of the character that last proved its key this session
local sent = {}   -- [account id] = { to, sig, at = GetTime() of the last list, heard = it answered or wrote first }

function Y.Live(id, name) live[id] = { name = name, at = GetTime() } end

-- The character of a paired account that is online now, nil for none: the one that wrote with the key, else a known one of
-- the roster whose GUID is the known one (another player may have got a freed name, and the key goes with the list).
local function partner(id)
    local a = K.Get(id)
    if not a or not a.key then return nil end
    local l = live[id]
    if l then
        -- it just wrote: the roster may not know yet that it is online
        if GetTime() - l.at < LIM.fresh then return l.name end
        local m = ns.GuildMember(l.name)
        if m and m.online then return m.name end
    end
    local me = C.Me()
    for _, m in ipairs(ns.GuildRoster() or {}) do
        local rec = m.online and m.name ~= me and a.list[m.name]
        if rec and rec.guid and rec.guid == m.guid then return m.name end
    end
    return nil
end
Y.Partner = partner

---------------------------------------------------------------------------
-- The own list: JL
---------------------------------------------------------------------------
local function signature(own)
    local parts = {}
    for i, x in ipairs(own) do parts[i] = x.name .. ":" .. x.h end
    return table.concat(parts, ",")
end

-- The entries in pieces of LIM.entry bytes; "-" for none.
local function pieces(own)
    local out, at, size = {}, {}, 0
    for _, x in ipairs(own) do
        local s = x.name .. ":" .. x.h
        if size > 0 and (size + #s + 1 > LIM.entry or #at >= 20) then
            out[#out + 1] = table.concat(at, ",")
            at, size = {}, 0
        end
        at[#at + 1] = s
        size = size + #s + 1
    end
    out[#out + 1] = #at > 0 and table.concat(at, ",") or "-"
    return out
end

-- Sends the own list to the account's character that is online. flag "Q": with a question for theirs.
greet = function(id, flag)
    local a, to = K.Get(id), partner(id)
    if not a or not a.key or not to then return false end
    local own = K.Own()
    local list = pieces(own)
    if #list > LIM.parts then return false end
    local set = K.Hex(4)
    for i, text in ipairs(list) do
        ns.CommSend("JL", { a.key, flag, set, tostring(i), tostring(#list), text }, "WHISPER", to)
    end
    local s = sent[id]
    sent[id] = { to = to, sig = signature(own), at = GetTime(), heard = s and s.to == to and s.heard or nil }
    return true
end

---------------------------------------------------------------------------
-- Asking for characters: one at a time over all accounts
---------------------------------------------------------------------------
local want = {}     -- { { id, name, h, tries } }
local open          -- { id, name, h, tries, rid, to }
local started = {}  -- [account id] = its first whole state comes in: a chat line at the end

local function finish(id)
    for _, w in ipairs(want) do if w.id == id then return end end
    if open and open.id == id then return end
    if started[id] then
        started[id] = nil
        local a = K.Get(id)
        local n = 0
        for _ in pairs(a and a.list or {}) do n = n + 1 end
        if a and n > 0 then
            ns.msg(n == 1 and L["%s: 1 Charakter übernommen."]:format(a.label) or L["%s: %d Charaktere übernommen."]:format(a.label, n))
        end
    end
end

local function nextOne()
    if open or not calm() then return end
    -- the first wish of an account that is online; the others wait for theirs
    local at = {}
    for k, w in ipairs(want) do
        local a = K.Get(w.id)
        if at[w.id] == nil then at[w.id] = a and a.key and partner(w.id) or false end
        local to = at[w.id]
        if to then
            local o = { id = w.id, name = w.name, h = w.h, tries = w.tries, rid = K.Hex(4), to = to }
            if not ns.CommSend("JW", { a.key, o.rid, o.name }, "WHISPER", to) then return end
            table.remove(want, k)
            open = o
            C_Timer.After(LIM.wait, function() Y.Lost(o) end)
            return
        end
    end
end

-- The open question o got no answer: again at the end of the line, LIM.tries times in all.
function Y.Lost(o)
    if not o or open ~= o then return end
    open = nil
    if o.tries < LIM.tries then want[#want + 1] = { id = o.id, name = o.name, h = o.h, tries = o.tries + 1 } end
    nextOne()
    finish(o.id)
end
ns.Listen("COMM_BLOB_LOST", function(sender, art, key)
    if art == "JC" and open and key == KEY_PREFIX .. tonumber(open.rid, 16) and ns.TrustName(sender) == open.to then Y.Lost(open) end
end)

local coming = {}   -- [account id] = { set, n, got, parts }

local function takeList(id, entries)
    local a = K.Get(id)
    if not a then return end
    if not a.at then started[id] = true end
    local keep = {}
    -- an older list's wishes are out of date
    for i = #want, 1, -1 do if want[i].id == id then table.remove(want, i) end end
    for _, e in ipairs(entries) do
        local name, h = e:match("^(.+):(%x+)$")
        keep[name] = true
        local rec = a.list[name]
        if not (rec and rec.h == h) and not (open and open.id == id and open.name == name) then
            want[#want + 1] = { id = id, name = name, h = h, tries = 1 }
        end
    end
    -- a character that is gone there meanwhile: its late answer brings it back no more
    if open and open.id == id and not keep[open.name] then open = nil end
    K.Complete(id, keep, nil, "sync")
    nextOne()
    finish(id)
end

local toldOver = {}   -- [lower name] = GetTime(): JX at most every ten minutes

ns.CommOn("JL", function(sender, f, chan)
    member(sender, chan, function(name)
        local id = K.ByKey(f[1])
        if not id then
            -- paired there, not here (lost SavedVariables, removed while the other was offline)
            local t = toldOver[low(name)]
            if not t or GetTime() - t >= 600 then
                toldOver[low(name)] = GetTime()
                ns.CommSend("JX", { f[1] }, "WHISPER", name)
            end
            return
        end
        Y.Live(id, name)
        local n, i = tonumber(f[5]), tonumber(f[4])
        local c = coming[id]
        if not c or c.set ~= f[3] or c.n ~= n then
            c = { set = f[3], n = n, got = 0, parts = {} }
            coming[id] = c
        end
        if not c.parts[i] then
            c.parts[i] = f[6]
            c.got = c.got + 1
        end
        if c.got < n then return end
        coming[id] = nil
        local entries = {}
        for k = 1, n do
            if c.parts[k] ~= "-" then
                for e in c.parts[k]:gmatch("[^,]+") do entries[#entries + 1] = e end
            end
        end
        local s = sent[id] or {}
        s.heard = true
        s.to = name
        sent[id] = s
        if f[2] == "Q" then greet(id, "A") end
        takeList(id, entries)
    end)
end)

ns.CommOnBlob("JC", function(sender, tbl, chan, key)
    local o = open
    if chan ~= "WHISPER" or not o or key ~= KEY_PREFIX .. tonumber(o.rid, 16) or ns.TrustName(sender) ~= o.to then return end
    open = nil
    if tbl.v == 1 and tbl.n == o.name and type(tbl.c) == "table" then
        -- the checksum of the question when the state changed since: the next list brings the new one
        tbl.c.h = tbl.h
        K.Put(o.id, o.name, tbl.c, false, true)
    end
    nextOne()
    finish(o.id)
end)

---------------------------------------------------------------------------
-- Giving characters
---------------------------------------------------------------------------
local served = {}   -- [account id] = { GetTime(), ... }

ns.CommOn("JW", function(sender, f, chan)
    member(sender, chan, function(name)
        local id = K.ByKey(f[1])
        if not id then return end
        Y.Live(id, name)
        local t, keep = GetTime(), {}
        for _, at in ipairs(served[id] or {}) do if t - at < LIM.window then keep[#keep + 1] = at end end
        served[id] = keep
        if #keep >= LIM.served then return end
        for _, x in ipairs(K.Own()) do
            if x.name == f[3] then
                keep[#keep + 1] = t
                local c = {}
                for k, v in pairs(x.c) do c[k] = v end
                -- too big for one message: without the mail, then without the bank
                for _, drop in ipairs({ false, "mail", "bank" }) do
                    if drop then c[drop], c[drop .. "At"] = nil, nil end
                    if ns.CommSendBlob("JC", KEY_PREFIX .. tonumber(f[2], 16), { v = 1, n = x.name, c = c, h = x.h }, "WHISPER", name, { ttl = 80 }) then return end
                end
                return
            end
        end
    end)
end)

---------------------------------------------------------------------------
-- The end of a pairing
---------------------------------------------------------------------------
local function forget(id)
    live[id], sent[id], coming[id], served[id], started[id] = nil, nil, nil, nil, nil
    for i = #want, 1, -1 do if want[i].id == id then table.remove(want, i) end end
    if open and open.id == id then open = nil end
end

-- Ends the pairing on both sides (the other hears it now, or when it greets again); the characters stay.
function Y.End(id)
    local a = K.Get(id)
    if not a or not a.key then return end
    local to = partner(id)
    if to then ns.CommSend("JX", { a.key }, "WHISPER", to) end
    forget(id)
    K.Unpair(id)
    nextOne()
end
function Y.Remove(id)
    Y.End(id)
    K.Remove(id)
end

ns.CommOn("JX", function(sender, f, chan)
    member(sender, chan, function()
        local id, a = K.ByKey(f[1])
        if not id then return end
        forget(id)
        K.Unpair(id)
        ns.msg(L["%s ist nicht mehr gekoppelt. Der letzte Stand bleibt; unter Charaktere > Accounts kannst du neu koppeln."]:format(a.label))
        nextOne()
    end)
end)

---------------------------------------------------------------------------
-- The clock
---------------------------------------------------------------------------
local function anyPaired()
    for _, a in ipairs(K.Accounts()) do if a.paired then return true end end
    return false
end

-- One look at every paired account. now: at once, whatever the times (the menu's "Jetzt abgleichen"). Returns whether a
-- list went.
function Y.Step(now)
    if not calm() then return false end
    local any, sig = false, nil
    for _, a in ipairs(K.Accounts()) do
        local to = a.paired and partner(a.id)
        if to then
            local s, t = sent[a.id], GetTime()
            if now or not s or s.to ~= to or not s.sig or (not s.heard and t - s.at >= LIM.greet) then
                any = greet(a.id, "Q") or any
            elseif s.heard and t - s.at >= LIM.again then
                sig = sig or signature(K.Own())
                if sig ~= s.sig then any = greet(a.id, "A") or any end
            end
        end
    end
    nextOne()
    return any
end

local ticking = false
local function start()
    if ticking then return end
    ticking = true
    C_Timer.After(LIM.first[1] + math.random() * (LIM.first[2] - LIM.first[1]), function()
        C_Timer.NewTicker(LIM.step, ns.Perf.Wrap("Ticker Charaktere", function()
            if anyPaired() then Y.Step() end
        end))
        if anyPaired() then Y.Step() end
    end)
end
ns.OnEvent("PLAYER_ENTERING_WORLD", start)
end)
