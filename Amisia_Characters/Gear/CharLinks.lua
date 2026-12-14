-- The characters of the player's other accounts (F-305, D-229, spec docs/specs/2026-12-14-charaktere-mehrere-accounts.md):
-- what Amisia keeps of them, what it gives them, and the code that carries it by hand. SavedVariables belong to one
-- account, so the accounts hand each other their own characters: by whisper once they are paired (Gear/CharSync.lua), or
-- as a text to copy here and paste there.
--
-- AmisiaDB.charLinks = { v = 1, id = this account's own mark (8 hex), list = { [id] = { label, at = epoch of its newest
--   whole state, via = "code"/"sync", key = 16 hex while paired, since = epoch of the pairing, hidden = { [name] = true },
--   list = { [full name] = rec } } } }. A rec has the fields of AmisiaDB.chars' entries (Gear/Chars.lua) and what the
--   core keeps of an own character: il, guild, profs = "skill:rank:maximum,...", ids = "instance:difficulty:reset:kills:
--   bosses,..." ("" none, nil unknown), cds = "spell:ready from,...", and h = the sender's checksum of it (8 hex).
--   At most LIM.accounts accounts with LIM.chars characters each.
-- It is never in AmisiaDB.account, raidcheck or prof.cd: the guild hears of the own account's characters only.
--
-- The code: "AmisiaChars1;" and packed parts between ";": the head { v, id, t = epoch, n = characters }, then one part
-- { n = name, c = rec, h } per character. It is packed, not encrypted, and holds no key.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local C = ns.Chars

local K = {}
ns.CharLinks = K

local LIM = {
    accounts = 10,
    chars = 50,
    label = 24,          -- bytes of an account's name
    code = 600000,       -- characters of a pasted code
    ids = 12, cds = 8, profs = 12,
}
K.LIM = LIM
local PREFIX = "AmisiaChars1"

-- what is taken from an entry of AmisiaDB.chars, in the order of the checksum
local FIELDS = { "guid", "realm", "faction", "race", "class", "level", "money", "xp", "xpMax", "rested", "resting", "zone",
    "dur", "durAvg", "free", "slots", "bags", "bank", "worn", "bankAt", "mailAt", "mailMore" }

local function now() return math.floor(time()) end
local function whole(v, lo, hi)
    v = tonumber(v)
    return v and v == math.floor(v) and v >= lo and v <= hi and v or nil
end
local function isHex(v, n) return type(v) == "string" and #v == n and v:find("^%x+$") ~= nil end
local function validName(v)
    return type(v) == "string" and v ~= "" and #v <= 48 and not v:find("[%c,:|%d]") and ns.FullName(v) == v
end

function K.Hex(n)
    local out = {}
    for i = 1, n do out[i] = ("%x"):format(math.random(0, 15)) end
    return table.concat(out)
end

-- An account's name as typed: no bars or control characters, at most LIM.label bytes, whole letters.
function K.CleanLabel(v)
    if type(v) ~= "string" then return nil end
    v = v:gsub("[%c|]", ""):match("^%s*(.-)%s*$")
    if #v > LIM.label then
        v = v:sub(1, LIM.label)
        -- a letter cut in the middle: its first bytes go too
        v = v:gsub("[\192-\255][\128-\191]*$", function(tail)
            local b = tail:byte()
            local need = b >= 240 and 4 or b >= 224 and 3 or 2
            return #tail >= need and tail or ""
        end):match("^%s*(.-)%s*$")
    end
    return v ~= "" and v or nil
end

---------------------------------------------------------------------------
-- The saved table
---------------------------------------------------------------------------
local function root(create)
    local db = AmisiaDB
    if type(db) ~= "table" then return nil end
    local d = db.charLinks
    if type(d) ~= "table" then
        if not create then return nil end
        d = { v = 1, list = {} }
        db.charLinks = d
    end
    if type(d.list) ~= "table" then d.list = {} end
    return d
end
local function list() local d = root(false) return d and d.list or {} end

local function changed()
    C.Touch()
    ns.Fire("CHAR_LINKS")
end

-- This account's own mark, made at the first need. K.NewId: another one (a copied SavedVariables folder gives two
-- accounts the same).
function K.Id()
    local d = root(true)
    if not d then return nil end
    if not isHex(d.id, 8) then d.id = K.Hex(8) end
    return d.id
end
-- The pairings of the old one go: the folder was copied with their keys, which are the other account's.
function K.NewId()
    local d = root(true)
    if not d then return nil end
    d.id = K.Hex(8)
    for _, a in pairs(d.list) do a.key, a.since = nil, nil end
    changed()
    return d.id
end

---------------------------------------------------------------------------
-- One character: out of a row of ns.Chars, its checksum, and the check of a received or saved one
---------------------------------------------------------------------------
local function ownRec(r)
    local e = r.e or {}
    local rec = { at = math.max(r.at or 0, e.at or 0) }
    for _, k in ipairs(FIELDS) do rec[k] = e[k] end
    rec.guid = rec.guid or r.guid
    rec.class, rec.level, rec.il, rec.guild = r.class, r.level, r.il, r.guild
    if type(e.mail) == "table" then rec.mail = C.Mail(e) end
    local parts = {}
    for _, p in ipairs(r.profs or {}) do parts[#parts + 1] = ("%d:%d:%d"):format(p.skill, p.rank, p.max) end
    if #parts > 0 then rec.profs = table.concat(parts, ",") end
    if r.ids then
        parts = {}
        for _, x in ipairs(r.ids) do
            parts[#parts + 1] = ("%d:%d:%d:%d:%d"):format(x.m, x.d or 0, x.r, x.k or 0, x.t or 0)
        end
        table.sort(parts)
        rec.ids = table.concat(parts, ",")
    end
    parts = {}
    for _, l in ipairs(r.cds or {}) do parts[#parts + 1] = ("%d:%d"):format(l.spell, l.at) end
    table.sort(parts)
    if #parts > 0 then rec.cds = table.concat(parts, ",") end
    return rec
end

-- 8 hex over everything a rec holds; its time only by ten minutes, so "last seen" moves on without a message a minute.
local function hashOf(rec)
    local parts = { tostring(math.floor((rec.at or 0) / 600)) }
    for _, k in ipairs(FIELDS) do parts[#parts + 1] = tostring(rec[k]) end
    for _, k in ipairs({ "il", "guild", "profs", "ids", "cds" }) do parts[#parts + 1] = tostring(rec[k]) end
    for _, m in ipairs(rec.mail or {}) do parts[#parts + 1] = m[1] .. "/" .. m[2] .. "/" .. m[3] end
    return ns.Checksum(table.concat(parts, "\n")):sub(9, 16)
end

-- What this account gives: { { name, c = rec, h } } by name, the hidden characters left out.
-- Kept until the rows of ns.Chars are built again.
local own, ownOf
function K.Own()
    local rows, stamp = C.Own()
    if own and ownOf == stamp then return own end
    local out = {}
    for _, r in ipairs(rows) do
        if #out < LIM.chars then
            local rec = ownRec(r)
            out[#out + 1] = { name = r.name, c = rec, h = hashOf(rec) }
        end
    end
    own, ownOf = out, stamp
    return out
end

-- A list "a:b:c,..." of n whole numbers each, what does not fit left out, at most max entries.
local function cleanList(v, n, max)
    if type(v) ~= "string" or #v > 1000 then return nil end
    local pattern = "^" .. ("(%d+):"):rep(n - 1) .. "(%d+)$"
    local out = {}
    for part in v:gmatch("[^,]+") do
        if #out < max and #part <= 60 and part:find(pattern) then out[#out + 1] = part end
    end
    return table.concat(out, ",")
end

-- A rec from another client or the saved file as a fresh table with known fields in their bounds; nil without a time.
function K.CleanRec(v, t)
    if type(v) ~= "table" or not whole(v.at, 0, 1e11) then return nil end
    t = t or now()
    local e = { at = v.at, mail = type(v.mail) == "table" and v.mail or nil }
    for _, k in ipairs(FIELDS) do
        -- the checks of Chars.lua look at numbers, texts and flags; a table is none of them
        if type(v[k]) ~= "table" then e[k] = v[k] end
    end
    C.CleanEntry(e, t)
    e.il = whole(v.il, 1, 999)
    e.guild = type(v.guild) == "string" and v.guild ~= "" and #v.guild <= 64 and not v.guild:find("[%c|]") and v.guild or nil
    e.profs = cleanList(v.profs, 3, LIM.profs)
    e.ids = cleanList(v.ids, 5, LIM.ids)
    e.cds = cleanList(v.cds, 2, LIM.cds)
    e.h = isHex(v.h, 8) and v.h or nil
    return e
end

---------------------------------------------------------------------------
-- The accounts
---------------------------------------------------------------------------
function K.Get(id) return list()[id] end
function K.Label(id) local a = list()[id] return a and a.label or nil end

-- { { id, label, at, via, paired, n, money } }, by name; money: what ns.Chars.Money counts of it (a character known from
-- two accounts stands in one of them, a hidden one nowhere).
function K.Accounts()
    local out, money = {}, {}
    for _, r in ipairs(C.All()) do
        if r.account then money[r.account] = (money[r.account] or 0) + (r.e.money or 0) end
    end
    for id, a in pairs(list()) do
        local n = 0
        for _ in pairs(a.list) do n = n + 1 end
        out[#out + 1] = { id = id, label = a.label, at = a.at, via = a.via, paired = a.key ~= nil, n = n, money = money[id] or 0 }
    end
    table.sort(out, function(x, y)
        if x.label ~= y.label then return x.label < y.label end
        return x.id < y.id
    end)
    return out
end

-- The first free "Account 2", "Account 3", ... (this one is the first).
local function freeLabel()
    local taken = {}
    for _, a in pairs(list()) do taken[a.label] = true end
    for i = 2, LIM.accounts + 2 do
        local s = L["Account %d"]:format(i)
        if not taken[s] then return s end
    end
end

-- The account id, made when it is new; nil and the reason with too many.
local function account(id)
    local d = root(true)
    if not d then return nil end
    local a = d.list[id]
    if a then return a end
    local n = 0
    for _ in pairs(d.list) do n = n + 1 end
    if n >= LIM.accounts then return nil, L["Mehr als %d Accounts gehen nicht. Entferne erst einen."]:format(LIM.accounts) end
    a = { label = freeLabel(), list = {} }
    d.list[id] = a
    return a
end

function K.Rename(id, label)
    local a = list()[id]
    label = K.CleanLabel(label)
    if not a or not label then return false end
    a.label = label
    changed()
    return true
end

function K.Remove(id)
    if not list()[id] then return false end
    list()[id] = nil
    changed()
    return true
end

-- The pairing (Gear/CharSync.lua): the account with its key, and its end (what is known stays).
function K.Pair(id, key)
    if not isHex(id, 8) or not isHex(key, 16) then return nil end
    local a, why = account(id)
    if not a then return nil, why end
    a.key, a.since = key, now()
    changed()
    return a
end
function K.Unpair(id)
    local a = list()[id]
    if not a or not a.key then return false end
    a.key, a.since = nil, nil
    changed()
    return true
end
function K.ByKey(key)
    if not isHex(key, 16) then return nil end
    for id, a in pairs(list()) do
        if a.key == key then return id, a end
    end
    return nil
end

function K.SetHidden(name, on)
    for _, a in pairs(list()) do
        if a.list[name] then
            a.hidden = a.hidden or {}
            a.hidden[name] = on and true or nil
            if next(a.hidden) == nil then a.hidden = nil end
        end
    end
    changed()
end

-- Takes one character of an account: true when it is new or newer than what is known. force: the account itself says so
-- (the exchange), whatever the times. quiet: the caller tells the change.
function K.Put(id, name, rec, quiet, force)
    local a = list()[id]
    if not a or not validName(name) then return false end
    rec = K.CleanRec(rec)
    if not rec then return false end
    local old = a.list[name]
    if old and old.at > rec.at and not force then return false end
    if not old then
        local n = 0
        for _ in pairs(a.list) do n = n + 1 end
        if n >= LIM.chars then return false end
    end
    a.list[name] = rec
    if not quiet then changed() end
    return true
end

-- The whole state of an account is known as of t: the characters not in keep ({ [name] = true }) are gone there.
function K.Complete(id, keep, t, via)
    local a = list()[id]
    if not a then return end
    local any = a.via ~= via
    for name in pairs(a.list) do
        if not keep[name] then
            a.list[name] = nil
            if a.hidden then a.hidden[name] = nil end
            any = true
        end
    end
    a.at, a.via = math.min(t or now(), now()), via
    if any then changed() else ns.Fire("CHAR_LINKS") end
end

---------------------------------------------------------------------------
-- The rows for ns.Chars.All
---------------------------------------------------------------------------
local function numbers(v, pattern)
    local out = {}
    for a, b, c, d, e in tostring(v or ""):gmatch(pattern) do
        out[#out + 1] = { tonumber(a), tonumber(b), tonumber(c), tonumber(d), tonumber(e) }
    end
    return out
end

-- Every character of the other accounts as a row of C.All, with account (the id) and label; known from two accounts
-- (lost SavedVariables give an account a new mark): the newer one, equally old the account heard of last.
function K.Rows(t)
    t = t or now()
    local by, out = {}, {}
    local function newer(rec, id, a, old)
        if rec.at ~= old.at then return rec.at > old.at end
        local x, y = a.at or 0, K.Get(old.account).at or 0
        if x ~= y then return x > y end
        return id < old.account
    end
    for id, a in pairs(list()) do
        for name, rec in pairs(a.list) do
            local old = by[name]
            if not old or newer(rec, id, a, old) then
                by[name] = { name = name, me = false, e = rec, class = rec.class, level = rec.level, il = rec.il, guild = rec.guild,
                    at = rec.at, realm = rec.realm, faction = rec.faction, hidden = a.hidden and a.hidden[name] or nil,
                    account = id, label = a.label, profs = {}, cds = {} }
            end
        end
    end
    local PC = ns.ProfCooldowns
    for _, r in pairs(by) do
        local rec = r.e
        for _, p in ipairs(numbers(rec.profs, "(%d+):(%d+):(%d+)")) do
            r.profs[#r.profs + 1] = { skill = p[1], rank = p[2], max = p[3] }
        end
        if rec.ids then
            r.ids = {}
            for _, x in ipairs(numbers(rec.ids, "(%d+):(%d+):(%d+):(%d+):(%d+)")) do
                if x[3] > t then r.ids[#r.ids + 1] = { m = x[1], d = x[2], r = x[3], k = x[4], t = x[5] } end
            end
        end
        for _, x in ipairs(PC and numbers(rec.cds, "(%d+):(%d+)") or {}) do
            -- only what this client knows as a cooldown
            local group = PC.Group(x[1])
            if group then r.cds[#r.cds + 1] = { group = group, spell = x[1], label = PC.Label(x[1]), at = x[2] } end
        end
        table.sort(r.cds, function(x, y)
            if x.label ~= y.label then return x.label < y.label end
            return x.spell < y.spell
        end)
        out[#out + 1] = r
    end
    return out
end

---------------------------------------------------------------------------
-- The code
---------------------------------------------------------------------------
-- The text with every own character that is not hidden, and how many; nil and the reason.
function K.Export()
    C.Collect()
    local chars = K.Own()
    if #chars == 0 then return nil, L["Noch keine Charaktere"] end
    local head, why = ns.CommPack({ v = 1, id = K.Id(), t = now(), n = #chars })
    if not head then return nil, why end
    local parts = { PREFIX, head }
    for _, x in ipairs(chars) do
        local p, err = ns.CommPack({ n = x.name, c = x.c, h = x.h })
        if not p then return nil, err end
        parts[#parts + 1] = p
    end
    return table.concat(parts, ";"), #chars
end

-- A pasted code read and checked: { id, t, n, list = { [name] = rec } }; nil and the reason, and true when the code bears
-- this account's own mark (it is its own, or the SavedVariables folder was copied: K.NewId, then read it again).
function K.Read(text)
    if type(text) ~= "string" or #text > LIM.code then return nil, L["Das ist kein Charakter-Code von Amisia."] end
    text = text:gsub("%s+", "")
    if text:sub(1, #PREFIX + 1) ~= PREFIX .. ";" then
        if text:find("^AmisiaChars%d+;") then return nil, L["Der Code kommt von einer neueren Amisia. Aktualisiere erst diesen Account."] end
        return nil, L["Das ist kein Charakter-Code von Amisia."]
    end
    if not ns.CommPacking() then return nil, L["Packen ist auf diesem Client nicht möglich."] end
    local parts = {}
    for p in text:sub(#PREFIX + 2):gmatch("[^;]+") do
        parts[#parts + 1] = p
        if #parts > LIM.chars + 1 then break end
    end
    local broken = L["Der Code ist unvollständig. Kopiere ihn noch einmal ganz."]
    local head = ns.CommUnpack(parts[1] or "")
    local n = head and whole(head.n, 1, LIM.chars)
    if not head or head.v ~= 1 or not isHex(head.id, 8) or not whole(head.t, 1, 1e11) or not n then return nil, broken end
    if head.id == K.Id() then return nil, L["Dieser Code ist von diesem Account. Füge ihn auf deinem anderen Account ein."], true end
    if #parts ~= n + 1 then return nil, broken end
    local t = now()
    local out = { id = head.id, t = math.min(head.t, t), n = n, list = {} }
    for i = 2, n + 1 do
        local p = ns.CommUnpack(parts[i])
        local rec = p and validName(p.n) and type(p.c) == "table" and K.CleanRec(p.c, t)
        if not rec then return nil, broken end
        rec.h = isHex(p.h, 8) and p.h or nil
        out.list[p.n] = rec
    end
    return out
end

-- Takes a read code: the account's name, how many characters are new or newer, and whether the code is older than what is
-- known (then nothing is deleted); nil and the reason.
function K.Apply(info)
    local a, why = account(info.id)
    if not a then return nil, why end
    local n, keep = 0, {}
    local older = (a.at or 0) > info.t
    -- the characters gone there make room first
    for name in pairs(info.list) do keep[name] = true end
    if not older then K.Complete(info.id, keep, info.t, a.key and "sync" or "code") end
    for name, rec in pairs(info.list) do
        -- an older code knows characters that are gone since
        if (not older or a.list[name]) and K.Put(info.id, name, rec, true) then n = n + 1 end
    end
    changed()
    return a.label, n, older
end

---------------------------------------------------------------------------
-- The saved table's check
---------------------------------------------------------------------------
function ns.CharLinksLoaded(db)
    local d = type(db) == "table" and db.charLinks
    if d == nil then return end
    if type(d) ~= "table" then db.charLinks = nil return end
    d.v = 1
    if not isHex(d.id, 8) then d.id = nil end
    local t, n, out = now(), 0, {}
    for id, a in pairs(type(d.list) == "table" and d.list or {}) do
        if isHex(id, 8) and type(a) == "table" and n < LIM.accounts then
            n = n + 1
            local b = { label = K.CleanLabel(a.label) or L["Account %d"]:format(n + 1), at = whole(a.at, 0, 1e11),
                via = (a.via == "code" or a.via == "sync") and a.via or nil, list = {} }
            if b.at then b.at = math.min(b.at, t) end
            if isHex(a.key, 16) then b.key, b.since = a.key, whole(a.since, 0, 1e11) end
            local m = 0
            for name, rec in pairs(type(a.list) == "table" and a.list or {}) do
                rec = validName(name) and K.CleanRec(rec, t)
                if rec and m < LIM.chars then
                    m = m + 1
                    b.list[name] = rec
                    if type(a.hidden) == "table" and a.hidden[name] == true then
                        b.hidden = b.hidden or {}
                        b.hidden[name] = true
                    end
                end
            end
            out[id] = b
        end
    end
    d.list = out
    C.Touch()
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.CharLinksLoaded(AmisiaDB) end
end)
end)
