-- Chat: one queue for everything Amisia writes into the chat. Lines go out at once while the byte bucket holds
-- enough and the chat is open, else they wait. During the chat lockdown of a boss fight (Forever) nothing is sent
-- (the client gives no sign whether a line got through); the queue is released when it ends. Incoming "!word"
-- commands from raiders without the addon go to registered handlers.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local BURST = 2000        -- bytes that may go out at once
local REFILL = 800        -- bytes per second after that
local MAX_QUEUE = 40      -- waiting lines; more are refused
local MAX_BYTES = 255     -- the client's limit for one chat line
local LINE_BYTES = 250    -- what ns.ChatLines puts on one line
local TICK = 0.25         -- queue ticker while lines wait
local LOCK_POLL = 2       -- seconds between lockdown checks while held, in case the event is missing
local DEFAULT_TTL = 600

local queue = {}          -- { text, chan, target, expires, key }
local tokens, refilledAt = BURST, nil
local ticker
local held, lockCheckedAt = false, 0
local warnedFull, warnedError = nil, nil

local function now() return GetTime() end

local function refill()
    local t = now()
    if refilledAt then
        tokens = math.min(BURST, tokens + (t - refilledAt) * REFILL)
    end
    refilledAt = t
end

-- Whether the client holds addon chat messages back (boss fight on Forever); false without the query (older client).
function ns.ChatLocked()
    local info = _G.C_ChatInfo
    local fn = type(info) == "table" and info.InChatMessagingLockdown
    if type(fn) ~= "function" then return false end
    local ok, locked = pcall(fn)
    return (ok and locked) and true or false
end

-- Whether the client's addon restriction of kind (Enum.AddOnRestrictionType: 0 combat, 1 encounter, 5 chat) is on; false without the query.
function ns.AddOnRestricted(kind)
    local api = _G.C_RestrictedActions
    local fn = type(api) == "table" and api.IsAddOnRestrictionActive
    if type(fn) ~= "function" then return false end
    local ok, on = pcall(fn, kind)
    return ok and ns.Plain(on) == true
end

function ns.ChatQueueSize() return #queue end

-- One own chat message at most once a minute per kind.
local function warnOnce(kind, text)
    local t = time()
    if kind == "full" then
        if warnedFull and t - warnedFull < 60 then return end
        warnedFull = t
    else
        if warnedError and t - warnedError < 60 then return end
        warnedError = t
    end
    ns.msg(text)
end

-- The channel a line can really go to (raid warning needs leader/assistant, raid a raid, party a group); nil when nobody to talk to.
local function resolveChannel(chan)
    if chan == "WHISPER" then return chan end
    -- the guild chat only from a click of the player (the guild order's line, F-231)
    if chan == "GUILD" then return ns.InGuild() and chan or nil end
    if chan == "RAID_WARNING" and not (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then chan = "RAID" end
    if (chan == "RAID" or chan == "RAID_WARNING") and not IsInRaid() then chan = "PARTY" end
    if not IsInGroup() then return nil end
    return chan
end

-- Byte ranges of the links in a text, so a cut never lands inside one.
local function linkRanges(text)
    local out, pos = {}, 1
    while true do
        local s = text:find("|H", pos, true)
        if not s then break end
        local cs = s
        if s >= 11 and text:sub(s - 10, s - 9) == "|c" then cs = s - 10 end
        local close = text:find("|h", s + 2, true)
        local e = close and text:find("|h", close + 2, true)
        if not e then
            out[#out + 1] = { cs, #text }
            break
        end
        e = e + 1
        if text:sub(e + 1, e + 2) == "|r" then e = e + 2 end
        out[#out + 1] = { cs, e }
        pos = e + 1
    end
    return out
end

-- Cuts a line over 255 bytes at the last space that lies outside every link.
local function fit(text)
    if #text <= MAX_BYTES then return text end
    local ranges = linkRanges(text)
    local function inLink(i)
        for _, r in ipairs(ranges) do
            if i >= r[1] and i <= r[2] then return r end
        end
        return nil
    end
    local cut
    for i = MAX_BYTES + 1, 2, -1 do
        if text:sub(i, i) == " " and not inLink(i) then cut = i - 1 break end
    end
    if not cut then
        local r = inLink(MAX_BYTES + 1)
        cut = r and (r[1] - 1) or MAX_BYTES
    end
    local out = text:sub(1, cut):gsub("%s+$", "")
    return out
end

local function send(e)
    local chan = resolveChannel(e.chan)
    if not chan then return false end
    -- C_ChatInfo.SendChatMessage (the global is a deprecated alias); TBC Anniversary and Era (D-57) know only the global, read with rawget
    local info = _G.C_ChatInfo
    local fn = type(info) == "table" and info.SendChatMessage
    if type(fn) ~= "function" then fn = rawget(_G, "SendChatMessage") end
    if type(fn) ~= "function" then return false end
    local ok = pcall(fn, e.text, chan, nil, chan == "WHISPER" and e.target or nil)
    if not ok then
        warnOnce("error", L["Chat-Zeile konnte nicht gesendet werden."])
        return false
    end
    tokens = tokens - #e.text
    return true
end

local pump

local function startTicker()
    if ticker then return end
    ticker = C_Timer.NewTicker(TICK, ns.Perf.Wrap("Ticker Chat", function() pump(false) end))
end

local function stopTicker()
    if ticker then ticker:Cancel(); ticker = nil end
end

-- Sends what the bucket allows. force: check the lockdown now (event), not only every 2 s.
pump = function(force)
    local t = now()
    local keep = {}
    for _, e in ipairs(queue) do
        if e.expires > t then keep[#keep + 1] = e end
    end
    queue = keep
    if held and not force and t - lockCheckedAt < LOCK_POLL then return end
    lockCheckedAt = t
    held = ns.ChatLocked()
    if not held then
        refill()
        while queue[1] and tokens >= #queue[1].text do
            send(table.remove(queue, 1))
        end
    end
    if #queue == 0 then stopTicker() end
end

-- Says a line in chan ("RAID", "RAID_WARNING", "PARTY", "GUILD", "WHISPER" with target). opts.ttl: seconds a waiting line stays valid (default 600);
-- opts.key: a waiting line with the same key is replaced. Returns "sent", "queued", or nil and the reason.
function ns.Say(text, chan, target, opts)
    if type(text) ~= "string" or text == "" then return nil, L["Kein Text."] end
    if chan == "WHISPER" and (type(target) ~= "string" or target == "") then return nil, L["Kein Empfänger."] end
    if not resolveChannel(chan) then return nil, L["Keine Gruppe."] end
    opts = opts or {}
    local e = { text = fit(text), chan = chan, target = target, key = opts.key,
                expires = now() + (tonumber(opts.ttl) or DEFAULT_TTL) }
    if #queue == 0 then
        lockCheckedAt = now()
        held = ns.ChatLocked()
        if not held then
            refill()
            if tokens >= #e.text then
                if send(e) then return "sent" end
                return nil, L["Senden fehlgeschlagen."]
            end
        end
    end
    if e.key then
        for i, q in ipairs(queue) do
            if q.key == e.key then
                queue[i] = e
                startTicker()
                return "queued"
            end
        end
    end
    if #queue >= MAX_QUEUE then
        warnOnce("full", L["Chat-Warteschlange voll, Zeilen verworfen."])
        return nil, L["Warteschlange voll."]
    end
    queue[#queue + 1] = e
    startTicker()
    return "queued"
end

-- Splits parts onto lines of at most 250 bytes: head starts the first line, parts joined with sep (default ", "), never split (a link stays whole).
function ns.ChatLines(head, parts, sep)
    head, sep = head or "", sep or ", "
    local lines, cur, fresh = {}, head, true
    for _, p in ipairs(parts or {}) do
        p = tostring(p)
        local add = fresh and p or (sep .. p)
        if not fresh and #cur + #add > LINE_BYTES then
            lines[#lines + 1] = cur
            cur, add = "", p
        end
        cur = cur .. add
        fresh = false
    end
    lines[#lines + 1] = cur
    return lines
end

-- The restriction changed: read the state after the dispatch (it is not final during it).
ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
    C_Timer.After(0, function()
        if #queue > 0 then pump(true) else held = ns.ChatLocked() end
    end)
end)

-- The client's message templates (ERR_*_S): read system messages in any client language
-- A message template ("Spieler '%s' ist nicht auffindbar.") as a Lua pattern capturing each %s (and %d), or nil when missing or secret.
function ns.TemplatePattern(t)
    t = ns.Plain(t)
    if type(t) ~= "string" or t == "" then return nil end
    local p = t:gsub("%%%d+%$([sd])", "%%%1")
    p = p:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    p = p:gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
    return "^" .. p .. "$"
end

-- The name a system message captured: a player link, its brackets and colour codes away.
function ns.TemplateName(s)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H[^|]*|h", ""):gsub("|h", "")
    s = s:gsub("[%[%]]", "")
    return ns.FullName(s)
end

-- Incoming "!word" commands
local commands = {}   -- lower-case word -> fn(sender, rest, chan, who)

-- fn gets the sender as the client gives it (answer to that), the rest of the line, "WHISPER"/"RAID"/"PARTY"/"GUILD", and who: the sender's name in the group or guild, else without the own realm (match and store under that).
function ns.RegisterChatCommand(word, fn)
    commands[word:lower()] = fn
end

local function onCommand(chan, text, sender)
    -- a secret text or sender (lockdown) is skipped; it cannot be answered later either
    text, sender = ns.Plain(text), ns.Plain(sender)
    if type(text) ~= "string" or type(sender) ~= "string" or sender == "" then return end
    local word, rest = text:match("^!(%a+)%s*(.-)%s*$")
    if not word then return end
    local fn = commands[word:lower()]
    if not fn then return end
    local who = ns.TrustName(sender) or ns.StripOwnRealm(sender)
        or ns.FullName(sender)
    if not who then return end
    -- the own echo: exactly the own full name (as Comm.lua's isSelf), never a first name alone (a guildmate sharing it would be ignored)
    local me = ns.UnitFullName("player")
    if me and who:lower() == me:lower() then return end
    local ok, err = pcall(fn, sender, rest, chan, who)
    if not ok then ns.ReportError(err) end
end

for event, chan in pairs({ CHAT_MSG_WHISPER = "WHISPER", CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID",
                           CHAT_MSG_PARTY = "PARTY", CHAT_MSG_PARTY_LEADER = "PARTY", CHAT_MSG_GUILD = "GUILD" }) do
    ns.OnEvent(event, function(text, sender) onCommand(chan, text, sender) end)
end

-- Answer limits for "!word" commands
local GATE_GAP = 15       -- seconds between two answers to one sender
local GATE_PER_MIN = 20   -- answers a minute per command word
local gates = {}          -- word -> { last = { key -> GetTime() }, times = { GetTime() }, warned }

-- Whether an answer to key (a sender) for word may go out: one per key every 15 s, 20 a minute per word, else quiet; the first minute-limit refusal is noted once a minute in own chat. A true answer counts as sent.
function ns.ReplyGate(word, key)
    word = tostring(word or "?")
    key = tostring(key or ""):lower()
    local g = gates[word]
    if not g then
        g = { last = {}, times = {} }
        gates[word] = g
    end
    local t = GetTime()
    if g.last[key] and t - g.last[key] < GATE_GAP then return false end
    local keep = {}
    for _, at in ipairs(g.times) do
        if t - at < 60 then keep[#keep + 1] = at end
    end
    g.times = keep
    if #keep >= GATE_PER_MIN then
        if not g.warned or t - g.warned >= 60 then
            g.warned = t
            ns.msg(L["Viele !%s-Anfragen: weitere bleiben bis zu einer Minute unbeantwortet."]:format(word))
        end
        return false
    end
    for k, at in pairs(g.last) do
        if t - at >= GATE_GAP then g.last[k] = nil end
    end
    g.last[key] = t
    keep[#keep + 1] = t
    return true
end
end)
