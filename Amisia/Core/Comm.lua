-- Comm: the addon message layer between Amisia clients. Two prefixes (control, data), an envelope with the protocol
-- number, packing through the client's encoding functions, chunking and reassembly, a send queue with its own
-- throttle per prefix that waits in the chat lockdown and reads every send result, no sending in battlegrounds,
-- receive limits per sender.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

ns.SYNC_PROTO = 1        -- protocol of this client
ns.SYNC_MIN_PROTO = 1    -- the oldest protocol this client still reads

local PREFIX_CTRL, PREFIX_DATA = "Amisia", "AmisiaD"
local MAX_TEXT = 250     -- bytes of one message (the client takes 255)
ns.COMM_MAX_TEXT = MAX_TEXT
local CHUNK = 200        -- Base64 characters per data part
local MAX_PARTS, MAX_PARTS_OP, MAX_PARTS_DK = 60, 8, 20
local MAX_UNPACKED = 65536

local MSG_BURST, MSG_REFILL = 10, 1        -- messages per prefix at once, then per second
local BYTE_BURST, BYTE_REFILL = 1000, 500  -- bytes of both prefixes at once, then per second
local CTRL_RESERVE = 260                   -- bytes a data part leaves for a waiting control message
local MAX_QUEUE = 200
local TICK = 0.25
local LOCK_POLL = 2
local DEFAULT_TTL = 60
local LOW_TTL = 120        -- entries of lowest priority (opts.low) fall after this unless told otherwise
local MAX_TRIES = 5

local SET_TTL = 30          -- seconds a part set waits for its next part
local SETS_PER_SENDER = 3
local DONE_KEEP = 60        -- seconds a finished set is remembered (late doubles start nothing)
local RECV_WINDOW, RECV_MAX = 10, 40
local BYTE_WINDOW, BYTE_MAX = 60, 32768   -- above what a sender's own allowance lets out in a minute (BYTE_BURST + 60 * BYTE_REFILL)
local IGNORE_FOR = 60
local OPEN_PARTS, OPEN_BYTES = 90, 18000   -- parts and Base64 bytes of the open sets of one sender
local OUTSIDER_FOR = 60     -- seconds the data parts of a sender outside the guild are dropped unread
local BIG_FOR = 600         -- seconds nothing packed is read of a sender whose data unpacked to too much
-- seconds between two handled messages per sender; apart: a new keeper's gathering (RQ "G"), a guild queue state with
-- a popped/joined/declined battleground (QWP, F-227), a guild bank pull by whisper (BQL, F-238)
local KIND_GAP = { UH = 3, UN = 60, VQ = 300, RQ = 20, RQG = 20, UQ = 5, NW = 10, DV = 60, CV = 60, LV = 8, LQ = 15, SV = 8, KV = 8, KQ = 15, PV = 60, PVW = 60, PQ = 60, PH = 300, GQ = 30, MQ = 30, WS = 1, AQ = 30, XQ = 10, XA = 10, IQ = 300, RO = 30, RX = 10, QR = 10, NV = 8, AC = 300, PC = 60, PB = 300, OQ = 300, EA = 10, EQ = 300, TQ = 30, QW = 10, QWP = 1, BQ = 10, BQL = 10, ZQ = 60, AR = 10, GW = 5, JA = 30, JO = 2, JX = 10 }
-- the same per first field: a drop question per week, a drop request per bucket; a source question per kind, a source
-- request per kind and bucket; a roll window answer and bags-full note per round; a raid sign-up per night; raid IDs
-- per character; a soft-reserve question per list; a feedback answer per report id; group quest state per dungeon; a
-- raid note question per note; a guild order's state per order id and revision; a departure time per route (F-267)
local KEYED_GAP = { DQ = 60, DR = 60, CQ = 60, CR = 60, WA = 2, WF = 10, AN = 10, IV = 60, SQ = 5, FA = 5, QS = 3, NQ = 5, EJ = 5, OA = 2, OR = 2, OT = 3, OX = 5, ZA = 60 }
local KEYED_MAX = 64        -- keyed gaps remembered per sender before the old ones are cleared
-- the longest keyed gap: an older mark holds nothing back, so a full list drops it
local KEYED_GAP_MAX = 0
for _, gap in pairs(KEYED_GAP) do KEYED_GAP_MAX = math.max(KEYED_GAP_MAX, gap) end

-- PARTY only in an own home party (D-97 routes and points, D-110 group quest state, D-138 group note)
local CHANNELS = { RAID = true, PARTY = true, GUILD = true, WHISPER = true }
local BLOB_ARTS = { SP = true, SO = true, OP = true, DK = true, CK = true, LC = true, PK = true, KS = true, SR = true, RN = true, AG = true, JC = true, UK = true, HO = true, KB = true, KG = true }
-- parts a blob of an art may have (default MAX_PARTS)
local ART_PARTS = { OP = MAX_PARTS_OP, DK = MAX_PARTS_DK, CK = MAX_PARTS_DK, LC = 40, PK = MAX_PARTS_DK, KS = MAX_PARTS_DK, SR = 30, RN = 30, AG = 6, UK = MAX_PARTS_DK, HO = 40, KB = 40, KG = 40 }

local available = false
local stats = { sent = 0, failed = 0, dropped = 0, expired = 0, bad = 0, limited = 0, throttled = 0, received = 0 }

local function now() return GetTime() end

local report = ns.ReportError

-- Debug lines (sync.debug): grey, at most 20 a minute
local debugTimes = {}
local function debugLine(text, always)
    if not ns.Get("sync.debug") then return end
    local t = now()
    if not always then
        local keep = {}
        for _, at in ipairs(debugTimes) do
            if t - at < 60 then keep[#keep + 1] = at end
        end
        debugTimes = keep
        if #keep >= 20 then return end
        keep[#keep + 1] = t
    end
    DEFAULT_CHAT_FRAME:AddMessage("|cff999999Amisia Sync: " .. tostring(text):gsub("|", "||") .. "|r")
end

local noted = {}   -- reason -> time of the last debug note, once a minute
local function noteOnce(reason, text)
    local t = now()
    if noted[reason] and t - noted[reason] < 60 then return end
    noted[reason] = t
    debugLine(text)
end

-- A message as one debug line: kind and fields with spaces, a data part without its payload.
local function describe(kind, fields)
    if kind == "BL" then
        return ("BL %s %s %s %s/%s"):format(fields[1] or "?", fields[2] or "?", fields[3] or "?", fields[4] or "?", fields[5] or "?")
    end
    return kind .. (fields[1] and (" " .. table.concat(fields, " ")) or "")
end

-- Prefixes
-- What the client answered to each registration (the self-test shows it): the result, or the error text of a raising call.
local prefixResults = {}

do
    local info = _G.C_ChatInfo
    local register = type(info) == "table" and info.RegisterAddonMessagePrefix
    if type(register) == "function" and type(info.SendAddonMessage) == "function" then
        available = true
        for _, prefix in ipairs({ PREFIX_CTRL, PREFIX_DATA }) do
            local ok, result = pcall(register, prefix)
            prefixResults[#prefixResults + 1] = { prefix = prefix, ok = ok, result = result }
            if not ok or (result ~= 0 and result ~= 1 and result ~= true) then available = false end
        end
        if not available then
            ns.msg(L["Addon-Nachrichten sind nicht verfügbar (Präfix nicht angemeldet). Sync und Versionsprüfung sind aus."])
        end
    end
end

-- Whether the message layer works at all (prefixes registered, the send function there).
function ns.CommAvailable() return available end

-- The prefixes and what their registration returned: { { prefix, ok, result } }; empty when the
-- client has no registration function.
function ns.CommPrefixResults()
    local out = {}
    for i, r in ipairs(prefixResults) do out[i] = { prefix = r.prefix, ok = r.ok, result = r.result } end
    return out
end

-- The layer works. Every feature checks its own switch too; sync.enabled stops only the raid state sync (ns.RaidSyncReady, D-165).
function ns.CommReady() return available end

-- The layer works and the raid state sync (awards, plus-one, bench, boss kills) is switched on.
function ns.RaidSyncReady() return available and ns.Get("sync.enabled") ~= false end

-- Whether the client can pack tables (C_EncodingUtil with the six functions).
function ns.CommPacking()
    local api = _G.C_EncodingUtil
    if type(api) ~= "table" then return false end
    for _, f in ipairs({ "SerializeCBOR", "DeserializeCBOR", "CompressString", "DecompressString", "EncodeBase64", "DecodeBase64" }) do
        if type(api[f]) ~= "function" then return false end
    end
    return true
end

function ns.CommStats()
    local out = {}
    for k, v in pairs(stats) do out[k] = v end
    return out
end

-- Packing
local function deflate()
    local e = _G.Enum and Enum.CompressionMethod
    return e and e.Deflate or 0
end

-- A table as Base64 text (CBOR, Deflate, Base64), or nil and the reason.
function ns.CommPack(tbl)
    if not ns.CommPacking() then return nil, L["Packen ist auf diesem Client nicht möglich."] end
    if type(tbl) ~= "table" then return nil, L["Keine Daten."] end
    local api = C_EncodingUtil
    local ok, out = pcall(function()
        local raw = api.SerializeCBOR(tbl)
        local packed = type(raw) == "string" and api.CompressString(raw, deflate()) or nil
        return type(packed) == "string" and api.EncodeBase64(packed) or nil
    end)
    if not ok then report(out) return nil, L["Packen fehlgeschlagen."] end
    if type(out) ~= "string" or out == "" then return nil, L["Packen fehlgeschlagen."] end
    return out
end

-- The table of a Base64 text, or nil (and "big" when it unpacks to more than MAX_UNPACKED). Never raises.
function ns.CommUnpack(text)
    if not ns.CommPacking() or type(text) ~= "string" or text == "" then return nil end
    local api = C_EncodingUtil
    local ok, out = pcall(function()
        local packed = api.DecodeBase64(text)
        if type(packed) ~= "string" or packed == "" then return nil end
        local raw = api.DecompressString(packed, deflate())
        if type(raw) ~= "string" or raw == "" then return nil end
        if #raw > MAX_UNPACKED then return "big" end
        return api.DeserializeCBOR(raw)
    end)
    if ok and out == "big" then return nil, "big" end
    if not ok or type(out) ~= "table" then return nil end
    return out
end

-- Text cut into pieces of 200 characters.
function ns.CommChunks(text)
    local out = {}
    for i = 1, #text, CHUNK do out[#out + 1] = text:sub(i, i + CHUNK - 1) end
    return out
end

-- Field checks of the received kinds
local function isKey(v) return type(v) == "string" and v:match("^%d%d%d%d%-%d%d%-%d%d:%d+$") ~= nil end
local function isNum(v, lo, hi)
    local n = type(v) == "string" and v:match("^%d+$") and tonumber(v) or nil
    return n ~= nil and n >= lo and n <= hi
end
local function isHex(v, len) return type(v) == "string" and #v == len and v:match("^%x+$") ~= nil end
local function isFlags(v, set) return v == "-" or (type(v) == "string" and v ~= "" and #v <= #set and not v:find("[^" .. set .. "]")) end

local function itemList(v)
    if type(v) ~= "string" or v == "" then return false end
    local n = 0
    for id in (v .. ","):gmatch("([^,]*),") do
        n = n + 1
        if n > 8 or not isNum(id, 1, 999999) then return false end
    end
    return true
end

local function answerList(v)
    if type(v) ~= "string" or v == "" then return false end
    local n = 0
    for entry in (v .. ","):gmatch("([^,]*),") do
        n = n + 1
        local id, art, gain, pct, slot = entry:match("^([^:]+):([^:]+):([^:]+):([^:]+):([^:]+)$")
        if n > 8 or not id or not isNum(id, 1, 999999) or not (art == "U" or art == "W" or art == "-")
            or not gain:match("^%-?%d+$") or not isNum(pct, 0, 999999) or not slot:match("^[%w_%-]+$") then
            return false
        end
    end
    return true
end

-- A comma list of at most max entries, each passing ok; "-" (empty) when allowEmpty.
local function commaList(v, max, ok, allowEmpty)
    if v == "-" then return allowEmpty == true end
    if type(v) ~= "string" or v == "" then return false end
    local n = 0
    for entry in (v .. ","):gmatch("([^,]*),") do
        n = n + 1
        if n > max or not ok(entry) then return false end
    end
    return true
end

-- The drop exchange (DropSync.lua): week "w:hhhh:n", bucket "day:inst:hhhh:n", a known kill as id (8 hex) and items digest (4 hex).
local function weekEntry(e)
    local w, _, n = e:match("^(%d):(%x%x%x%x):(%d+)$")
    return w ~= nil and isNum(w, 0, 3) and isNum(n, 0, 999999)
end
local function bucketEntry(e)
    local day, inst, _, n = e:match("^(%d+):(%d+):(%x%x%x%x):(%d+)$")
    return day ~= nil and isNum(day, 0, 99999) and isNum(inst, 1, 99999) and isNum(n, 1, 999999)
end
local function killEntry(e) return isHex(e, 12) end
-- DR: pairs of a bucket key and its known kills (or "*"), 12 buckets at most
local function drPairs(f)
    if #f < 2 or #f % 2 ~= 0 or #f > 24 then return false end
    for i = 1, #f, 2 do
        if not isKey(f[i]) or not (f[i + 1] == "*" or commaList(f[i + 1], 16, killEntry)) then return false end
    end
    return true
end

-- The source exchange (CollectSync.lua): kind "q:hhhh:n", bucket "bb:hhhh:n" (bb two hex, 00-3f), a known record as 4 hex.
local COLLECT_KINDS = { q = true, s = true, w = true }
local function collectKindEntry(e)
    local k, n = e:match("^([qsw]):%x%x%x%x:(%d+)$")
    return k ~= nil and isNum(n, 0, 999999)
end
local function collectBucket(b)
    return type(b) == "string" and b:match("^%x%x$") ~= nil and tonumber(b, 16) <= 63
end
local function collectBucketEntry(e)
    local b, n = e:match("^(%x%x):%x%x%x%x:(%d+)$")
    return b ~= nil and collectBucket(b) and isNum(n, 1, 999999)
end
local function hex4(e) return isHex(e, 4) end
-- a guild bank need "itemID:min:target"
local function needEntry(e)
    local id, min, target = e:match("^(%d+):(%d+):(%d+)$")
    return id ~= nil and isNum(id, 1, 9999999) and isNum(min, 0, 99999) and isNum(target, 0, 99999)
end

-- a loot rule "id:kind:value:target" (LootRules.lua): q with 2 or 3 and m with "-" to bank, de or rnd (random candidate), i with
-- item ids joined by "+" (50 at most) to bank, de or rnd, p with one item id to a player's name ("_" for the space, no digits), r (recipes) with "-" to bank, rnd or a name
local function ruleTarget(v) return v == "bank" or v == "de" or v == "rnd" end
local function ruleName(v)
    return type(v) == "string" and v ~= "" and #v <= 48 and not v:find("[%s%c,:|+%d]") and not ruleTarget(v:lower())
end
local function ruleEntry(e)
    local _, k, value, to = e:match("^(%x%x%x%x):([qmipr]):([^:]+):([^:]+)$")
    if not k then return false end
    if k == "r" then return value == "-" and (to == "bank" or to == "rnd" or ruleName(to)) end
    if k == "q" then return (value == "2" or value == "3") and ruleTarget(to) end
    if k == "m" then return value == "-" and ruleTarget(to) end
    if k == "p" then return isNum(value, 1, 9999999) and ruleName(to) end
    local n = 0
    for x in (value .. "+"):gmatch("([^+]*)%+") do
        n = n + 1
        if n > 50 or not isNum(x, 1, 9999999) then return false end
    end
    return ruleTarget(to)
end

-- the roll window (RollWindow.lua): a character's name in a field (no digits, commas, colons or bars)
local function rollName(v)
    return type(v) == "string" and v ~= "" and #v <= 48 and not v:find("[%c,:|%d]")
end
local ROUND_ART = { R = true, B = true, N = true }
local ANSWER = { P = true, N = true, G = true, B = true }
-- the result of a round: "value:kind" (value may be empty: need or greed), "T" a tie, "-" none
local function rollResult(v)
    if v == "-" or v == "T" then return true end
    local value, kind = (v or ""):match("^(%d*):(%u+)$")
    return kind ~= nil and #value <= 7 and #kind <= 5
end
local function optNum(v) return v == nil or v == "-" or isNum(v, 0, 9999999) end

-- the raid sign-up (Raid/Signup.lua): a night, a role, a class token
-- the routes (Gear/Routes.lua): a route's name or a point's label (no bar, no control character)
local function routeText(v, max) return type(v) == "string" and v ~= "" and #v <= max and not v:find("[%c|]") end

local function isNight(v) return type(v) == "string" and v:match("^%d%d%d%d%-%d%d%-%d%d$") ~= nil end
local SIGN_STATUS = { A = true, V = true, X = true }
local SIGN_ROLE = { T = true, H = true, M = true, R = true, ["-"] = true }
local CLASS_TOKEN = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true,
                      WARLOCK = true, DRUID = true, ["-"] = true }

local NO_REASONS = { CONFLICT = true, GONE = true, DENIED = true, NORAID = true, BAD = true }

-- feedback (Core/Feedback.lua): a report id "<epoch>-<n>", the client "f"/"t"/"e"
local function feedbackId(v) return type(v) == "string" and #v <= 20 and v:match("^%d+%-%d+$") ~= nil end
local FEEDBACK_GAME = { f = true, t = true, e = true }
local function noBar(v, max) return type(v) == "string" and v ~= "" and #v <= max and not v:find("|", 1, true) end

-- the raid check (Raid/RaidCheck.lua): a worn slot 1-19; the consumables "F" (flask), "E<n>" (n
-- elixirs, 1-9), "W" (well fed) in this order, or "-"
local function slotEntry(e) return isNum(e, 1, 19) end
local function spellEntry(e) return isNum(e, 1, 9999999) end
local function consumables(v)
    if v == "-" then return true end
    if type(v) ~= "string" or v == "" then return false end
    local fl, e, n = v:match("^(F?)(E?)(%d?)W?$")
    if not fl or (e == "") ~= (n == "") or n == "0" then return false end
    return true
end
-- raid IDs (Raid/RaidIDs.lua): a character's name (no digits, commas, colons or bars), an ID
-- "instance:difficulty:reset epoch:killed/total"
local function charName(v) return type(v) == "string" and v ~= "" and #v <= 48 and not v:find("[%c,:|%d]") end
-- an own character and its checksum in a JL: "Name:8 hex"
local function linkEntry(e)
    local n, h = e:match("^(.+):(%x+)$")
    return n ~= nil and charName(n) and isHex(h, 8)
end
local function lockEntry(e)
    local m, d, r, k, t = e:match("^(%d+):(%d+):(%d+):(%d+)/(%d+)$")
    return m ~= nil and isNum(m, 1, 999999) and isNum(d, 0, 255) and isNum(r, 1, 4294967295) and isNum(k, 0, 99) and isNum(t, 0, 99)
        and (tonumber(t) == 0 or tonumber(k) <= tonumber(t))
end

-- kind -> fields check; more fields than these are allowed (a later client of the same protocol)
-- A dungeon key of the quest data (letters, digits, "_", at most 24).
local function dungeonKey(v) return type(v) == "string" and #v >= 1 and #v <= 24 and v:match("^[%w_]+$") ~= nil end
-- The quest states of a QS: "-", or 1-100 entries of a base-36 step (1-4 characters, at least 1) and one
-- of the state characters . < + ! * /, the ids at most 999999.
local function questStates(v)
    if v == "-" then return true end
    if type(v) ~= "string" or v == "" or #v > 240 then return false end
    local n, at, id = 0, 1, 0
    while at <= #v do
        local s, e, d = v:find("^([0-9a-z]+)[%.%+!%*/<]", at)
        if not s or #d > 4 then return false end
        local step = tonumber(d, 36)
        if not step or step < 1 then return false end
        id, n = id + step, n + 1
        if n > 100 or id > 999999 then return false end
        at = e + 1
    end
    return true
end

-- the guild calls (F-211): the art, a role, a title or note (no bar, no control character), "T/H/S"
-- counts of 0-40 each
local CALL_ART = { D = true, Q = true, H = true, S = true }
local CALL_ROLE = { T = true, H = true, S = true }
local ORDER_MAT = { B = true, H = true, A = true }
local function routeKey(v) return type(v) == "string" and v:match("^%u%u$") ~= nil end
local function callText(v, max) return type(v) == "string" and v ~= "" and #v <= max and not v:find("[%c|]") end
local function roleTriple(v)
    local t, h, s = (type(v) == "string" and v or ""):match("^(%d%d?)/(%d%d?)/(%d%d?)$")
    t, h, s = tonumber(t), tonumber(h), tonumber(s)
    if not t or t > 40 or h > 40 or s > 40 then return nil end
    return t, h, s
end
-- the fields of a guild order's state (OA, and in an OR)
local function orderFields(f)
    if #f < 9 or not isHex(f[1], 4) or not isNum(f[2], 1, 999999) or not isNum(f[3], 1, 99999999) then return false end
    if not isNum(f[4], 1, 20) or not ORDER_MAT[f[5]] or not isNum(f[8], 0, 99999999) then return false end
    local st, by = f[6], f[7]
    if st == "O" then
        if by ~= "-" then return false end
    elseif st == "T" or st == "D" then
        if not charName(by) then return false end
    elseif st ~= "X" or not (by == "-" or charName(by)) then
        return false
    end
    if not (f[9] == "-" or callText(f[9], 60)) then return false end
    return f[10] == nil or isNum(f[10], 0, 99999999)
end

local VALID = {
    HI = function(f) return #f >= 4 and f[1]:match("^%d+%.%d+%.%d+$") and isNum(f[2], 0, 9) and isFlags(f[3], "OL")
                         and (f[4] == "-" or isKey(f[4])) end,
    VQ = function(f) return #f >= 1 and isHex(f[1], 4) end,
    -- the author's update note (F-424): UN <newest version>
    UN = function(f) return #f >= 1 and #f[1] <= 12 and f[1]:match("^%d+%.%d+%.%d+$") ~= nil end,
    ST = function(f) return #f >= 4 and isKey(f[1]) and isNum(f[2], 0, 999999) and isHex(f[3], 16) and isFlags(f[4], "KM") end,
    RQ = function(f) return #f >= 3 and isKey(f[1]) and isNum(f[2], 0, 999999) and (f[3] == "P" or f[3] == "O" or f[3] == "PO") end,
    BL = function(f)
        if #f < 6 or not BLOB_ARTS[f[1]] or not isKey(f[2]) or not isNum(f[3], 0, 999999) then return false end
        local i, n = tonumber(f[4]), tonumber(f[5])
        if not isNum(f[4], 1, MAX_PARTS) or not isNum(f[5], 1, MAX_PARTS) or i > n then return false end
        if ART_PARTS[f[1]] and n > ART_PARTS[f[1]] then return false end
        return #f[6] > 0 and #f[6] <= CHUNK and f[6]:match("^[A-Za-z0-9+/=]+$") ~= nil
    end,
    OK = function(f) return #f >= 3 and isKey(f[1]) and isHex(f[2], 12) and isNum(f[3], 0, 999999) end,
    NO = function(f) return #f >= 4 and isKey(f[1]) and isHex(f[2], 12) and NO_REASONS[f[3]] and isNum(f[4], 0, 999999) end,
    NW = function(f) return #f >= 4 and isKey(f[1]) and isNum(f[2], 0, 999999) and isHex(f[3], 16) and isNum(f[4], 0, 999999) end,
    UQ = function(f) return #f >= 2 and isHex(f[1], 4) and itemList(f[2]) end,
    UA = function(f) return #f >= 2 and isHex(f[1], 4) and answerList(f[2]) end,
    -- drop exchange: DV <drop proto> <records> <newest day> <weeks>; DQ <week>;
    -- DI <week> <part> <parts> <buckets>|-; DR (<bucket key> <known kills>|*)...; DW <seconds>
    -- (busy: ask again later)
    DV = function(f) return #f >= 4 and isNum(f[1], 0, 9) and isNum(f[2], 0, 999999) and isNum(f[3], 0, 99999)
                         and commaList(f[4], 4, weekEntry) end,
    DQ = function(f) return #f >= 1 and isNum(f[1], 0, 3) end,
    DI = function(f)
        if #f < 4 or not isNum(f[1], 0, 3) or not isNum(f[2], 1, 20) or not isNum(f[3], 1, 20) then return false end
        return tonumber(f[2]) <= tonumber(f[3]) and commaList(f[4], 12, bucketEntry, true)
    end,
    DR = drPairs,
    DW = function(f) return #f >= 1 and isNum(f[1], 1, 3600) end,
    -- source exchange: CV <collect proto> <records> <kinds>; CQ <kind>; CI <kind> <part> <parts>
    -- <buckets>|-; CR (<kind><bucket> <known records>|*)... (12 buckets of one kind at most); CW <seconds> (busy)
    CV = function(f) return #f >= 3 and isNum(f[1], 0, 9) and isNum(f[2], 0, 999999) and commaList(f[3], 3, collectKindEntry) end,
    CQ = function(f) return #f >= 1 and COLLECT_KINDS[f[1]] == true end,
    CI = function(f)
        if #f < 4 or not COLLECT_KINDS[f[1]] or not isNum(f[2], 1, 8) or not isNum(f[3], 1, 8) then return false end
        return tonumber(f[2]) <= tonumber(f[3]) and commaList(f[4], 20, collectBucketEntry, true)
    end,
    CR = function(f)
        if #f < 2 or #f % 2 ~= 0 or #f > 24 then return false end
        for i = 1, #f, 2 do
            if #f[i] ~= 3 or f[i]:sub(1, 1) ~= f[1]:sub(1, 1) or not COLLECT_KINDS[f[i]:sub(1, 1)] or not collectBucket(f[i]:sub(2))
                or not (f[i + 1] == "*" or commaList(f[i + 1], 45, hex4)) then
                return false
            end
        end
        return true
    end,
    CW = function(f) return #f >= 1 and isNum(f[1], 1, 3600) end,
    LV = function(f) return #f >= 3 and isKey(f[1]) and isHex(f[2], 16) and isNum(f[3], 0, 999) end,
    LQ = function(f) return #f >= 2 and isKey(f[1]) and isHex(f[2], 16) end,
    -- soft-reserves (SoftResShare.lua): SV <import epoch> <hash|-> <reservations> from an officer with
    -- his own list ("-": cleared); SQ <import epoch> <own hash|-> asks him for it
    SV = function(f) return #f >= 3 and isNum(f[1], 1, 4e9) and (f[2] == "-" or isHex(f[2], 16)) and isNum(f[3], 0, 9999) end,
    SQ = function(f) return #f >= 2 and isNum(f[1], 1, 4e9) and (f[2] == "-" or isHex(f[2], 16)) end,
    -- the SR round (F-309, D-233, SoftResRound.lua): SS <round id> <raid key> <SRs per raider> <flags d/h|-> <end epoch|->
    -- <o|c|x> <hash|-> <reservations> ["d": with x, the host deleted the list]; SW <round id> <+|-|n|?> <item id|0>; SA <round id> <item|0> <result> <free>
    -- <item ids|-> <0|1>; SI <round id> <r|u|a> then entries "<item>=<names>" (names without digits or separators)
    SS = function(f) return #f >= 8 and isNum(f[1], 1, 4e9) and type(f[2]) == "string" and #f[2] <= 24 and f[2]:match("^[%w_]+$") ~= nil
        and isNum(f[3], 1, 5) and isFlags(f[4], "dh") and (f[5] == "-" or isNum(f[5], 1, 4e9))
        and (f[6] == "o" or f[6] == "c" or f[6] == "x") and (f[7] == "-" or isHex(f[7], 16)) and isNum(f[8], 0, 9999)
        and (f[9] == nil or (f[6] == "x" and f[9] == "d")) end,
    -- SO <round id> <l|r> <n> (F-360): the round is open again, l only for those without a reservation, n counts the reopenings; <k> <name>: what this raider has
    -- now is fine (the host allowed it or took it himself). A message of its own: an older
    -- client refuses any further field of SS or result of SA, this one it does not know and passes over
    SO = function(f) return #f >= 2 and isNum(f[1], 1, 4e9) and ((f[2] == "l" or f[2] == "r") and (f[3] == nil or isNum(f[3], 1, 9999))
        or f[2] == "k" and type(f[3]) == "string" and #f[3] >= 1 and #f[3] <= 48 and not f[3]:find("[%d,;:=|%c]")) end,
    -- BR <n|r|x> <seconds left> <all seconds> (F-361, PullTimer.lua): the raid lead's break: new, still running, over
    BR = function(f) return #f >= 3 and (f[1] == "n" or f[1] == "r" or f[1] == "x") and isNum(f[2], 0, 3600) and isNum(f[3], 0, 3600) end,
    -- the 4th field numbers a raider's clicks, a hidden round answers with SC: <round id> <name>=<number>... (F-385)
    SC = function(f)
        if #f < 2 or #f > 42 or not isNum(f[1], 1, 4e9) then return false end
        for i = 2, #f do
            local name, n = f[i]:match("^(.+)=(%d+)$")
            if not charName(name) or not isNum(n, 1, 9999) then return false end
        end
        return true
    end,
    SW = function(f) return #f >= 3 and isNum(f[1], 1, 4e9) and (f[2] == "+" or f[2] == "-" or f[2] == "n" or f[2] == "?")
        and isNum(f[3], 0, 9999999) and (f[4] == nil or isNum(f[4], 1, 9999)) end,
    SA = function(f) return #f >= 6 and isNum(f[1], 1, 4e9) and isNum(f[2], 0, 9999999) and isNum(f[3], 0, 8) and isNum(f[4], 0, 5)
        and (f[5] == "-" or (#f[5] <= 200 and f[5]:match("^%d+[%d,]*$") ~= nil)) and (f[6] == "0" or f[6] == "1") end,
    SH = function(f) return #f >= 3 and isNum(f[1], 1, 4e9) and (f[2] == "r" or f[2] == "a")
        and (f[3] == "-" or (#f[3] <= 240 and f[3]:match("^%d+[%d,]*$") ~= nil)) end,
    -- SX <round id> <r|a> <the host's own items' ids, comma, or -> (F-311)
    SX = function(f) return #f >= 3 and isNum(f[1], 1, 4e9) and (f[2] == "r" or f[2] == "a")
        and (f[3] == "-" or (#f[3] <= 240 and f[3]:match("^%d+[%d,]*$") ~= nil)) end,
    SI = function(f)
        if #f < 2 or #f > 42 or not isNum(f[1], 1, 4e9) or (f[2] ~= "r" and f[2] ~= "u" and f[2] ~= "a") then return false end
        for i = 3, #f do
            local id, names = f[i]:match("^(%d+)=(.*)$")
            if not id or not isNum(id, 1, 9999999) or names:find("[%d;:=|%c]") then return false end
        end
        return true
    end,
    -- F-317, the SR round handed over: SG <round id> <offer no> o <raid key> <SRs> <flags> <end|-> <o|c> <hash> <count> /
    -- e <r|a|u> <item=names>... / h|x <r|a> <ids|-> / n <r|a> <names|-> / z (all sent) / ? (send all again);
    -- SK <round id> <offer no> ok|no
    SG = function(f)
        if #f < 3 or #f > 44 or not isNum(f[1], 1, 4e9) or not isNum(f[2], 1, 999999) then return false end
        local k = f[3]
        if k == "o" then
            return #f >= 10 and type(f[4]) == "string" and #f[4] <= 24 and f[4]:match("^[%w_]+$") ~= nil and isNum(f[5], 1, 5)
                and isFlags(f[6], "dh") and (f[7] == "-" or isNum(f[7], 1, 4e9)) and (f[8] == "o" or f[8] == "c")
                and isHex(f[9], 16) and isNum(f[10], 0, 9999)
        elseif k == "e" then
            if f[4] ~= "r" and f[4] ~= "a" and f[4] ~= "u" then return false end
            for i = 5, #f do
                local id, names = f[i]:match("^(%d+)=(.*)$")
                if not id or not isNum(id, 1, 9999999) or names:find("[%d;:=|%c]") then return false end
            end
            return true
        elseif k == "h" or k == "x" then
            return (f[4] == "r" or f[4] == "a") and (f[5] == "-" or (type(f[5]) == "string" and #f[5] <= 240 and f[5]:match("^%d+[%d,]*$") ~= nil))
        elseif k == "n" then
            return (f[4] == "r" or f[4] == "a") and type(f[5]) == "string" and #f[5] <= 240 and (f[5] == "-" or not f[5]:find("[%d;:=|%c]"))
        end
        if k == "t" then return type(f[4]) == "string" and #f[4] <= 48 and not f[4]:find("[%d,;:=|%c]") end
        return k == "z" or k == "?"
    end,
    SK = function(f) return #f >= 3 and isNum(f[1], 1, 4e9) and isNum(f[2], 1, 999999) and (f[3] == "ok" or f[3] == "no") end,
    -- F-428, the round of a host who is gone: SU <round id> w (the sender wants to take it over) / <new round id> t|x <ids of the
    -- rounds it took over, comma> <its host|-> <times handed over> (it runs in their place, it has ended). Of its own, as SO: an older
    -- client passes over it
    SU = function(f) return #f >= 2 and isNum(f[1], 1, 4e9) and (f[2] == "w" or #f >= 5 and (f[2] == "t" or f[2] == "x")
        and #f[3] <= 120 and f[3]:match("^%d+[%d,]*$") ~= nil and #f[4] >= 1 and #f[4] <= 48 and not f[4]:find("[%d,;:=|%c]")
        and isNum(f[5], 0, 999)) end,
    -- the raid note (F-196): NV <note id> <hash> <lines>; NQ <note id> <own hash>|-
    NV = function(f) return #f >= 3 and isNum(f[1], 1, 4e9) and isHex(f[2], 16) and isNum(f[3], 1, 120) end,
    NQ = function(f) return #f >= 2 and isNum(f[1], 1, 4e9) and (f[2] == "-" or isHex(f[2], 16)) end,
    -- the group note (F-213, D-138; PARTY only): TN <note id> <part> <parts> <hash> <piece> (the text percent-escaped:
    -- %, |, line end and tab as %XX; a piece of 1-200 bytes); TQ <note id or -> <own hash or ->
    TN = function(f)
        if #f < 5 or not isNum(f[1], 1, 4e9) or not isNum(f[2], 1, 6) or not isNum(f[3], 1, 6) or tonumber(f[2]) > tonumber(f[3]) then return false end
        if not isHex(f[4], 16) or type(f[5]) ~= "string" or #f[5] < 1 or #f[5] > 200 or f[5]:find("[%c|]") then return false end
        return not f[5]:gsub("%%%x%x", ""):find("%", 1, true)
    end,
    TQ = function(f) return #f >= 2 and (f[1] == "-" or isNum(f[1], 1, 4e9)) and (f[2] == "-" or isHex(f[2], 16)) end,
    -- DKP/EPGP (Raid/PointsSync.lua): KV <raid key> <hash> <players> from the keeper; KQ <raid key> <own hash>;
    -- KC <raid key> <award id> <D|G> <amount> <epoch>: an officer's cost of an award
    KV = function(f) return #f >= 3 and isKey(f[1]) and isHex(f[2], 16) and isNum(f[3], 0, 999) end,
    KQ = function(f) return #f >= 2 and isKey(f[1]) and isHex(f[2], 16) end,
    KC = function(f) return #f >= 5 and isKey(f[1]) and isHex(f[2], 12) and (f[3] == "D" or f[3] == "G") and isNum(f[4], 0, 999999)
                         and isNum(f[5], 0, 4294967295) end,
    -- recipe exchange (Gear/Crafters.lua): PV <crafter proto> <crafters> <digest>; PQ <crafter proto>
    -- <format B|L> <request number>; PW <seconds> (busy)
    PV = function(f) return #f >= 3 and isNum(f[1], 0, 9) and isNum(f[2], 0, 99) and isHex(f[3], 8) and (f[4] == nil or isNum(f[4], 0, 999)) end,
    PQ = function(f) return #f >= 3 and isNum(f[1], 0, 9) and (f[2] == "B" or f[2] == "L" or f[2] == "R") and isNum(f[3], 1, 999999) end,
    -- F-240: PH <crafter proto> <crafters heard> (the question after the login); PV's 4th field (whispered answer):
    -- crafters passed on; PQ format R
    PH = function(f) return #f >= 2 and isNum(f[1], 0, 9) and isNum(f[2], 0, 999) end,
    PW = function(f) return #f >= 1 and isNum(f[1], 1, 3600) end,
    -- guild bank needs (BankNeeds.lua): GN <rev> <part> <parts> <set by> <id:min:target,...|->;
    -- GQ <rev> (who has a newer list); GP <itemID> <count> <epoch> (a pledge, 0 takes it back)
    GN = function(f)
        if #f < 5 or not isNum(f[1], 0, 4294967295) or not isNum(f[2], 1, 5) or not isNum(f[3], 1, 5) then return false end
        if tonumber(f[2]) > tonumber(f[3]) or f[4] == "" or #f[4] > 60 or f[4]:find("[%s%c,:|]") then return false end
        return commaList(f[5], 8, needEntry, true)
    end,
    GQ = function(f) return #f >= 1 and isNum(f[1], 0, 4294967295) end,
    -- guild bank sharing (BankShare.lua, F-238, D-171): BE <batch> <part> <parts> <base> <-|M> <entry>... with an
    -- entry "<tab>:<kind letter>:<item>:<count>:<tab1tab2 or empty>:<age>:<width>:<name>" (numbers base 36, the name
    -- 1-48 bytes); BQ <?|?C|L|C|LC> <count at> [<keep from> <entries> <oldest> <first day> <days> <counts|->
    -- [<cursor>]] (the horizon and the per-day counts, two base-36 digits a day, with "?", "L" and "LC"; a pull's
    -- cursor "<realm time>:<entries of that time>" or "-", the oldest entry received in this transfer); BH <entries> <count at>;
    -- BC <at> <part> <parts> <by> <tabs> <filled> <total> <id:count,...> (16 at most, base 36)
    BE = function(f)
        if #f < 6 or not isHex(f[1], 4) or not isNum(f[2], 1, 40) or not isNum(f[3], 1, 40) or tonumber(f[2]) > tonumber(f[3]) then return false end
        if not isNum(f[4], 0, 4294967295) or (f[5] ~= "-" and f[5] ~= "M") then return false end
        for i = 6, #f do
            if #f[i] > 120 or not f[i]:match("^%d:[dwmrtbsnf]:[0-9a-z]+:[0-9a-z]+:%d*:[0-9a-z]+:[0-9a-z]+:[^%c|]+$") then return false end
        end
        return true
    end,
    BQ = function(f)
        local ask = f[1]
        if #f < 2 or not (ask == "?" or ask == "?C" or ask == "L" or ask == "C" or ask == "LC") or not isNum(f[2], 0, 4294967295) then return false end
        if ask == "?C" or ask == "C" then return true end
        if #f < 8 or not isNum(f[3], 0, 4294967295) or not isNum(f[4], 0, 9999) or not isNum(f[5], 0, 4294967295)
            or not isNum(f[6], 0, 99999) or not isNum(f[7], 1, 400) then
            return false
        end
        if not (f[8] == "-" or (#f[8] % 2 == 0 and #f[8] <= 2 * tonumber(f[7]) and f[8]:match("^[0-9a-z]+$") ~= nil)) then return false end
        if f[9] == nil or f[9] == "-" then return true end
        local hi, n = f[9]:match("^(%d+):(%d+)$")
        return ask ~= "?" and hi ~= nil and isNum(hi, 0, 4294967295) and isNum(n, 0, 9999)
    end,
    BH = function(f) return #f >= 2 and isNum(f[1], 0, 9999) and isNum(f[2], 0, 4294967295) end,
    BC = function(f)
        if #f < 8 or not isNum(f[1], 0, 4294967295) or not isNum(f[2], 1, 5) or not isNum(f[3], 1, 5) or tonumber(f[2]) > tonumber(f[3]) then return false end
        if f[4] == "" or #f[4] > 60 or f[4]:find("[%s%c,:|]") then return false end
        if not isNum(f[5], 0, 99) or not isNum(f[6], 0, 99) or not isNum(f[7], 0, 99) then return false end
        return commaList(f[8], 16, function(e) return e:match("^[0-9a-z]+:[0-9a-z]+$") ~= nil and #e <= 16 end)
    end,

    GP = function(f) return #f >= 3 and isNum(f[1], 1, 9999999) and isNum(f[2], 0, 99999) and isNum(f[3], 0, 4294967295) end,
    -- loot rules (LootRules.lua): MR <rev> <part> <parts> <set by> <id:kind:value:target,...|->, an
    -- officer's set in at most 4 parts; MQ <rev> (who has a newer set)
    MR = function(f)
        if #f < 5 or not isNum(f[1], 0, 4294967295) or not isNum(f[2], 1, 4) or not isNum(f[3], 1, 4) then return false end
        if tonumber(f[2]) > tonumber(f[3]) or f[4] == "" or #f[4] > 60 or f[4]:find("[%s%c,:|]") then return false end
        return commaList(f[5], 6, ruleEntry, true)
    end,
    MQ = function(f) return #f >= 1 and isNum(f[1], 0, 4294967295) end,
    -- the roll window (RollWindow.lua): WS <round id> <item string> <seconds> <R|B|N> <flags T/S|->
    -- <reservers|-> [<min bid or price|->] [<price offspec|->] [<tie names|->] [<copies 2-5>]; WE <round id> <D|X>
    -- (field 7 of a roll round: "2" while the lead counts minor upgrade and disenchant, F-426)
    -- <winner|-> [<result>] [<further winners>] (F-274); WA <round id> <P|N|G|B> [<bid>]; WF <round id> (bags full, F-247)
    WS = function(f)
        if #f < 6 or not isHex(f[1], 4) or type(f[2]) ~= "string" or #f[2] > 120 or not f[2]:match("^item:%d+[%-%d:]*$") then return false end
        if not isNum(f[3], 5, 120) or not ROUND_ART[f[4]] or not isFlags(f[5], "TS") then return false end
        if not commaList(f[6], 8, rollName, true) or not optNum(f[7]) or not optNum(f[8]) then return false end
        if f[9] ~= nil and not commaList(f[9], 10, rollName, true) then return false end
        return f[10] == nil or isNum(f[10], 2, 5)
    end,
    WE = function(f) return #f >= 3 and isHex(f[1], 4) and (f[2] == "D" or f[2] == "X") and (f[3] == "-" or rollName(f[3]))
                         and (f[4] == nil or rollResult(f[4])) and (f[5] == nil or commaList(f[5], 4, rollName)) end,
    WA = function(f) return #f >= 2 and isHex(f[1], 4) and ANSWER[f[2]] == true and (f[2] ~= "B" or isNum(f[3], 1, 9999999)) end,
    WF = function(f) return #f >= 1 and isHex(f[1], 4) end,
    -- a member's gear (Gear/MemberGear.lua, F-277): AR <request id> <time of the state the asker has|->; AT
    -- <request id> <N nothing newer|X not shared>; the gear itself is the blob AG
    AR = function(f) return #f >= 2 and isHex(f[1], 4) and (f[2] == "-" or isNum(f[2], 1, 4294967295)) end,
    AT = function(f) return #f >= 2 and isHex(f[1], 4) and (f[2] == "N" or f[2] == "X") end,
    -- the player's other accounts (Gear/CharSync.lua, F-305, D-229; WHISPER only): JA <token> <account id> asks for a
    -- pairing; JO <token> <Y|N> [<account id> <second half of the key>] answers; JL <key> <Q answer with yours|A> <set id>
    -- <part> <parts 1-20> <name:checksum,...|-> the own characters; JW <key> <request id> <name> wants one (the blob
    -- JC); JX <key> the pairing is over
    JA = function(f) return #f >= 2 and isHex(f[1], 8) and isHex(f[2], 8) end,
    JO = function(f) return #f >= 2 and isHex(f[1], 8) and (f[2] == "N" or (f[2] == "Y" and isHex(f[3], 8) and isHex(f[4], 8))) end,
    JL = function(f)
        return #f >= 6 and isHex(f[1], 16) and (f[2] == "Q" or f[2] == "A") and isHex(f[3], 4) and isNum(f[4], 1, 20) and isNum(f[5], 1, 20)
            and tonumber(f[4]) <= tonumber(f[5]) and commaList(f[6], 20, linkEntry, true)
    end,
    JW = function(f) return #f >= 3 and isHex(f[1], 16) and isHex(f[2], 4) and charName(f[3]) end,
    JX = function(f) return #f >= 1 and isHex(f[1], 16) end,
    -- the raid sign-up (Raid/Signup.lua): AN <night> <A|V|X> <T|H|M|R|-> <class|-> <epoch> <event id|->
    -- [<note|->] (the note is cleaned and cut to 40 by the receiver); AQ <O|-> <rev> (an officer asks)
    AN = function(f)
        return #f >= 6 and isNight(f[1]) and SIGN_STATUS[f[2]] == true and SIGN_ROLE[f[3]] == true and CLASS_TOKEN[f[4]] == true
            and isNum(f[5], 1, 4294967295) and (f[6] == "-" or (#f[6] <= 20 and isNum(f[6], 0, math.huge)))
            and (f[7] == nil or #f[7] <= 120)
    end,
    AQ = function(f) return #f >= 2 and (f[1] == "O" or f[1] == "-") and isNum(f[2], 0, 4294967295) end,
    -- the raid check (Raid/RaidCheck.lua): XQ <question id>; XA <question id|-> <lowest durability|->
    -- <items under the threshold> <item level x10|-> <empty slots|-> <unenchanted slots|-> <free
    -- points|-> <consumables|-> [their spell ids|-]; a value out of its bounds drops the whole message
    XQ = function(f) return #f >= 1 and isHex(f[1], 4) end,
    XA = function(f)
        return #f >= 8 and (f[1] == "-" or isHex(f[1], 4)) and (f[2] == "-" or isNum(f[2], 0, 100)) and isNum(f[3], 0, 19)
            and (f[4] == "-" or isNum(f[4], 0, 9999)) and commaList(f[5], 19, slotEntry, true) and commaList(f[6], 19, slotEntry, true)
            and (f[7] == "-" or isNum(f[7], 0, 99)) and consumables(f[8])
            and (f[9] == nil or commaList(f[9], 11, spellEntry, true))
    end,
    -- the master looter over group loot (Raid/GroupLoot.lua): GL <run id> <R|E> <qualities 2-4|-> <start epoch>;
    -- GA <run id> <Y|N|X|P>; GW <run id>
    GL = function(f)
        return #f >= 4 and isHex(f[1], 4) and (f[2] == "R" or f[2] == "E") and (f[3] == "-" or f[3]:match("^2?3?4?$") ~= nil and f[3] ~= "")
            and isNum(f[4], 0, 4294967295)
    end,
    GA = function(f) return #f >= 2 and isHex(f[1], 4) and #f[2] == 1 and f[2]:match("^[YNXP]$") ~= nil end,
    GW = function(f) return #f >= 1 and isHex(f[1], 4) end,
    IV = function(f) return #f >= 4 and charName(f[1]) and CLASS_TOKEN[f[2]] == true and isNum(f[3], 1, 99) and commaList(f[4], 6, lockEntry, true) end,
    IQ = function(f) return #f >= 1 and f[1] == "-" end,
    -- feedback (Core/Feedback.lua): FB <id> <part> <parts 2-4>, part 1: <B|W> <version> <f|t|e> <locale>
    -- <class|-> <level> <page|-> <error|-> [<context|->] (F-275: optional, not checked here, Feedback.lua cleans it),
    -- the others: <text piece> (escaped); FA <id> ("angekommen")
    FB = function(f)
        if #f < 4 or not feedbackId(f[1]) or not isNum(f[2], 1, 4) or not isNum(f[3], 2, 4) or tonumber(f[2]) > tonumber(f[3]) then return false end
        if f[2] == "1" then
            return #f >= 11 and (f[4] == "B" or f[4] == "W") and #f[5] <= 12 and f[5]:match("^%d+%.%d+%.%d+") ~= nil
                and FEEDBACK_GAME[f[6]] == true and f[7]:match("^%a%a%a%a$") ~= nil and CLASS_TOKEN[f[8]] == true and isNum(f[9], 0, 99)
                and (f[10] == "-" or (#f[10] <= 24 and f[10]:match("^[%w_]+$") ~= nil)) and noBar(f[11], 160)
        end
        return noBar(f[4], 220)
    end,
    FA = function(f) return #f >= 1 and feedbackId(f[1]) end,
    -- the awards of every raid group for the officers (Raid/RaidShare.lua, F-357): HR <id:hash:epoch,...> (8 at most); HQ ? <digest> or HQ <id>
    HR = function(f) return #f >= 1 and commaList(f[1], 8, function(e)
        local id, h, at = e:match("^([0-9a-f]+):([0-9a-f]+):(%d+)$")
        return id ~= nil and #id == 7 and #h == 8 and isNum(at, 1, 4294967295)
    end) end,
    -- a raider's recordings (F-416): HM <id:hash:epoch:yyyymmdd:instance:awards:players as 32 hex,...> (3 at most)
    HM = function(f) return #f >= 1 and commaList(f[1], 3, function(e)
        local id, h, at, d, i, n, mark = e:match("^([0-9a-f]+):([0-9a-f]+):(%d+):(%d+):(%d+):(%d+):([0-9a-f]+)$")
        return id ~= nil and #id == 7 and #h == 8 and isNum(at, 1, 4294967295) and #d == 8 and isNum(i, 0, 999999) and isNum(n, 1, 400) and #mark == 32
    end) end,
    HQ = function(f) return #f >= 1 and ((f[1] == "?" and isHex(f[2], 8)) or (isHex(f[1], 7) and f[1]:match("^[0-9a-f]+$") ~= nil)) end,
    -- the officers' points book (Raid/PointsBook.lua, F-372): KD ? <digest> | L | W <part> <parts> <week:digest,...|->
    KD = function(f)
        if f[1] == "?" then return isHex(f[2], 8) end
        if f[1] == "L" then return true end
        return f[1] == "W" and isNum(f[2], 1, 40) and isNum(f[3], 1, 40) and tonumber(f[2]) <= tonumber(f[3])
            and (f[4] == "-" or commaList(f[4], 14, function(e) return e:match("^%d%d?%d?%d?%d?:%x%x%x%x%x%x%x%x$") ~= nil end))
    end,
    -- finds to the author (Collect/FindsSync.lua, F-356): UH <proto> <nonce> <version> <records waiting> <key:digest,...> <account mark> (16 at most; a key q, s or
    -- w and an id, or d and 8 hex); UW <nonce> W <mask, 4 hex> | B <seconds> | N | D <records taken>
    UH = function(f)
        return #f >= 6 and isHex(f[6], 8) and isNum(f[1], 0, 9) and isHex(f[2], 4) and #f[3] <= 12 and f[3]:match("^%d+%.%d+%.%d+$") ~= nil and isNum(f[4], 0, 99999)
            and commaList(f[5], 16, function(e) return e:match("^[qsw]%d+:%x%x%x%x$") ~= nil or e:match("^d%x%x%x%x%x%x%x%x:%x%x%x%x$") ~= nil end)
    end,
    UW = function(f)
        if #f < 2 or not isHex(f[1], 4) then return false end
        return f[2] == "N" or (f[2] == "W" and isHex(f[3], 4)) or (f[2] == "B" and isNum(f[3], 1, 3600)) or (f[2] == "D" and isNum(f[3], 0, 16))
    end,
    -- the routes (Gear/Routes.lua): RO <id> <parts 1-24> <bytes 1-6000> <map id> <stops 0-30> <lines 0-20>
    -- <name> heads a route, RD <id> <part> <piece> carries it; RX <map id> <x 0-10000> <y 0-10000> <label|->
    -- a single point
    RO = function(f)
        return #f >= 7 and isHex(f[1], 4) and isNum(f[2], 1, 24) and isNum(f[3], 1, 6000) and isNum(f[4], 1, 999999)
            and isNum(f[5], 0, 30) and isNum(f[6], 0, 20) and routeText(f[7], 30)
    end,
    RD = function(f) return #f >= 3 and isHex(f[1], 4) and isNum(f[2], 1, 24) and routeText(f[3], 230) end,
    RX = function(f)
        return #f >= 4 and isNum(f[1], 1, 999999) and isNum(f[2], 0, 10000) and isNum(f[3], 0, 10000) and routeText(f[4], 24)
    end,
    -- the group quest state (Gear/GroupQuests.lua, D-110): QS <dungeon key> <version> <flags T|-> <list>
    -- (base-36 id steps, each followed by its state character, or "-"); QR <dungeon keys, comma, max 4>
    -- <version>
    QS = function(f)
        return #f >= 4 and dungeonKey(f[1]) and isNum(f[2], 1, 9) and isFlags(f[3], "T") and questStates(f[4])
    end,
    QR = function(f) return #f >= 2 and commaList(f[1], 4, dungeonKey) and isNum(f[2], 1, 9) end,
    -- the guild characters (Core/GuildChars.lua, F-210, D-135): AC <main> <name:itemlevel|name:->... (1 to 10
    -- characters); a field out of its bounds drops the whole message
    AC = function(f)
        if #f < 2 or #f > 11 or not charName(f[1]) then return false end
        for i = 2, #f do
            local n, il = f[i]:match("^(.+):([^:]+)$")
            if not n or not charName(n) or not (il == "-" or isNum(il, 1, 999)) then return false end
        end
        return true
    end,
    -- the bound reagents held (Gear/ProfBound.lua, F-242, D-177): PB 1 [<name:item=count,...>]... (0 to 10
    -- characters, 1 to 7 items each, counts 1-999; just "1": nothing held); whether an item binds the receiver
    -- checks; a field out of its bounds drops the whole message
    PB = function(f)
        if #f < 1 or #f > 11 or f[1] ~= "1" then return false end
        for i = 2, #f do
            local n, rest = f[i]:match("^([^:]+):(.+)$")
            if not n or not charName(n) then return false end
            local k = 0
            for part in (rest .. ","):gmatch("([^,]*),") do
                local item, count = part:match("^(%d+)=(%d+)$")
                k = k + 1
                if not item or k > 7 or not isNum(item, 1, 99999999) or not isNum(count, 1, 999) then return false end
            end
        end
        return true
    end,
    -- the profession cooldowns (Gear/ProfCooldowns.lua, F-232, D-163): PC 1 <name:spell=seconds,...>... (1 to 10
    -- characters, 1 to 4 cooldowns each, seconds 0-400000); whether a spell has a cooldown the receiver checks; a
    -- field out of its bounds drops the whole message
    PC = function(f)
        if #f < 2 or #f > 11 or f[1] ~= "1" then return false end
        for i = 2, #f do
            local n, rest = f[i]:match("^([^:]+):(.+)$")
            if not n or not charName(n) then return false end
            local k = 0
            for part in (rest .. ","):gmatch("([^,]*),") do
                local sp, sec = part:match("^(%d+)=(%d+)$")
                k = k + 1
                if not sp or k > 4 or not isNum(sp, 1, 99999999) or not isNum(sec, 0, 400000) then return false end
            end
        end
        return true
    end,
    -- the guild orders (Gear/GuildOrders.lua, F-231, D-164): OA <order id> <rev> <spell> <count 1-20> <B|H|A>
    -- <O|T|D|X> <crafter|-> <age in seconds> <note|-> [<item>]: O without a crafter, T and D with one; OT <order id>
    -- <T|R|D>; OQ <nonce>; OR <requester> <the ten fields of OA> <seconds since the requester last said it> (F-382, D-293);
    -- a field out of its bounds drops the whole message
    OR = function(f)
        return #f >= 12 and charName(f[1]) and isNum(f[12], 0, 99999999) and orderFields({ unpack(f, 2, 11) })
    end,
    OA = orderFields,
    OT = function(f) return #f >= 2 and isHex(f[1], 4) and (f[2] == "T" or f[2] == "R" or f[2] == "D") end,
    OQ = function(f) return #f >= 1 and isHex(f[1], 4) end,
    -- an officer deletes a guild order (F-384, D-294): <requester> <order id>
    OX = function(f) return #f >= 2 and charName(f[1]) and isHex(f[2], 4) end,
    -- the guild calls (Raid/GuildCalls.lua, F-211, D-136): EA <call id> <rev> <D|Q|H|S> <dungeon key|-> <title>
    -- <level from> <epoch|0> <wanted T/H/S> <signed T/H/S> <in group T/H/S> <O|F> <note|->; EJ <call id> <T|H|S>
    -- <level> or <call id> -; EX <call id>; EQ <nonce>; a field out of its bounds drops the whole message
    EA = function(f)
        if #f < 12 or not isHex(f[1], 4) or not isNum(f[2], 1, 999999) or not CALL_ART[f[3]] then return false end
        if not (f[4] == "-" or dungeonKey(f[4])) or not callText(f[5], 120) or not isNum(f[6], 1, 99) then return false end
        if not (f[7] == "0" or isNum(f[7], 1, 4294967295)) or not (f[11] == "O" or f[11] == "F") then return false end
        if not (f[12] == "-" or callText(f[12], 240)) then return false end
        local t, h, s = roleTriple(f[8])
        if not t or t + h + s < 1 or t + h + s > 40 then return false end
        t, h, s = roleTriple(f[9])
        if not t or t + h + s > 30 then return false end
        return roleTriple(f[10]) ~= nil
    end,
    EJ = function(f) return #f >= 2 and isHex(f[1], 4) and (f[2] == "-" or (CALL_ROLE[f[2]] == true and isNum(f[3], 1, 99))) end,
    EX = function(f) return #f >= 1 and isHex(f[1], 4) end,
    EQ = function(f) return #f >= 1 and isHex(f[1], 4) end,
    -- the guild queue for battlegrounds (Raid/GuildQueue.lua, F-227, D-155): QW 1 <battlegroundID:state:seconds>... with
    -- 0 to 6 entries, each battleground once, state W (waited 0-86400 s), P (popped, 0-600 s left), J (joined) or L
    -- (declined) with 0; no entry: no queue any more. A field out of its bounds drops the whole message
    QW = function(f)
        if #f < 1 or #f > 7 or f[1] ~= "1" then return false end
        local seen = {}
        for i = 2, #f do
            local id, state, sec = f[i]:match("^(%d+):([WPJL]):(%d+)$")
            if not id or not isNum(id, 1, 99999) or seen[tonumber(id)] then return false end
            if not isNum(sec, 0, state == "W" and 86400 or state == "P" and 600 or 0) then return false end
            seen[tonumber(id)] = true
        end
        return true
    end,
    -- the departure times (Gear/TransportTimes.lua, F-267, D-200; GUILD only): ZA <route> <phase: server time of a
    -- departure in tenths> <own period in tenths|-> <age of the measurement in s> <r|h> <A|B: the side the phase
    -- is a departure of>; ZQ <routes, comma, 8 at most>. The kinds of the old layer part (D-195) had other fields:
    -- a route key is no hex number, so neither side reads the other's
    ZA = function(f)
        return #f >= 6 and routeKey(f[1]) and isNum(f[2], 1, 99999999999) and (f[3] == "-" or isNum(f[3], 600, 18000))
            and isNum(f[4], 0, 604800) and (f[5] == "r" or f[5] == "h") and (f[6] == "A" or f[6] == "B")
    end,
    ZQ = function(f) return #f >= 1 and commaList(f[1], 8, routeKey) end,
}

-- Whether a QW carries a battleground that popped, was joined or declined (its own gap QWP: it goes at once).
local function queueNews(f)
    for i = 2, #f do
        if f[i]:find(":[PJL]:") then return true end
    end
    return false
end

local function prefixOf(kind) return kind == "BL" and PREFIX_DATA or PREFIX_CTRL end

-- Who may be talked to
-- The own echo: exactly the own full name, also with the own realm ending. Never a first name alone (another character with it would be deaf).
local function isSelf(sender)
    local me = ns.UnitFullName("player")
    local name = ns.FullName(sender)
    if not me or not name then return false end
    if name:lower() == me:lower() then return true end
    local base = ns.StripOwnRealm(name)
    return base ~= nil and base:lower() == me:lower()
end

-- A whisper target must be a name of the group or the guild (as the client gives it, a realm
-- ending allowed).
local function knownTarget(target)
    return ns.TrustName(target) ~= nil
end

local homeRaid, inGuild = ns.HomeRaid, ns.InGuild

-- Whispers to players who just went offline (2.94.1): time of the last whisper to a name and of the server's "... ist jetzt offline." / "kein Spieler ... online" line.
local OFFLINE_KEEP, GONE_FOR = 60, 120
local whisperedAt, goneAt = {}, {}
local function nameKey(name)
    name = ns.Plain(name)
    if type(name) ~= "string" or name == "" then return nil end
    return (ns.StripOwnRealm(name) or name):lower()
end
local function gone(target)
    local k = nameKey(target)
    local at = k and goneAt[k]
    if at and GetTime() - at < GONE_FOR then return true end
    if at then goneAt[k] = nil end
    return false
end

-- Whether a channel can be used right now; nil and the reason otherwise. anyone: a whisper to a name
-- outside group and guild (only to and from the author: feedback D-61, finds D-259).
local function channelOk(chan, target, anyone)
    if not CHANNELS[chan] then return nil, L["Dieser Kanal wird nicht benutzt."] end
    if chan == "RAID" and not homeRaid() then return nil, L["Keine eigene Raidgruppe."] end
    if chan == "PARTY" and not ns.HomeGroup() then return nil, L["Keine eigene Gruppe."] end
    if chan == "GUILD" and not inGuild() then return nil, L["Keine Gilde."] end
    if chan == "WHISPER" then
        if type(target) ~= "string" or target == "" then return nil, L["Kein Empfänger."] end
        if not anyone and not knownTarget(target) then return nil, L["Der Empfänger ist weder in der Gruppe noch in der Gilde."] end
        if gone(target) then return nil, L["Der Empfänger ist gerade offline gegangen."] end
    end
    return true
end

-- Battlegrounds and arenas: nothing is sent.
local function inPvP() return ns.InPvPInstance() or ns.InBattlefield() end

-- The lockdown
local function restricted()
    return ns.AddOnRestricted(_G.Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat or 5)
end

local function lockedNow()
    return ns.ChatLocked() or restricted()
end

local held = false        -- the queue waits for the lockdown to end (or after result 11)
local lockCheckedAt = 0

function ns.CommHeld() return held or lockedNow() end

-- The send queue
local queue = {}          -- { prefix, text, chan, target, key, expires, ready, tries, kind, desc }
local foreign = {}        -- D-209: another loot addon's prefix -> { on, registered, handler = fn(text, chan, sender) }
local msgTokens = { [PREFIX_CTRL] = MSG_BURST, [PREFIX_DATA] = MSG_BURST }
local byteTokens, refilledAt = BYTE_BURST, nil
local pausedUntil = 0
local ticker

function ns.CommQueueSize() return #queue end

local function refill()
    local t = now()
    if refilledAt then
        local d = t - refilledAt
        for p, v in pairs(msgTokens) do msgTokens[p] = math.min(MSG_BURST, v + d * MSG_REFILL) end
        byteTokens = math.min(BYTE_BURST, byteTokens + d * BYTE_REFILL)
    end
    refilledAt = t
end

local function cost(e) return #e.prefix + #e.text end

local pump

local function startTicker()
    if ticker then return end
    ticker = C_Timer.NewTicker(TICK, ns.Perf.Wrap("Ticker Comm", function() pump(false) end))
end

local function stopTicker()
    if ticker then ticker:Cancel(); ticker = nil end
end

local function removeAt(i)
    table.remove(queue, i)
end

-- An entry that falls without going out (expired, dropped, refused): its opts.lost learns it, once.
local function lose(e)
    local f = e and e.lost
    if not f then return end
    e.lost = nil
    local ok, err = pcall(f)
    if not ok then report(err) end
end

-- One try: true when the queue may go on, false when it has to stop (pause or hold).
local function attempt(i)
    local e = queue[i]
    local ok = channelOk(e.chan, e.target, e.anyone)
    if ok and e.prefix ~= PREFIX_CTRL and e.prefix ~= PREFIX_DATA and not (foreign[e.prefix] and foreign[e.prefix].on) then ok = false end
    if not ok then
        stats.dropped = stats.dropped + 1
        removeAt(i)
        lose(e)
        return true
    end
    local okCall, result = pcall(C_ChatInfo.SendAddonMessage, e.prefix, e.text, e.chan, e.chan == "WHISPER" and e.target or nil)
    if not okCall then result = 9 end
    result = ns.Plain(result)
    if result == true then result = 0 end
    if result == 0 then
        stats.sent = stats.sent + 1
        if e.chan == "WHISPER" then
            local k = nameKey(e.target)
            if k then whisperedAt[k] = GetTime() end
        end
        msgTokens[e.prefix] = msgTokens[e.prefix] - 1
        byteTokens = byteTokens - cost(e)
        removeAt(i)
        if e.sent then
            local okSent, err = pcall(e.sent)
            if not okSent then report(err) end
        end
        if ns.Get("sync.debug") then
            debugLine("> " .. e.chan .. (e.chan == "WHISPER" and (" " .. tostring(e.target)) or "") .. " " .. (e.desc or e.kind))
        end
        return true
    elseif result == 3 or result == 8 then
        stats.throttled = stats.throttled + 1
        e.tries = (e.tries or 0) + 1
        if e.tries >= MAX_TRIES then
            stats.dropped = stats.dropped + 1
            removeAt(i)
            lose(e)
            noteOnce("throttle", L["Nachricht nach %d gedrosselten Versuchen verworfen."]:format(MAX_TRIES))
            pausedUntil = now() + 2
        else
            pausedUntil = now() + 2 ^ e.tries
        end
        return false
    elseif result == 11 then
        held = true
        lockCheckedAt = now()
        return false
    elseif result == 5 or result == 10 or result == 12 then
        stats.dropped = stats.dropped + 1
        removeAt(i)
        lose(e)
        return true
    end
    stats.failed = stats.failed + 1
    removeAt(i)
    lose(e)
    noteOnce("error", L["Senden fehlgeschlagen (Ergebnis %s)."]:format(tostring(result)))
    return true
end

-- Whether an entry's own condition (opts.when) lets it go now.
local function free(e)
    if not e.when then return true end
    local ok, yes = pcall(e.when)
    if not ok then report(yes) return false end
    return yes == true
end

-- The next entry that may go: the first ready control message, else the first ready data part (leaving bytes for a waiting control message). Lowest priority (opts.low) only while nothing else waits. nil when none.
local function pick()
    local t = now()
    local urgent = false
    for _, e in ipairs(queue) do
        if not e.low then urgent = true break end
    end
    local ctrl, data
    for i, e in ipairs(queue) do
        if e.ready <= t and (not e.low or not urgent) and free(e) then
            -- the parts of another loot addon's message (D-209) go in the control lane, in their order; a
            -- prefix without tokens left does not hold up the others
            if e.prefix ~= PREFIX_DATA then
                if not ctrl and (e.prefix == PREFIX_CTRL or (msgTokens[e.prefix] or 0) >= 1) then ctrl = i end
            elseif not data then
                data = i
            end
            if ctrl and data then break end
        end
    end
    if ctrl then
        local e = queue[ctrl]
        if (msgTokens[e.prefix] or 0) >= 1 and byteTokens >= cost(e) then return ctrl end
    end
    if data then
        local e = queue[data]
        local need = cost(e) + (ctrl and CTRL_RESERVE or 0)
        if msgTokens[PREFIX_DATA] >= 1 and byteTokens >= need then return data end
    end
    return nil
end

-- Sends what the allowances permit. force: check the lockdown now (event), not only every 2 s.
pump = function(force)
    local t = now()
    local keep = {}
    local fell = {}
    for _, e in ipairs(queue) do
        if e.expires > t then keep[#keep + 1] = e else stats.expired = stats.expired + 1; fell[#fell + 1] = e end
    end
    queue = keep
    for _, e in ipairs(fell) do lose(e) end
    if #queue == 0 then
        held = false   -- nothing polls the lockdown any more; ns.CommHeld asks the client itself
        stopTicker()
        return
    end
    if held and not force and t - lockCheckedAt < LOCK_POLL then return end
    if t < pausedUntil or inPvP() then return end
    lockCheckedAt = t
    held = lockedNow()
    if held then return end
    refill()
    while true do
        local i = pick()
        if not i then break end
        if not attempt(i) then break end
    end
    if #queue == 0 then stopTicker() end
end

-- Puts entries into the queue (above 200 the oldest data part, then the oldest control message falls out) and sends what may go.
local function enqueue(entries, key)
    if key then
        local keep, at = {}, nil
        for _, q in ipairs(queue) do
            if q.key == key then
                at = at or #keep + 1
            else
                keep[#keep + 1] = q
            end
        end
        queue = keep
        if at and #entries == 1 and not entries[1].first then
            table.insert(queue, at, entries[1])
            entries = {}
        end
    end
    for _, e in ipairs(entries) do
        if e.first then
            -- the higher rank before the lower, each in its order: a roll's start (2) never waits behind an SR round (1)
            local at = 1
            while queue[at] and (queue[at].first or 0) >= e.first do at = at + 1 end
            table.insert(queue, at, e)
        else
            queue[#queue + 1] = e
        end
    end
    local fell = {}
    while #queue > MAX_QUEUE do
        -- the oldest entry of lowest priority, else the oldest data part, else the oldest message that does not go
        -- first (a round's start sits at the front: it must not be the one that falls, F-338)
        local drop
        for i, q in ipairs(queue) do
            if q.low then drop = i break end
        end
        for i, q in ipairs(queue) do
            if drop then break end
            if q.prefix == PREFIX_DATA then drop = i break end
        end
        for i, q in ipairs(queue) do
            if drop then break end
            if not q.first then drop = i break end
        end
        fell[#fell + 1] = table.remove(queue, drop or 1)
        stats.dropped = stats.dropped + 1
        noteOnce("full", L["Sendeschlange voll, älteste Nachricht verworfen."])
    end
    for _, e in ipairs(fell) do lose(e) end
    startTicker()
    pump(false)
end

local function entry(kind, text, chan, target, opts, desc)
    local t = now()
    local jitter = tonumber(opts.jitter) or 0
    local low = opts.low and true or nil
    return { prefix = prefixOf(kind), text = text, chan = chan, target = target, key = opts.key, kind = kind,
             expires = t + (tonumber(opts.ttl) or (low and LOW_TTL or DEFAULT_TTL)), ready = t + (jitter > 0 and math.random() * jitter or 0),
             tries = 0, desc = desc, low = low, when = type(opts.when) == "function" and opts.when or nil,
             sent = type(opts.sent) == "function" and opts.sent or nil, anyone = opts.anyone and true or nil,
             first = opts.first and (tonumber(opts.first) or 2) or nil, lost = type(opts.lost) == "function" and opts.lost or nil }
end

local function envelope(kind, fields)
    if type(kind) ~= "string" or not kind:match("^%u%u$") then return nil, L["Unbekannte Nachricht."] end
    if type(fields) ~= "table" then return nil, L["Keine Felder."] end
    local parts = {}
    for i, f in ipairs(fields) do
        f = tostring(f)
        if f:find("[%c|]") then return nil, L["Ungültiges Feld."] end
        parts[i] = f
    end
    local text = ns.SYNC_PROTO .. kind .. (#parts > 0 and ("\t" .. table.concat(parts, "\t")) or "")
    if #text > MAX_TEXT then return nil, L["Nachricht zu lang."] end
    return text, parts
end

-- Sends one control message. kind: "HI", "VQ", ...; fields: list of strings; chan "GUILD", "RAID", "PARTY" (only routes D-97, group
-- quest state D-110, group note D-138) or "WHISPER" with target. opts: ttl (s, default 60), key (a waiting entry with the same key is
-- replaced), jitter (random 0 to n s before the first try), low (lowest priority, only while nothing else waits, ttl 120), when (entry
-- waits until it returns true), sent (called once it went), first (goes before every waiting message that does not, F-338; 1 instead of true: behind those with true, the SR round's, F-385), lost (called
-- once when it falls without going out: expired, dropped, refused, F-338), anyone (a whisper outside group and guild: only Feedback's FB and FA, D-61, and the finds' UH, UW and UK, D-259).
function ns.CommSend(kind, fields, chan, target, opts)
    if not available then return nil, L["Addon-Nachrichten sind nicht verfügbar."] end
    if kind == "BL" then return nil, L["Daten gehen über CommSendBlob."] end
    if ns.GuildDataKind(kind) and not ns.GuildDataReady() then return nil, L["Keine Gilde."] end
    local text, parts = envelope(kind, fields)
    if not text then return nil, parts end
    local ok, why = channelOk(chan, target, opts and opts.anyone)
    if not ok then return nil, why end
    enqueue({ entry(kind, text, chan, target, opts or {}, ns.Get("sync.debug") and describe(kind, parts) or nil) }, opts and opts.key)
    return true
end

-- Other loot addons' prefixes (D-209, docs/specs/2026-12-08-probe-und-fremde-loot-addons.md): used only by ForeignRoll.lua and
-- ForeignCouncil.lua, registered only while their switch is on. Their parts go through this queue (lockdown hold, throttle,
-- channel checks), one token bucket each.

-- Registers prefix for reading and writing (on) or stops reading it (off; the client keeps it until /reload). Returns true when the client took it.
function ns.CommForeign(prefix, on, handler)
    if type(prefix) ~= "string" or prefix == PREFIX_CTRL or prefix == PREFIX_DATA then return nil end
    local f = foreign[prefix] or {}
    foreign[prefix] = f
    if handler then f.handler = handler end
    if not on then f.on = nil return true end
    if not available then return nil end
    if not f.registered then
        local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, prefix)
        result = ns.Plain(result)
        prefixResults[#prefixResults + 1] = { prefix = prefix, ok = ok, result = result }
        if not ok or (result ~= 0 and result ~= 1 and result ~= true) then return nil end
        f.registered = true
    end
    f.on = true
    msgTokens[prefix] = msgTokens[prefix] or MSG_BURST
    return true
end

-- Queues the parts of one message of another loot addon on prefix (ns.CommForeign): chan "RAID", "PARTY" or "WHISPER" with target; opts.ttl, opts.key as CommSend. Every part keeps its place.
function ns.CommSendForeign(prefix, parts, chan, target, opts)
    local f = foreign[prefix]
    if not available or not f or not f.on then return nil, L["Addon-Nachrichten sind nicht verfügbar."] end
    if type(parts) ~= "table" or #parts == 0 or #parts > 40 then return nil, L["Nachricht zu lang."] end
    if chan == "GUILD" then return nil, L["Dieser Kanal wird nicht benutzt."] end
    local ok, why = channelOk(chan, target)
    if not ok then return nil, why end
    opts = opts or {}
    local entries = {}
    for i, text in ipairs(parts) do
        if type(text) ~= "string" or #text > 255 then return nil, L["Nachricht zu lang."] end
        local e = entry("XX", text, chan, target, opts, ("%s %d/%d"):format(prefix, i, #parts))
        e.prefix, e.key = prefix, nil
        entries[i] = e
    end
    if opts.key then ns.CommCancel(opts.key) end
    for _, e in ipairs(entries) do e.key = opts.key end
    enqueue(entries, nil)
    return true
end

-- Drops the waiting messages sent with opts.key key (e.g. the guild queue's QW on entering a battleground, F-227). Returns how many went.
function ns.CommCancel(key)
    local n = 0
    for i = #queue, 1, -1 do
        if queue[i].key == key then
            table.remove(queue, i)
            n = n + 1
        end
    end
    return n
end

-- The blob counter starts from the clock, not 1: receivers remember a finished set (art:key:seq) for DONE_KEEP s, so a
-- counter from 1 after a quick /reload would repeat a recent id and be dropped as a late double. The clock moves ten steps a second.
local seq = math.floor((GetTime() or 0) * 10) % 999999

-- Packs tbl, cuts it into parts and queues them. art "SP", "SO", "OP", "DK", "CK", "LC", "KS", "PK", "SR", "RN", "AG" or "JC"; key the raid key
-- (DK: bucket key; CK: "0000-00-00:<kind * 100 + bucket + 1>"; PK: "0000-00-01:<request number>"; SR: "<list date>:<import epoch>";
-- RN: "<date>:<note id>"). opts as CommSend. Returns true and the number of parts and bytes.
function ns.CommSendBlob(art, key, tbl, chan, target, opts)
    if not available then return nil, L["Addon-Nachrichten sind nicht verfügbar."] end
    if not BLOB_ARTS[art] then return nil, L["Unbekannte Datenart."] end
    if not isKey(key) then return nil, L["Ungültiger Raid-Schlüssel."] end
    if ns.GuildDataKind(art) and not ns.GuildDataReady() then return nil, L["Keine Gilde."] end
    local ok, why = channelOk(chan, target, art == "UK" and opts and opts.anyone)
    if not ok then return nil, why end
    local packed, err = ns.CommPack(tbl)
    if not packed then return nil, err end
    local chunks = ns.CommChunks(packed)
    if #chunks > (ART_PARTS[art] or MAX_PARTS) then return nil, L["Daten zu groß."] end
    seq = seq % 999999 + 1
    opts = opts or {}
    local list, bytes, debug = {}, 0, ns.Get("sync.debug")
    for i, c in ipairs(chunks) do
        local fields = { art, key, tostring(seq), tostring(i), tostring(#chunks), c }
        list[i] = entry("BL", ns.SYNC_PROTO .. "BL\t" .. table.concat(fields, "\t"), chan, target, opts, debug and describe("BL", fields) or nil)
        bytes = bytes + cost(list[i])
    end
    enqueue(list, opts.key)
    return true, #chunks, bytes
end

-- The restriction changed: read the state after the dispatch (it is not final during it).
ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
    C_Timer.After(0, function()
        if #queue > 0 then pump(true) else held = false end
    end)
end)

-- Receiving
local handlers, blobHandlers = {}, {}

function ns.CommOn(kind, fn)
    handlers[kind] = handlers[kind] or {}
    table.insert(handlers[kind], fn)
end

function ns.CommOnBlob(art, fn)
    blobHandlers[art] = blobHandlers[art] or {}
    table.insert(blobHandlers[art], fn)
end

local function run(list, ...)
    for _, fn in ipairs(list or {}) do
        local ok, err = pcall(fn, ...)
        if not ok then report(err) end
    end
end

-- per sender (lower case): { times = { t }, bytes = { { t, n } }, ignoreUntil, kinds = { kind -> t },
-- last = the time of its latest message }
local senders = {}
-- A sender silent for 10 minutes without an open part set is forgotten: every limit it held (at most 5 minutes) has run out.
local SENDER_IDLE, SENDER_SWEEP = 600, 60
local sendersSweptAt = 0

local function senderState(key)
    local t = now()
    if t - sendersSweptAt >= SENDER_SWEEP then
        sendersSweptAt = t
        for k, x in pairs(senders) do
            if t - (x.last or 0) > SENDER_IDLE and #x.sets == 0 then senders[k] = nil end
        end
    end
    local s = senders[key]
    if not s then
        s = { times = {}, bytes = {}, kinds = {}, sets = {}, done = {} }
        senders[key] = s
    end
    s.last = t
    return s
end

-- Whether a message of n bytes from this sender is still within its limits.
local function withinLimits(s, sender, n)
    local t = now()
    if s.ignoreUntil and t < s.ignoreUntil then return false end
    local times, bytes, total = {}, {}, 0
    for _, at in ipairs(s.times) do
        if t - at < RECV_WINDOW then times[#times + 1] = at end
    end
    for _, b in ipairs(s.bytes) do
        if t - b[1] < BYTE_WINDOW then bytes[#bytes + 1] = b; total = total + b[2] end
    end
    times[#times + 1] = t
    bytes[#bytes + 1] = { t, n }
    total = total + n
    s.times, s.bytes = times, bytes
    if #times > RECV_MAX or total > BYTE_MAX then
        s.ignoreUntil = t + IGNORE_FOR
        s.times, s.bytes = {}, {}
        debugLine(L["%s sendet zu viel, 60 s ignoriert."]:format(sender), true)
        return false
    end
    return true
end

-- the reasons of bad() as shown (a message kind such as "HI" shows as it is)
local BAD_REASONS = { Daten = L["Daten"], Absender = L["Absender"], Teile = L["Teile"], Grenze = L["Grenze"],
                      Umschlag = L["Umschlag"], ["Präfix"] = L["Präfix"], Kanal = L["Kanal"] } -- l10n-ok: the reasons as keys

local function bad(reason)
    stats.bad = stats.bad + 1
    noteOnce("bad:" .. reason, L["Ungültige Nachricht verworfen (%s)."]:format(BAD_REASONS[reason] or reason))
end

-- Drops part sets without a new part for 30 s and announces the loss.
local function sweep()
    local t = now()
    for _, s in pairs(senders) do
        local keep = {}
        for _, set in ipairs(s.sets) do
            if t - set.last >= SET_TTL then
                ns.Fire("COMM_BLOB_LOST", set.sender, set.art, set.key)
            else
                keep[#keep + 1] = set
            end
        end
        s.sets = keep
        for id, at in pairs(s.done) do
            if t - at >= DONE_KEEP then s.done[id] = nil end
        end
    end
end

-- One timer for all open sets: fires when the oldest would be lost and re-arms (one timer per part would stack up to 60 per blob).
local sweepArmed = false
local function armSweep()
    if sweepArmed then return end
    local first
    for _, s in pairs(senders) do
        for _, set in ipairs(s.sets) do
            if not first or set.last < first then first = set.last end
        end
    end
    if not first then return end
    sweepArmed = true
    C_Timer.After(math.max(0.5, first + SET_TTL + 0.5 - now()), function()
        sweepArmed = false
        sweep()
        armSweep()
    end)
end

local function dropSet(s, set)
    for j, x in ipairs(s.sets) do if x == set then table.remove(s.sets, j) break end end
end

-- A finished set: unpacked only for a member of the own guild (the roster may have to be read first), then handed to the handlers of its kind.
local function finishSet(s, sender, name, set)
    local text = table.concat(set.parts, "", 1, set.n)
    local function unpack()
        local tbl, why = ns.CommUnpack(text)
        if not tbl then
            -- a small text that unpacks to a huge one is no accident: nothing packed of this sender is read for ten minutes
            if why == "big" then s.outsider, s.sets = now() + BIG_FOR, {} end
            bad("Daten")
            return
        end
        run(blobHandlers[set.art], sender, tbl, set.chan, set.key)
    end
    -- finds for the author come from strangers: only the answer to his own open question (F-356, D-259)
    if set.art == "UK" then
        if ns.Finds and ns.Finds.Expects(sender, set.key) then unpack() else bad("Absender") end
        return
    end
    ns.TrustWait(name, "member", function(ok)
        if ok then unpack() else bad("Absender") end
    end)
end

-- Whether a part set of kind art for raid key from the raw sender is coming in right now.
function ns.CommIncoming(sender, art, key)
    local s = type(sender) == "string" and senders[sender:lower()]
    if not s then return false end
    sweep()
    for _, set in ipairs(s.sets) do
        if set.art == art and set.key == key then return true end
    end
    return false
end

local function onPart(s, sender, name, f, chan)
    local art, key, n, i = f[1], f[2], tonumber(f[5]), tonumber(f[4])
    local id = art .. ":" .. key .. ":" .. f[3]
    sweep()
    if s.done[id] then return end
    local set
    for _, x in ipairs(s.sets) do
        if x.id == id then set = x break end
    end
    if set and set.n ~= n then
        dropSet(s, set)
        ns.Fire("COMM_BLOB_LOST", set.sender, set.art, set.key)
        bad("Teile")
        return
    end
    if not set then
        if #s.sets >= SETS_PER_SENDER then
            local oldest = 1
            for j, x in ipairs(s.sets) do if x.last < s.sets[oldest].last then oldest = j end end
            local lost = table.remove(s.sets, oldest)
            -- a listener that asks again on a loss must hear of this one too
            ns.Fire("COMM_BLOB_LOST", lost.sender, lost.art, lost.key)
        end
        set = { id = id, art = art, key = key, n = n, parts = {}, got = 0, bytes = 0, sender = sender, chan = chan }
        s.sets[#s.sets + 1] = set
    end
    set.last = now()
    armSweep()
    if not set.parts[i] then
        local parts, bytes = 0, 0
        for _, x in ipairs(s.sets) do parts, bytes = parts + x.got, bytes + (x.bytes or 0) end
        if parts + 1 > OPEN_PARTS or bytes + #f[6] > OPEN_BYTES then
            dropSet(s, set)
            ns.Fire("COMM_BLOB_LOST", set.sender, set.art, set.key)
            bad("Grenze")
            return
        end
        set.parts[i] = f[6]
        set.got = set.got + 1
        set.bytes = set.bytes + #f[6]
    end
    if set.got < n then return end
    dropSet(s, set)
    s.done[id] = now()
    finishSet(s, sender, name, set)
end

local function onMessage(prefix, text, chan, sender)
    if prefix ~= PREFIX_CTRL and prefix ~= PREFIX_DATA then
        local f = foreign[prefix]
        if not (f and f.on and f.handler and available) then return end
        text, chan, sender = ns.Plain(text), ns.Plain(chan), ns.Plain(sender)
        if type(text) ~= "string" or type(chan) ~= "string" or type(sender) ~= "string" or sender == "" then return end
        if chan ~= "RAID" and chan ~= "PARTY" and chan ~= "WHISPER" then return end
        if isSelf(sender) then return end
        stats.foreign = (stats.foreign or 0) + 1
        local ok, err = pcall(f.handler, text, chan, sender)
        if not ok then report(err) end
        return
    end
    if not available then return end
    text, chan, sender = ns.Plain(text), ns.Plain(chan), ns.Plain(sender)
    if type(text) ~= "string" or type(chan) ~= "string" or type(sender) ~= "string" or sender == "" then
        stats.bad = stats.bad + 1
        return
    end
    if isSelf(sender) then return end
    local s = senderState(sender:lower())
    if not withinLimits(s, sender, #text) then
        stats.limited = stats.limited + 1
        return
    end
    local proto, kind, rest = text:match("^(%d)(%u%u)(.*)$")
    proto = tonumber(proto)
    if not proto then return bad("Umschlag") end
    if proto > ns.SYNC_PROTO then return end
    if proto < ns.SYNC_MIN_PROTO then return end
    if prefixOf(kind) ~= prefix then return bad("Präfix") end -- l10n-ok: a reason key, shown via BAD_REASONS
    local fields = {}
    if rest ~= "" then
        if rest:sub(1, 1) ~= "\t" then return bad("Umschlag") end
        for field in (rest:sub(2) .. "\t"):gmatch("([^\t]*)\t") do fields[#fields + 1] = field end
    end
    local check = VALID[kind]
    if not check or not check(fields) then return bad(kind) end
    ns.NoteSender(sender)
    if ns.GuildDataKind(kind == "BL" and fields[1] or kind) and not ns.GuildDataReady() then return end
    stats.received = stats.received + 1
    if ns.Get("sync.debug") then debugLine("< " .. sender .. " " .. describe(kind, fields)) end
    local gapKey = (kind == "RQ" and fields[5] == "G") and "RQG" or (kind == "QW" and queueNews(fields)) and "QWP"
        or (kind == "BQ" and fields[1]:sub(1, 1) ~= "?") and "BQL"
        -- F-240: the whispered answer to a PH (a 4th field) has its own gap beside the guild's announcement
        or (kind == "PV" and fields[4] ~= nil) and "PVW" or kind
    local gap = KIND_GAP[gapKey]
    if gap then
        local t = now()
        if s.kinds[gapKey] and t - s.kinds[gapKey] < gap then return end
        s.kinds[gapKey] = t
    end
    local keyed = KEYED_GAP[kind]
    if keyed then
        -- a guild order per id and revision: a newer state of one order is never held back by the older one
        local t, k = now(), kind .. ":" .. fields[1] .. (kind == "OA" and ":" .. tostring(fields[2])
            or kind == "OR" and ":" .. tostring(fields[2]) .. ":" .. tostring(fields[3])
            or kind == "OX" and ":" .. tostring(fields[2]) or "")
        s.keyed = s.keyed or { n = 0, at = {} }
        if s.keyed.at[k] and t - s.keyed.at[k] < keyed then return end
        if not s.keyed.at[k] then
            if s.keyed.n >= KEYED_MAX then
                local keep, n = {}, 0
                for key, at in pairs(s.keyed.at) do
                    if t - at < KEYED_GAP_MAX then keep[key], n = at, n + 1 end
                end
                s.keyed.at, s.keyed.n = keep, n
                if n >= KEYED_MAX then return end
            end
            s.keyed.n = s.keyed.n + 1
        end
        s.keyed.at[k] = t
    end
    if kind == "BL" then
        if not ns.CommPacking() then return end
        if chan ~= "RAID" and chan ~= "WHISPER" then return bad("Kanal") end
        if s.outsider and now() < s.outsider then return end
        if fields[1] == "UK" then
            if chan ~= "WHISPER" or not (ns.Finds and ns.Finds.Expects(sender, fields[2])) then return bad("Absender") end
            return onPart(s, sender, sender, fields, chan)
        end
        local trusted = ns.TrustName(sender)
        local name = trusted or sender
        local member = ns.IsVerifiedMember(name)
        if member == false or (member and not trusted) then
            s.outsider, s.sets = now() + OUTSIDER_FOR, {}
            return bad("Absender")
        end
        return onPart(s, sender, name, fields, chan)
    end
    run(handlers[kind], sender, fields, chan, text)
end

ns.OnEvent("CHAT_MSG_ADDON", onMessage)

-- A player went offline (2.94.1): whispers to the name in the queue go, new ones wait GONE_FOR s (a message from the name ends that),
-- and the server's "no player named ... online" line for a name Amisia whispered within OFFLINE_KEEP stays out of the chat.
local function lineName(text, global)
    text = ns.Plain(text)
    local pattern = type(text) == "string" and ns.TemplatePattern(rawget(_G, global)) or nil
    local name = pattern and text:match(pattern)
    return name and nameKey(ns.TemplateName(name) or name) or nil
end

local function dropWhispers(k)
    local fell = {}
    for i = #queue, 1, -1 do
        local e = queue[i]
        if e.chan == "WHISPER" and nameKey(e.target) == k then
            stats.dropped = stats.dropped + 1
            fell[#fell + 1] = table.remove(queue, i)
        end
    end
    for _, e in ipairs(fell) do lose(e) end
end

-- Whether a system line is the server's answer to a whisper of Amisia's to an offline player; and that name's key (lower case, no realm; F-221).
function ns.CommOfflineLine(text)
    local k = lineName(text, "ERR_CHAT_PLAYER_NOT_FOUND_S")
    local at = k and whisperedAt[k]
    return at ~= nil and GetTime() - at <= OFFLINE_KEEP, k
end

ns.OnEvent("CHAT_MSG_SYSTEM", function(text)
    local k = lineName(text, "ERR_FRIEND_OFFLINE_S")
    if not k then
        local offline, key = ns.CommOfflineLine(text)
        if offline then k = key end
    end
    if not k then return end
    goneAt[k] = GetTime()
    dropWhispers(k)
end)
-- a message from the name: it is back
ns.OnEvent("CHAT_MSG_ADDON", function(_, _, _, sender)
    if next(goneAt) == nil then return end
    local k = nameKey(sender)
    if k then goneAt[k] = nil end
end)

do
    local add = rawget(_G, "ChatFrame_AddMessageEventFilter")
    local util = rawget(_G, "ChatFrameUtil")
    if type(add) ~= "function" and type(util) == "table" then add = util.AddMessageEventFilter end
    if type(add) == "function" then
        pcall(add, "CHAT_MSG_SYSTEM", function(_, _, text)
            local ok, ours = pcall(ns.CommOfflineLine, text)
            return ok and ours or false
        end)
    end
end

-- Settings and the sync command
-- The "sync" settings section; later parts add their items to SYNC_SETTINGS.items and register it
-- again.
ns.SYNC_SETTINGS = { key = "sync", label = L["Sync und Version"], order = 85, group = "amisia", pages = { "about", "versions" }, items = {
    { key = "sync.enabled", type = "toggle", label = L["Raid-Stand mit anderen Amisia-Clients abgleichen"], default = true,
      tip = L["Nur Vergaben, Plus-Eins, Ersatzbank und Bosskills des laufenden Raids; die Lootleitung hält den Stand. Anmeldungen, Gildenbank und das übrige Teilen haben eigene Schalter."] },
    { key = "sync.debug", type = "toggle", label = L["Sync-Nachrichten im Chat (Fehlersuche)"], default = false, expert = true, tip = L["Schreibt jede Sync-Nachricht in den Chat. Nur zur Fehlersuche."] },
} }
ns.RegisterSettings(ns.SYNC_SETTINGS)

-- /amisia sync <word>: parts register their words here.
local syncWords = {}
function ns.RegisterSyncCommand(word, fn) syncWords[word] = fn end

local SYNC_USAGE = L["[jetzt|an|aus|raenge|debug|selbsttest]"]
-- the English sub-words (they work in every language)
local SYNC_EN = { now = "jetzt", on = "an", off = "aus", ranks = "raenge", selftest = "selbsttest" } -- l10n-ok: the registered sub-words

ns.RegisterSlash("sync", { args = SYNC_USAGE, desc = L["Stand des Abgleichs"], run = function(rest)
    local word, more = (rest or ""):match("^(%S*)%s*(.-)$")
    word = (word or ""):lower()
    if not syncWords[word] and SYNC_EN[word] then word = SYNC_EN[word] end
    if word == "" then
        if not available then
            ns.msg(L["Addon-Nachrichten sind nicht verfügbar."])
            return
        end
        if syncWords[""] then return syncWords[""](more) end
        ns.msg(L["Sync %s · %d Nachrichten warten%s."]:format(ns.Get("sync.enabled") ~= false and L["an"] or L["aus"],
            #queue, ns.CommHeld() and L[" (Sperre)"] or ""))
        return
    end
    local fn = syncWords[word]
    if not fn then
        ns.msg(L["Aufruf: /amisia sync %s"]:format(SYNC_USAGE))
        return
    end
    fn(more)
end })

ns.RegisterSyncCommand("debug", function()
    if not ns.Get("ui.expert") then
        ns.msg(L["Nur im Expertenmodus."])
        return
    end
    local on = not ns.Get("sync.debug")
    ns.Set("sync.debug", on)
    ns.msg(on and L["Sync-Fehlersuche an."] or L["Sync-Fehlersuche aus."])
end)
end)
