-- DKP and EPGP as the guild's loot system instead of rolling (the default, left alone here). Design:
-- docs/superpowers/specs/2026-10-08-amisia-dkp-epgp-design.md; since D-282 the addon alone is the source of the standings: the raids'
-- earnings and award costs, the officers' corrections and a start standing. All of it stands in the guild's points book
-- (AmisiaDB.points, PointsBook.lua), which the officers keep alike (D-283); the raids this client keeps are read live. Points belong
-- to the main (ns.MainOf). A raid keeps s.points = { sys, cfg, off, offAt, x, charges }. Pools "D" DKP, "E" EP, "G" GP. Typed or
-- received text is untrusted.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local SYSTEMS = { roll = true, dkp = true, epgp = true }
local NAME_MAX = 48
local MAX_AMOUNT = 999999
local REASON_MAX = 80
local GREY = "|cff8f86a3"

local CFG = {
    raid = { "points.raid", 0, 1000 }, boss = { "points.boss", 0, 1000 }, time = { "points.onTime", 0, 1000 },
    bench = { "points.bench", 0, 1000 }, min = { "points.minBid", 0, 100000 }, step = { "points.bidStep", 1, 10000 },
    price = { "points.price", 0, 100000 }, base = { "points.gpBase", 1, 100000 }, minep = { "points.minEp", 0, 1000000 },
    scale = { "points.gpScale", 1, 100000 }, ref = { "points.gpRef", 1, 1000 }, os = { "points.osPct", 0, 100 },
    seal = { "points.sealed", 0, 1, bool = true }, mode = { "points.dkpMode", words = { bid = true, fixed = true } },
    pub = { "points.pub", 0, 1, bool = true },
}

local SLOT_WEIGHT = {
    INVTYPE_HEAD = 1, INVTYPE_CHEST = 1, INVTYPE_ROBE = 1, INVTYPE_LEGS = 1,
    INVTYPE_SHOULDER = 0.75, INVTYPE_HAND = 0.75, INVTYPE_WAIST = 0.75, INVTYPE_FEET = 0.75, INVTYPE_TRINKET = 0.75,
    INVTYPE_NECK = 0.5, INVTYPE_CLOAK = 0.5, INVTYPE_WRIST = 0.5, INVTYPE_FINGER = 0.5,
    INVTYPE_WEAPON = 1.5, INVTYPE_WEAPONMAINHAND = 1.5, INVTYPE_WEAPONOFFHAND = 1.5, INVTYPE_2HWEAPON = 2,
    INVTYPE_SHIELD = 0.5, INVTYPE_HOLDABLE = 0.5, INVTYPE_RANGED = 0.5, INVTYPE_RANGEDRIGHT = 0.5,
    INVTYPE_THROWN = 0.5, INVTYPE_RELIC = 0.5,
}

local SYS_NAME = { roll = L["Würfeln##System"], dkp = "DKP", epgp = "EPGP" }
function ns.PointsSystemName(sys) return SYS_NAME[sys or ns.PointsSystem()] or "?" end

local stripCodes = ns.StripCodes

local function cleanName(raw)
    if type(raw) ~= "string" then return nil end
    local name = ns.FullName((raw:gsub("_", " ")))
    if not name or #name > NAME_MAX or name:find("[%d%c,:;()|]") then return nil end
    return name
end
ns.PointsCleanName = cleanName

local function int(v, lo, hi)
    return type(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

local function fire() ns.Fire("POINTS") end
local noteRunningRaid

-- Rounds to the nearest whole number, .5 away from zero.
function ns.PointsRound(x)
    x = tonumber(x) or 0
    if x >= 0 then return math.floor(x + 0.5) end
    return -math.floor(-x + 0.5)
end

local function denom(gp, base) return math.max(1, (tonumber(gp) or 0) + (tonumber(base) or 0)) end

function ns.PointsPR(ep, gp, base)
    return (tonumber(ep) or 0) / denom(gp, base)
end

function ns.PointsCompare(x, y, cfg)
    local base = cfg and cfg.base or 100
    return (tonumber(x.e) or 0) * denom(y.g, base) - (tonumber(y.e) or 0) * denom(x.g, base)
end

function ns.PointsPRText(pr)
    pr = tonumber(pr) or 0
    return ns.Num(pr, math.abs(pr) >= 10 and 1 or 2)
end

function ns.PointsSlotWeight(equipLoc)
    return SLOT_WEIGHT[equipLoc] or 1
end

-- scale * 2^((ilvl - ref) / 26) * slot weight * 2^(quality - 4), rounded.
function ns.PointsFormula(ilvl, equipLoc, quality, scale, ref)
    ilvl, quality = tonumber(ilvl) or tonumber(ref) or 0, tonumber(quality) or 4
    local v = (tonumber(scale) or 0) * 2 ^ ((ilvl - (tonumber(ref) or 0)) / 26) * ns.PointsSlotWeight(equipLoc) * 2 ^ (quality - 4)
    return ns.PointsRound(v)
end

-- The cost of an item for a kind: GP in EPGP, the fixed price in DKP (MS and SR full, OS the offspec share, "-"
-- nothing); nil when the client does not know the item.
function ns.PointsItemCost(item, kind, cfg)
    cfg = cfg or ns.PointsConfig()
    if kind == "-" then return 0 end
    local id = tonumber(item) or ns.ItemID(item)
    local info = C_Item and C_Item.GetItemInfo
    if not id or type(info) ~= "function" then return nil end
    local ok, name, _, quality, ilvl, _, _, _, _, equipLoc = pcall(info, id)
    if not ok or not ns.Plain(name) then return nil end
    local scale = (cfg.sys == "dkp") and cfg.price or cfg.scale
    local full = ns.PointsFormula(ns.Plain(ilvl), ns.Plain(equipLoc), ns.Plain(quality), scale, cfg.ref)
    if kind == "OS" then return ns.PointsRound(full * (tonumber(cfg.os) or 0) / 100) end
    return full
end

local BID_FAIL = L["Gebot nicht erkannt: nur eine ganze Zahl, z. B. !bid 50."]
function ns.PointsParseBid(text)
    if type(text) ~= "string" or #text > 24 or text:find("[%c|]") then return nil, BID_FAIL end
    local s = text:lower():match("^%s*(.-)%s*$")
    local digits = s:match("^(%d+)%s*dkp$") or s:match("^(%d+)$")
    if not digits or #digits > 7 then return nil, BID_FAIL end
    local n = tonumber(digits)
    if not n or n < 1 or n > MAX_AMOUNT then return nil, BID_FAIL end
    return n
end

local function store(make)
    if not AmisiaDB then return nil end
    local p = AmisiaDB.points
    if type(p) ~= "table" then
        if not make then return nil end
        p = {}
        AmisiaDB.points = p
    end
    if type(p.adj) ~= "table" then p.adj = {} end
    return p
end

local function settingsSys()
    local v = ns.Get("points.system")
    return SYSTEMS[v] and v or "roll"
end

function ns.PointsSystem()
    local v = settingsSys()
    if v == "roll" and not ns.IsOfficerView() then
        local sh = ns.PointsSharedList and ns.PointsSharedList()
        if sh and SYSTEMS[sh.sys] then return sh.sys end
    end
    return v
end

-- The system and its parameters now: { sys, raid, boss, time, bench, mode, seal, min, step, price, base, minep, scale,
-- ref, os, pub }.
function ns.PointsConfig()
    local c = { sys = ns.PointsSystem() }
    for key, def in pairs(CFG) do
        if def[1] then
            local v = ns.Get(def[1])
            if def.bool then v = v and 1 or 0 end
            c[key] = v
        end
    end
    if not ns.IsOfficerView() then
        local sh = ns.PointsSharedList and ns.PointsSharedList()
        if sh and sh.sys == c.sys and type(sh.cfg) == "table" then
            for k, v in pairs(sh.cfg) do c[k] = v end
        end
    end
    return c
end

local function earnPool(sys) return sys == "epgp" and "E" or "D" end
local function payPool(sys) return sys == "epgp" and "G" or "D" end

-- Everything of the guild's points on this client, for the tests: officers use ns.AskClearPoints.
function ns.ClearPoints()
    if AmisiaDB then AmisiaDB.points = nil end
    fire()
end

-- Whether there are points at all: a standing, a correction, a raid that counted.
function ns.PointsStored()
    local p = store()
    if p then
        if type(p.shared) == "table" then return true end
        for _, e in ipairs(p.adj) do if ns.PointsBook.Counts(e.pool == "D" and "dkp" or "epgp", e.t, e.x) then return true end end
        for _, r in pairs(type(p.raids) == "table" and p.raids or {}) do if ns.PointsBook.Counts(r.sys, r.t0, r.x, r.l) then return true end end
        for _, sys in ipairs({ "dkp", "epgp" }) do
            local b = ns.PointsBook.Start(sys)
            if b and next(b.list) ~= nil then return true end
        end
    end
    for _, s in ipairs(ns.Sessions()) do
        local rp = s.points
        if type(rp) == "table" and ns.PointsBook.IsLive(rp) and not ns.OtherGuildRaid(s) and ns.PointsBook.Counts(rp.sys, s.start, rp.x, s.last) then return true end
    end
    return false
end

-- "Punkte entfernen" (/amisia punkte löschen): a new start for the whole guild (PointsBook.lua), officers only, after a question. What was
-- deleted at one officer only would come back from the others. Raids, awards and the loot system stay.
function ns.AskClearPoints()
    if not ns.IsOfficerView() then
        ns.msg(L["Punkte ändern nur Offiziere."])
        return nil
    end
    if not ns.PointsStored() then
        ns.msg(L["Kein Punktestand gespeichert."])
        return nil
    end
    if ns.Active and ns.Active() then
        ns.msg(L["Neu beginnen geht erst nach dem Raid."])
        return nil
    end
    return ns.W.Confirm(L["Punkte neu beginnen?"], L["Alle in der Gilde stehen danach auf 0, bei allen Offizieren. Raids und Korrekturen bis jetzt zählen nicht mehr, nur ein Raid, den ein anderer Offizier gerade aufnimmt, zählt ganz. Raids, Vergaben und Lootsystem bleiben. 30 Tage lang holt /amisia punkte zurück den Stand wieder."],
        L["Neu beginnen"], function()
            ns.PointsBook.NewStart()
            fire()
            ns.msg(L["Punkte neu begonnen. Zurück geht es mit /amisia punkte zurück."])
        end)
end

local function undoClear()
    if not ns.IsOfficerView() then ns.msg(L["Punkte ändern nur Offiziere."]) return end
    if ns.Active and ns.Active() then ns.msg(L["Neu beginnen geht erst nach dem Raid."]) return end
    if not ns.PointsBook.CanUndo() then ns.msg(L["Es gibt keinen Stand zum Zurückholen."]) return end
    ns.PointsBook.NewStart(true)
    fire()
    ns.msg(L["Der alte Punktestand ist wieder da, mit dem, was seitdem dazukam."])
end

local function copyCfg(c)
    local out = {}
    for k, v in pairs(c) do out[k] = v end
    return out
end

function ns.PointsSession(s, make)
    if type(s) ~= "table" then return nil end
    local p = s.points
    if type(p) == "table" then
        if type(p.charges) ~= "table" then p.charges = {} end
        return p
    end
    if not make then return nil end
    if settingsSys() == "roll" then return nil end
    local cfg = ns.PointsConfig()
    cfg.sys = settingsSys()
    p = { sys = cfg.sys, cfg = copyCfg(cfg), charges = {} }
    s.points = p
    return p
end

function ns.PointsNewSession(s)
    ns.PointsSession(s, true)
end

-- Takes raid s out of the count (off) or into it. "In" counts a raid recorded while the guild rolled: the one deliberate
-- way to count a running raid after a switch.
function ns.PointsRaidOff(s, off)
    local p = ns.PointsSession(s, not off)
    if not p then return nil end
    p.off = off and true or nil
    p.offAt = math.max(math.floor(ns.ServerTime()), (tonumber(p.offAt) or 0) + 1)   -- the officer who said it last counts (PointsBook.lua)
    ns.Fire("DATA_CHANGED")
    fire()
    return true
end

local function hexId(text)
    return ns.Checksum(text):sub(1, 12)
end

local function memberKey(s, name)
    for m in pairs(s.members or {}) do
        if ns.SameName(m, name) then return m end
    end
    return nil
end

-- The earnings of raid s: { { id, char, name (main), n, code R|B|T|N, t, boss } }, stable ids. Nothing for a raid
-- without a system or taken out.
local function raidEarnings(s, p, sumsOnly)
    local out = {}
    if not p or p.off or p.sys == "roll" then return out end
    local cfg = p.cfg or {}
    local function add(char, n, code, t, boss, key)
        n = tonumber(n) or 0
        if n == 0 then return end
        out[#out + 1] = { id = not sumsOnly and hexId(table.concat({ tostring(s.id), char:lower(), code, key or "" }, "\t")) or nil, char = char,
                          name = not sumsOnly and (ns.MainOf(char) or char) or nil, n = n, code = code, t = math.floor(tonumber(t) or 0), boss = boss }
    end
    local names = {}
    for name in pairs(s.members or {}) do names[#names + 1] = name end
    table.sort(names)
    local start = s.start or 0
    for _, name in ipairs(names) do
        add(name, cfg.raid, "R", start)
        if not s.members[name].late then add(name, cfg.time, "T", start) end
    end
    local kills = {}
    for _, k in ipairs(s.kills or {}) do kills[#kills + 1] = k end
    table.sort(kills, function(a, b) return (a.t or 0) < (b.t or 0) end)
    for _, k in ipairs(kills) do
        if k.ok and not k.wait and type(k.who) == "table" then
            local seen = {}
            for _, who in ipairs(k.who) do
                local char = ns.FullName(who)
                if char and not seen[char:lower()] then
                    seen[char:lower()] = true
                    add(char, cfg.boss, "B", k.t, k.name, ("%d:%d"):format(tonumber(k.enc) or 0, tonumber(k.t) or 0))
                end
            end
        end
    end
    local bench = {}
    for name in pairs(type(s.bench) == "table" and s.bench or {}) do bench[#bench + 1] = name end
    table.sort(bench)
    for _, name in ipairs(bench) do
        if not memberKey(s, name) then
            local e = s.bench[name]
            add(name, cfg.bench, "N", type(e) == "table" and e.t or start)
        end
    end
    return out
end

-- Earnings of a non-recording raid are cached: the standings walk every saved raid and the points sync asks every 5 s.
-- An old raid's change fires DATA_CHANGED (or POINTS, SETTING; RECORDING on start/end); a cached list is then used
-- only while its inputs read the same, a new alts list (ALTS) drops all, a replaced table recounts. The recording raid
-- is compared on every call (its roster grows without an event). Callers only read the list.
local earnMemo = setmetatable({}, { __mode = "k" })
local earnGen = 0
for _, event in ipairs({ "DATA_CHANGED", "POINTS", "SETTING", "RECORDING" }) do
    ns.Listen(event, function() earnGen = earnGen + 1 end)
end
ns.Listen("ALTS", function() earnMemo = setmetatable({}, { __mode = "k" }) end)

local function altsList()
    local a = AmisiaDB and AmisiaDB.alts
    return type(a) == "table" and a.list or false
end

local function earningInputs(s, p)
    local parts, n = {}, 0
    local function put(v)
        n = n + 1
        parts[n] = tostring(v)
    end
    local cfg = p.cfg or {}
    put(s.id); put(s.start); put(p.off); put(p.sys); put(cfg.raid); put(cfg.time); put(cfg.boss); put(cfg.bench)
    put("M")
    for name, m in pairs(s.members or {}) do
        put(name); put(m.late and 1 or 0)
    end
    put("K")
    for _, k in ipairs(s.kills or {}) do
        local boss = tostring(k.name)
        put(k.t); put(k.enc); put(k.ok and 1 or 0); put(k.wait and 1 or 0); put(#boss .. ":" .. boss)
        if type(k.who) == "table" then
            put(#k.who)
            for _, who in ipairs(k.who) do put(who) end
        else
            put("-")
        end
    end
    put("B")
    for name, e in pairs(type(s.bench) == "table" and s.bench or {}) do
        put(name); put(type(e) == "table" and e.t or "-")
    end
    return table.concat(parts, "\t")
end

function ns.PointsRaidEarnings(s)
    local p = ns.PointsSession(s)
    if not p or p.off or p.sys == "roll" then return raidEarnings(s, p) end
    local m, alts = earnMemo[s], altsList()
    if m and m.members == s.members and m.kills == s.kills and m.bench == s.bench and m.p == p and m.alts == alts then
        if m.gen == earnGen and s ~= ns.Active() then return m.list end
        local inputs = earningInputs(s, p)
        if inputs == m.inputs then
            m.gen = earnGen
            return m.list
        end
    end
    local list = raidEarnings(s, p)
    earnMemo[s] = { list = list, inputs = earningInputs(s, p), gen = earnGen, members = s.members, kills = s.kills,
                    bench = s.bench, p = p, alts = alts }
    return list
end

-- The earnings summed per name in first-seen order: { { name, n } }, cached with the list. Nil when an amount is no whole
-- number (then earnings are added one by one so the sums stay exact).
local function raidSums(s)
    local list = ns.PointsRaidEarnings(s)
    local m = earnMemo[s]
    if m and m.list == list and m.sums ~= nil then return m.sums or nil end
    local sums, at = {}, {}
    for _, e in ipairs(list) do
        if e.n ~= math.floor(e.n) then sums = false break end
        local x = at[e.name]
        if x then
            x[2] = x[2] + e.n
        else
            x = { e.name, e.n }
            at[e.name] = x
            sums[#sums + 1] = x
        end
    end
    if m and m.list == list then m.sums = sums end
    return sums or nil
end

local function living(s, id)
    local a, _, gone = ns.FindAward(s, id)
    if a and not gone then return a end
    return nil
end

function ns.AwardPoints(s, id)
    local p = ns.PointsSession(s)
    local c = p and p.charges[id]
    return type(c) == "table" and c or nil
end

function ns.PointsTakeCharge(s, id, pool, n, at, by)
    local p = ns.PointsSession(s)
    if not p or not int(n, 0, MAX_AMOUNT) or not int(at, 0, math.huge) or (pool ~= "D" and pool ~= "G") then return false end
    local old = p.charges[id]
    if type(old) == "table" and (tonumber(old.at) or 0) >= at then return false end
    p.charges[id] = { p = pool, n = n, at = at, by = by }
    ns.Fire("DATA_CHANGED")
    fire()
    return true
end

-- Sets the cost of a living award (an officer's change): DKP spent or GP charged. Only in a raid recorded with a system
-- (an old roll raid would give everyone its earnings). Returns the charge or nil and why.
function ns.SetAwardPoints(s, id, n)
    if not ns.IsOfficerView() then return nil, L["Punkte ändern nur Offiziere."] end
    local p = ns.PointsSession(s)
    if not p then return nil, L["Dieser Raid hat kein Punktesystem."] end
    local a = living(s, id)
    if not a then return nil, L["Vergabe nicht mehr vorhanden."] end
    if a.to ~= nil and a.to ~= "player" then return nil, L["Bank und Entzaubern kosten keine Punkte."] end
    n = tonumber(n)
    if not int(n, 0, MAX_AMOUNT) then return nil, L["Ungültiger Betrag."] end
    local c = { p = payPool(p.sys), n = n, at = ns.ServerTime(), by = ns.UnitFullName("player") }
    local old = p.charges[id]
    -- two changes in one second: the later one still wins on the other clients
    if type(old) == "table" and (tonumber(old.at) or 0) >= c.at then c.at = old.at + 1 end
    p.charges[id] = c
    ns.Fire("DATA_CHANGED")
    fire()
    if ns.PointsShareCharge then ns.PointsShareCharge(s, id, c) end
    return c
end

-- The cost of a hand-out just recorded (master loot, award dialog): set, else said in chat. A loot master outside the
-- officers records without it; an officer adds the cost on the Awards page.
function ns.AwardCostOrSay(s, id, n)
    local c, why = ns.SetAwardPoints(s, id, n)
    if c then return c end
    if not ns.IsOfficerView() then
        ns.msg(L["Vergabe ohne Punkte gespeichert: die Kosten (%s) trägt ein Offizier auf der Seite Vergaben ein."]:format(tostring(n)))
    elseif why then
        ns.msg(why)
    end
    return nil, why
end

local POOL_WORD = { ep = "E", gp = "G", dkp = "D" }

-- An officer's correction: name (an alt counts for its main), a whole number not 0, a reason, optionally "ep"/"gp"
-- (default EP). Returns the entry or nil and why.
function ns.PointsAdjust(name, n, reason, poolWord)
    if not ns.IsOfficerView() then return nil, L["Punkte ändern nur Offiziere."] end
    local sys = ns.PointsSystem()
    if sys == "roll" then return nil, L["Kein Punktesystem gewählt."] end
    local char = cleanName(name)
    if not char then return nil, L["Kein gültiger Name."] end
    n = tonumber(n)
    if not n or n == 0 or n ~= math.floor(n) or math.abs(n) > MAX_AMOUNT then return nil, L["Ungültiger Betrag."] end
    reason = ns.CleanNote(stripCodes(tostring(reason or "")), REASON_MAX)
    if not reason then return nil, L["Ein Grund fehlt."] end
    local pool = POOL_WORD[tostring(poolWord or ""):lower()] or earnPool(sys)
    if sys == "dkp" then pool = "D" elseif pool == "D" then pool = "E" end
    local p = store(true)
    if not p then return nil, L["Amisia ist noch nicht geladen."] end
    local t = ns.PointsBook.After(sys)
    local e = { id = hexId(table.concat({ "adj", ns.PointsBook.Me(), tostring(t), char, tostring(n), reason, tostring(#p.adj), tostring(math.random(0, 65535)) }, "\t")),
                name = ns.MainOf(char) or char, n = n, pool = pool, t = t, by = ns.UnitFullName("player") or "?", reason = reason }
    p.adj[#p.adj + 1] = e
    ns.PointsBook.Changed()
    fire()
    return e
end

-- The entry of a name in map (lower main -> { name, ... }): same main, else a spelling ns.SameName takes; nil for none.
function ns.PointsEntryOf(map, name)
    local e = map[name:lower()]
    if e then return e end
    for _, x in pairs(map) do
        if ns.SameName(x.name, name) then return x end
    end
    return nil
end

local function slot(map, name, make)
    local e = ns.PointsEntryOf(map, name)
    if e or not make then return e end
    e = { name = name, a = 0, b = 0 }
    map[name:lower()] = e
    return e
end

-- Walks everything that makes the standings of system sys: fn(main, pool, n, entry), entry = { code, t, reason, src }
-- (nil when bare: sums only). upto: only what happened until then.
local function walk(sys, fn, bare, upto)
    local own, B = store(), ns.PointsBook
    local base = B.Start(sys)
    if base then
        local t = tonumber(base.asOf) or 0
        for _, key in ipairs(ns.SortedKeys(base.list)) do
            local e = base.list[key]
            local main = ns.MainOf(e.name) or e.name
            if sys == "epgp" then
                fn(main, "E", e.a, { code = "S", t = t, src = "base" })
                if (tonumber(e.b) or 0) ~= 0 then fn(main, "G", e.b, { code = "S", t = t, src = "base" }) end
            else
                fn(main, "D", e.a, { code = "S", t = t, src = "base" })
            end
        end
    end
    local earns, pay = earnPool(sys), payPool(sys)
    local function wanted(t, x, last) return B.Counts(sys, t, x, last) and (not upto or (tonumber(t) or 0) <= upto) end
    local function earned(s, e)
        fn(ns.MainOf(e.char) or e.char, earns, e.n, not bare and { code = e.code, t = e.t, boss = e.boss, src = "raid", s = s, char = e.char } or nil)
    end
    -- nights with several recordings, other officers' or two of this client: they may be one raid (PointsBook.lua)
    local nights, mixed, times = B.Nights(), {}, {}
    local function mine(s)
        local p = not ns.OtherGuildRaid(s) and ns.PointsSession(s)
        return p and B.IsLive(p) and wanted(s.start, p.x, s.last) and p or nil
    end
    for _, s in ipairs(ns.Sessions()) do
        local key = ns.RaidKey(s)
        if key and mine(s) then times[key] = (times[key] or 0) + 1 end
    end
    for _, s in ipairs(ns.Sessions()) do
        local p = mine(s)
        if p then
            local key = ns.RaidKey(s)
            if key and (nights[key] or times[key] > 1) then
                mixed[key] = mixed[key] or {}
                table.insert(mixed[key], s)
            else
                if p.sys == sys then
                    local sums = bare and raidSums(s)
                    if sums then
                        for _, x in ipairs(sums) do fn(x[1], earns, x[2]) end
                    else
                        for _, e in ipairs(ns.PointsRaidEarnings(s)) do earned(s, e) end
                    end
                end
                for id, c in pairs(p.charges) do
                    local a = type(c) == "table" and c.p == pay and living(s, id)
                    if a and (a.to == nil or a.to == "player") then
                        local main = ns.MainOf(a.name) or a.name
                        fn(main, pay, sys == "dkp" and -c.n or c.n, not bare and { code = "A", t = a.t or c.at, item = a.item, src = "award", s = s, char = a.name } or nil)
                    end
                end
            end
        end
    end
    local keys = {}
    for key in pairs(nights) do keys[key] = true end
    for key in pairs(mixed) do keys[key] = true end
    for _, key in ipairs(ns.SortedKeys(keys)) do
        local earn, cost, of = B.Night(key, sys, mixed[key], upto)
        local rows = {}      -- [own raid] = { [character] = its entries }, worked out once
        for _, e in ipairs(earn) do
            local whole = not bare and of[e.from] ~= nil
            for id in pairs(whole and e.recs or {}) do if not of[id] then whole = false end end
            if whole then
                -- the own recording has the most of this player: its single entries
                for id in pairs(e.recs) do
                    local s = of[id]
                    if s and not rows[s] then
                        local p = ns.PointsSession(s)
                        rows[s] = {}
                        for _, x in ipairs(raidEarnings(s, { sys = p.sys, cfg = p.cfg }, true)) do
                            rows[s][x.char] = rows[s][x.char] or {}
                            table.insert(rows[s][x.char], x)
                        end
                    end
                    for _, x in ipairs(s and rows[s][e.name] or {}) do if x.code == "B" or id == e.from then earned(s, x) end end
                end
            else
                fn(ns.MainOf(e.name) or e.name, earns, e.n, not bare and { code = "R", t = e.t, src = "book", s = { zone = e.z }, by = e.by, char = e.name } or nil)
            end
        end
        for _, c in ipairs(cost) do
            fn(ns.MainOf(c.name) or c.name, pay, sys == "dkp" and -c.n or c.n, not bare and { code = "A", t = c.t, item = c.item, src = "award", s = { zone = c.z }, char = c.name } or nil)
        end
    end
    for _, e in ipairs(own and own.adj or {}) do
        local ok = (sys == "dkp" and e.pool == "D") or (sys == "epgp" and (e.pool == "E" or e.pool == "G"))
        if ok and wanted(e.t, e.x) then
            fn(ns.MainOf(e.name) or e.name, e.pool, e.n, { code = "X", t = e.t, reason = e.reason, by = e.by, src = "adj", id = e.id })
        end
    end
end

local function officerView() return ns.IsOfficerView() end

local function withSettings(cfg)
    local c = ns.PointsConfig()
    if type(cfg) == "table" and SYSTEMS[cfg.sys] then
        c.sys = cfg.sys
        if cfg.base ~= nil then c.base = cfg.base end
        if cfg.minep ~= nil then c.minep = cfg.minep end
    end
    return c
end

local kept = {}      -- [sys] = { gen, db, guild, n, map }: the standings until something changes; never while a raid runs (its roster grows unsaid)
local function computed(sys, upto)
    local B = ns.PointsBook
    local quiet = not upto and not (ns.Active and ns.Active())
    local k = kept[sys]
    if quiet and k and k.gen == B.Gen() and k.db == AmisiaDB.points and k.guild == ns.GuildDataName() and k.n == #ns.Sessions() then return k.map end
    local map = {}
    walk(sys, function(name, pool, n)
        local e = slot(map, name, true)
        if pool == "G" then e.b = e.b + n else e.a = e.a + n end
    end, true, upto)
    if quiet then kept[sys] = { gen = B.Gen(), db = AmisiaDB.points, guild = ns.GuildDataName(), n = #ns.Sessions(), map = map } end
    return map
end
ns.PointsKit = { earnings = raidEarnings, standings = computed }

local function raiderList(sys)
    local sh = ns.PointsSharedList and ns.PointsSharedList()
    if sh and sh.sys == sys then return sh.list, sh.cfg end
    -- no list from the officers: an officer in the raider view sees what this client holds; a raider's client never hears of the
    -- costs, so there only the start standing
    local cfg = { pub = ns.Get("points.pub") and 1 or 0 }
    if ns.MayOfficerView() then return computed(sys), cfg end
    local list, base = {}, ns.PointsBook.Start(sys)
    for _, key in ipairs(ns.SortedKeys(base and base.list or {})) do
        local e = base.list[key]
        local x = slot(list, ns.MainOf(e.name) or e.name, true)
        x.a, x.b = x.a + (tonumber(e.a) or 0), x.b + (tonumber(e.b) or 0)
    end
    return list, cfg
end

local function finish(e, cfg)
    local out = { name = e.name, a = e.a or 0, b = e.b or 0 }
    if cfg.sys == "epgp" then
        out.pr = ns.PointsPR(out.a, out.b, cfg.base)
        out.low = (tonumber(cfg.minep) or 0) > 0 and out.a < cfg.minep or nil
    end
    return out
end

local function sortList(list, cfg)
    table.sort(list, function(x, y)
        if cfg.sys == "epgp" then
            if (x.low and true) ~= (y.low and true) then return not x.low end
            local c = ns.PointsCompare({ e = x.a, g = x.b }, { e = y.a, g = y.b }, cfg)
            if c ~= 0 then return c > 0 end
            if x.a ~= y.a then return x.a > y.a end
        elseif x.a ~= y.a then
            return x.a > y.a
        end
        return x.name:lower() < y.name:lower()
    end)
    return list
end

-- The standings this client shows, best first: { { name, a, b, pr, low } } (a: DKP or EP, b: GP). An officer sees
-- everyone; a raider the officers' list when their setting shows it (points.pub), else the own row. cfg: another system than the
-- settings' (a raid that keeps its own).
function ns.PointsStandings(cfg)
    cfg = withSettings(cfg)
    if cfg.sys == "roll" then return {} end
    local list = {}
    if officerView() then
        for _, e in pairs(computed(cfg.sys)) do list[#list + 1] = finish(e, cfg) end
        return sortList(list, cfg)
    end
    local map, mcfg = raiderList(cfg.sys)
    local pub = (mcfg and tonumber(mcfg.pub) == 1)
    local me = ns.UnitFullName("player")
    for _, e in pairs(map) do
        if pub or (me and ns.SameMain(e.name, me)) then list[#list + 1] = finish(e, cfg) end
    end
    if #list == 0 and me then list[1] = finish({ name = ns.MainOf(me) or me }, cfg) end
    return sortList(list, cfg)
end

function ns.PointsOf(name, cfg)
    cfg = withSettings(cfg)
    local char = ns.FullName(name)
    if not char then return nil end
    local main = ns.MainOf(char) or char
    local map
    if officerView() then map = computed(cfg.sys) else map = raiderList(cfg.sys) end
    local e = slot(map, main, false) or { name = main }
    return finish(e, cfg)
end

-- One player's history (its main), oldest first: { t, n, pool, code, text, src }; code S the start standing, R raid, B boss,
-- T on time, N bench, A award, X correction.
local CODE_TEXT = { R = L["Raid"], B = L["Boss"], T = L["pünktlich"], N = L["Ersatzbank"], S = L["Startstand"] }
function ns.PointsHistory(name)
    local out = {}
    local char = ns.FullName(name)
    if not char or not officerView() then return out end
    local sys = ns.PointsSystem()
    if sys == "roll" then return out end
    local main = ns.MainOf(char) or char
    walk(sys, function(who, pool, n, e)
        if not ns.SameName(who, main) then return end
        local text
        if e.code == "A" then
            text = L["Vergabe: %s"]:format(ns.ItemName(e.item))
        elseif e.code == "X" then
            text = L["Korrektur: %s (%s)"]:format(e.reason or "?", e.by or "?")
        elseif e.code == "B" then
            text = L["Boss: %s"]:format(e.boss or "?")
        else
            text = CODE_TEXT[e.code] or e.code
        end
        if e.s and e.code ~= "X" and e.code ~= "S" then text = text .. GREY .. " · " .. tostring(e.s.zone or "?") .. "|r" end
        if e.src == "book" then text = text .. GREY .. " · " .. L["von %s"]:format(e.by or "?") .. "|r" end
        if e.char and not ns.SameName(e.char, main) then text = text .. GREY .. " (" .. e.char .. ")|r" end
        out[#out + 1] = { t = tonumber(e.t) or 0, n = n, pool = pool, code = e.code, text = text, src = e.src }
    end)
    table.sort(out, function(x, y)
        if x.t ~= y.t then return x.t < y.t end
        return x.code < y.code
    end)
    return out
end

local function standingText(e, cfg)
    if not e then return "-" end
    if cfg.sys == "epgp" then
        return L["%s: EP %d, GP %d, PR %s%s"]:format(e.name, e.a, e.b, ns.PointsPRText(e.pr),
            e.low and L[" (unter Mindest-EP %d)"]:format(cfg.minep) or "")
    end
    return L["%s: %d DKP"]:format(e.name, e.a)
end
ns.PointsStandingText = standingText

local inGroup = ns.InGroup

local function onAsk(sender, _, _, who)
    local cfg = ns.PointsConfig()
    if cfg.sys == "roll" or ns.Get("points.chat") == false or not ns.IsOfficerView() then return end
    if not (ns.IsLootLead and ns.IsLootLead()) then return end
    local name = ns.FullName(who or sender)
    if not name or not inGroup(name) then return end
    if not ns.ReplyGate("dkp", name:lower()) then return end
    ns.Say("Amisia: " .. standingText(ns.PointsOf(name), cfg), "WHISPER", sender, { ttl = 120 })
end
for _, word in ipairs({ "dkp", "ep", "epgp", "punkte", "points" }) do ns.RegisterChatCommand(word, onAsk) end -- l10n-ok: chat words

-- Settings
-- A system switch leaves the running raid as recorded (a rolled raid gets no earnings); the new system starts with the next
-- raid. Said once per raid and system.
local told = {}
noteRunningRaid = function(v)
    local s = ns.Active and ns.Active()
    if not s or not SYSTEMS[v] or not ns.IsOfficerView() then return end
    local p = ns.PointsSession(s)
    local has = p and p.sys or "roll"
    local key = tostring(s.id) .. ":" .. v
    if has == v or told[key] then return end
    told[key] = true
    if not p then
        ns.msg(L["Der laufende Raid bleibt beim Würfeln; %s gilt ab dem nächsten Raid. Seite Punkte, \"Zählt für Punkte\" zählt ihn schon jetzt."]:format(SYS_NAME[v] or "?"))
    else
        ns.msg(L["Der laufende Raid behält sein System (%s); %s gilt ab dem nächsten Raid."]:format(SYS_NAME[has] or "?", SYS_NAME[v] or "?"))
    end
end
local function isDkp() return ns.PointsSystem() == "dkp" end
local function isEpgp() return ns.PointsSystem() == "epgp" end
local function hasSys() return ns.PointsSystem() ~= "roll" end

ns.RegisterSettings{ key = "points", label = L["Punkte (DKP/EPGP)"], order = 26, group = "raid", pages = { "points" }, officer = true, items = {
    { key = "points.system", type = "choice", label = L["Lootsystem"], default = "roll",
      values = { { "roll", L["Würfeln##System"] }, { "dkp", "DKP" }, { "epgp", "EPGP" } },
      tip = L["Würfeln, oder Punkte: Amisia zählt sie aus den aufgezeichneten Raids, den Vergaben und deinen Korrekturen. Ein laufender Raid behält sein System."],
      onChange = function(v)
          noteRunningRaid(v)
          fire()
      end },
    { key = "points.raid", type = "slider", label = L["Punkte pro Raid"], default = 10, min = 0, max = 1000, step = 1, available = hasSys, tip = L["Bekommt jeder Raider einmal für jeden Raid, in dem er dabei war."] },
    { key = "points.boss", type = "slider", label = L["Punkte pro Bosskill"], default = 5, min = 0, max = 1000, step = 1, available = hasSys, tip = L["Bekommt jeder, der beim Kill eines Bosses im Raid war."] },
    { key = "points.onTime", type = "slider", label = L["Bonus pünktlich"], default = 5, min = 0, max = 1000, step = 1, available = hasSys, tip = L["Zusätzlich für alle, die nicht zu spät kamen (die Uhrzeit steht unter Aufnahme)."] },
    { key = "points.bench", type = "slider", label = L["Punkte Ersatzbank"], default = 10, min = 0, max = 1000, step = 1, available = hasSys, tip = L["Bekommt jeder, der auf der Ersatzbank des Raids stand."] },
    { key = "points.dkpMode", type = "choice", label = L["DKP ausgeben"], default = "bid", available = isDkp,
      values = { { "bid", L["Bieten"] }, { "fixed", L["Feste Preise"] } }, tip = L["Bieten: das höchste Gebot gewinnt. Feste Preise: das Item kostet seinen Preis aus Grundpreis, Itemlevel, Slot und Qualität."] },
    { key = "points.sealed", type = "toggle", label = L["Verdeckt bieten (nur Flüstern)"], default = false, available = isDkp, tip = L["Gebote gehen nur per Flüstern an die Lootleitung; im Raid steht kein Höchstgebot."] },
    { key = "points.minBid", type = "slider", label = L["Mindestgebot"], default = 10, min = 0, max = 100000, step = 1, available = isDkp, tip = L["Das kleinste Gebot, das eine Runde annimmt."] },
    { key = "points.bidStep", type = "slider", label = L["Schritt beim Überbieten"], default = 5, min = 1, max = 10000, step = 1, available = isDkp, tip = L["Um so viel muss ein neues Gebot das Höchstgebot mindestens übertreffen."] },
    { key = "points.price", type = "slider", label = L["Grundpreis (feste Preise)"], default = 50, min = 0, max = 100000, step = 1, available = isDkp, tip = L["Was ein Item auf dem Bezugs-Itemlevel kostet; höhere Items kosten mehr (dieselbe Formel wie GP)."] },
    { key = "points.gpScale", type = "slider", label = L["GP-Grundwert"], default = 100, min = 1, max = 100000, step = 1, available = isEpgp,
      tip = L["GP = Grundwert × 2^((Itemlevel − Bezug)/26) × Slotgewicht × 2^(Qualität − 4)."] },
    { key = "points.gpRef", type = "slider", label = L["Bezugs-Itemlevel"], default = 66, min = 1, max = 1000, step = 1, available = isEpgp, tip = L["Auf diesem Itemlevel kostet ein Item genau den Grundwert (siehe die Formel bei GP-Grundwert)."] },
    { key = "points.gpBase", type = "slider", label = L["Grund-GP"], default = 100, min = 1, max = 100000, step = 1, available = isEpgp,
      tip = L["PR = EP / (GP + Grund-GP)."] },
    { key = "points.minEp", type = "slider", label = L["Mindest-EP"], default = 0, min = 0, max = 1000000, step = 1, available = isEpgp, tip = L["Raider mit weniger EP sind in der Punkteliste markiert."] },
    { key = "points.osPct", type = "slider", label = L["Offspec zahlt (%)"], default = 50, min = 0, max = 100, step = 1, available = hasSys, tip = L["Ein Offspec-Gewinn kostet diesen Anteil des vollen Preises."] },
    { key = "points.pub", type = "toggle", label = L["Raider sehen alle Stände"], default = false, available = hasSys,
      tip = L["Aus: ein Raider sieht im Raid nur seinen eigenen Punktestand."] },
    { key = "points.share", type = "toggle", label = L["Punktestand im Raid teilen"], default = true, available = hasSys,
      tip = L["Die Lootleitung schickt den Live-Stand an alle Amisia-Clients im Raid. Angenommen wird er nur von Offizieren der eigenen Gilde."] },
    { key = "points.book", type = "toggle", label = L["Punkte mit den Offizieren abgleichen"], default = true,
      tip = L["Alle Offiziere der Gilde sehen denselben Stand: Raids, Preise, Korrekturen, Twinks und diese Einstellungen gleichen sich von selbst ab, nur unter Offizieren."] },
    { key = "points.chat", type = "toggle", label = L["Auf !dkp antworten"], default = true, available = hasSys, tip = L["Wer !dkp schreibt, bekommt seinen Punktestand als Antwort."] },
}}

local UNDO = { ["zurück"] = true, zurueck = true, undo = true }   -- l10n-ok: typed sub-words
local CLEAR = { ["löschen"] = true, loeschen = true, clear = true }   -- l10n-ok: typed sub-words
local function pointsCommand(rest)
    rest = type(rest) == "string" and rest:match("^%s*(.-)%s*$") or ""
    if CLEAR[rest:lower()] then
        ns.AskClearPoints()
        return
    end
    if UNDO[rest:lower()] then undoClear() return end
    local cfg = ns.PointsConfig()
    if cfg.sys == "roll" then
        ns.msg(L["Kein Punktesystem gewählt: die Gilde würfelt. Einstellungen, Punkte (DKP/EPGP)."])
        return
    end
    if rest == "" then
        if ns.ShowPage then ns.ShowPage("points") end
        return
    end
    local name = ns.FullName(rest)
    if not name or not cleanName(name) then
        ns.msg(L["Aufruf: /amisia punkte [Name]"])
        return
    end
    if not officerView() and cfg.pub ~= 1 and not ns.SameMain(name, ns.UnitFullName("player")) then
        ns.msg(L["Die Stände anderer sehen nur Offiziere."])
        return
    end
    ns.msg(standingText(ns.PointsOf(name), cfg))
end

local USAGE_ADJ = L["Aufruf: /amisia korrektur <Name> <±Zahl> [ep|gp] <Grund>"]
-- "/amisia korrektur <Name> <±Zahl> [ep|gp] <Grund>": the number is the first word of digits with a sign or none, the
-- name all before it (Forever names hold a space).
local function adjustCommand(rest)
    local words = {}
    for w in (rest or ""):gmatch("%S+") do words[#words + 1] = w end
    local at
    for i, w in ipairs(words) do
        if w:match("^[%+%-]?%d+$") then at = i break end
    end
    if not at or at == 1 then ns.msg(USAGE_ADJ) return end
    local name = table.concat(words, " ", 1, at - 1)
    local n = tonumber((words[at]:gsub("^%+", "")))
    local pool
    local from = at + 1
    local w = words[from] and words[from]:lower()
    if w == "ep" or w == "gp" or w == "dkp" then pool, from = w, from + 1 end
    local reason = table.concat(words, " ", from)
    if reason == "" then ns.msg(USAGE_ADJ) return end
    local e, why = ns.PointsAdjust(name, n, reason, pool)
    if not e then ns.msg(why) return end
    ns.msg(L["Korrektur: %s %s%d %s (%s). Neuer Stand: %s"]:format(e.name, e.n > 0 and "+" or "", e.n, e.pool == "G" and "GP" or (e.pool == "E" and "EP" or "DKP"),
        e.reason, standingText(ns.PointsOf(e.name), ns.PointsConfig())))
end

function ns.PointsRaidCounts()
    local s = ns.Active and ns.Active()
    if not s then return nil end
    local p = ns.PointsSession(s)
    if p then return not p.off end
    if settingsSys() ~= "roll" then return false end
    return nil
end

-- Counts the running raid for points (on) or not and says so: /amisia punkteraid an|aus and the Punkte chip (D-167).
-- Returns whether it switched.
function ns.PointsRaidSwitch(on)
    local s = ns.Active and ns.Active()
    if not s then ns.msg(L["Keine laufende Aufzeichnung."]) return false end
    if not ns.PointsRaidOff(s, not on) then
        ns.msg(on and L["Kein Punktesystem gewählt."] or L["Dieser Raid hat kein Punktesystem."])
        return false
    end
    ns.msg(on and L["Dieser Raid zählt für Punkte (%s)."]:format(SYS_NAME[s.points.sys] or "?") or L["Dieser Raid zählt nicht für Punkte."])
    return true
end

local ON = { an = true, on = true, ein = true }   -- l10n-ok: typed sub-words
local OFF = { aus = true, off = true }            -- l10n-ok: typed sub-words
local function raidCommand(rest)
    local s = ns.Active and ns.Active()
    if not s then ns.msg(L["Keine laufende Aufzeichnung."]) return end
    local w = tostring(rest or ""):lower():match("^%s*(%S*)")
    if not ON[w] and not OFF[w] then
        local p = ns.PointsSession(s)
        ns.msg(p and (p.off and L["Dieser Raid zählt nicht für Punkte."] or L["Dieser Raid zählt für Punkte (%s)."]:format(SYS_NAME[p.sys] or "?"))
            or L["Dieser Raid hat kein Punktesystem."])
        return
    end
    ns.PointsRaidSwitch(ON[w] and true or false)
end

ns.RegisterSlash("punkte", { en = "points", args = L["[Name|löschen|zurück]"], desc = L["Punktestand (DKP/EPGP)"], run = pointsCommand })
ns.RegisterSlash("korrektur", { en = "adjust", officer = true, args = L["<Name> <±Zahl> [ep|gp] <Grund>"], desc = L["Punkte korrigieren, mit Grund"],
    run = adjustCommand })
ns.RegisterSlash("punkteraid", { en = "raidpoints", officer = true, args = L["an|aus"], desc = L["Laufenden Raid für Punkte zählen oder nicht"],
    run = raidCommand })
end)
