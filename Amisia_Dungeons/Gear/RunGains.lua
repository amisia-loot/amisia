-- What a run brings besides its time (F-180, D-112): mob XP, looted money, loot value, reputation and the dungeon's rare mobs
-- seen dead, kept in the running clock of RunTimes.lua (live.x, g, v, f, rk; saved with it) and copied into the run record at
-- its end. Counted only while a clock runs and the character is in its instance; never sent. Data shape: see ARCHITECTURE.md.
-- XP: change of the XP bar on PLAYER_XP_UPDATE less a turned-in quest's XP; a secret value (boss fight) skips the reading and the
-- next plain one counts the whole step. PLAYER_LEVEL_UP is not read (the client may still name the old level). Gold: only rises,
-- not while a merchant, mail, trade, bank, AH, guild bank or quest reward window is open. Loot value (F-235, D-169) and
-- reputation (F-235) read the client's chat lines, never a secret one. Rares: counted when the creature is seen dead (target,
-- mouseover, loot source). Learned rares (F-235) and currencies (F-265) are remembered per dungeon in AmisiaDB.rares / .coins.
local ADDON, ns = ...
ns.Load(function()

local RG = {}
ns.RunGains = RG

local OWE = 3          -- seconds a quest's XP or money waits for (or looks back at) the bar's step
local MAX_ID = 9999999
local MAX_PENDING = 40 -- looted items waiting for their price
local MAX_LEARN_KEY, MAX_LEARN = 12, 80   -- learned rares per key, keys

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    return a, b
end

local function plainNum(v)
    v = ns.Plain(v)
    return type(v) == "number" and v == v and v or nil
end

local function clockNow()
    return type(GetTime) == "function" and GetTime() or 0
end

local AFTER = 300      -- seconds after the last boss in which its loot still counts

-- What gains are counted into while the character stands in its instance: the running clock, or shortly after the last boss
-- (it is looted once the clock ended) the run just finished; with the instance and the record whose rk holds the rares.
local function counting()
    local RT = ns.RunTimes
    local l = RT and RT.Live()
    if l then
        if RT.InstanceNow() ~= l.i then return nil end
        return l, l.i, l
    end
    local d = RT and RT.lastDone
    if not (d and d.over and d.entry == ns.Runs.entry and time() - d.at <= AFTER) or RT.InstanceNow() ~= d.i then return nil end
    return d.run, d.i, d
end

-- Quest rewards: taken off the next step, or off the step just counted
local owe = {}      -- [field] = { n, at }: quest XP or money not yet met by a step
local recent = {}   -- [field] = { n, at, l }: the last step counted into clock l

local function add(field, d)
    if d <= 0 then return end
    local o = owe[field]
    if o and clockNow() - o.at <= OWE then
        local take = math.min(d, o.n)
        d, o.n = d - take, o.n - take
        if o.n <= 0 then owe[field] = nil end
    end
    if d <= 0 then return end
    local l = counting()
    if not l then return end
    l[field] = math.floor((tonumber(l[field]) or 0) + d)
    recent[field] = { n = d, at = clockNow(), l = l }
    ns.Fire("RUNTIMES", "gain")
end

-- A quest's reward n of field ("x" or "g"): off the step counted just before, the rest off the next one.
local function quest(field, n)
    n = plainNum(n)
    if not n or n <= 0 then return end
    local r = recent[field]
    if r and clockNow() - r.at <= OWE and r.n > 0 then
        local back = math.min(n, r.n)
        r.l[field] = math.max(0, (tonumber(r.l[field]) or 0) - back)
        r.n, n = r.n - back, n - back
        ns.Fire("RUNTIMES", "gain")
    end
    if n > 0 then owe[field] = { n = n, at = clockNow() } end
end

local bar   -- { lvl, xp, max }: the bar at the last plain reading (this session)

local function readBar()
    local lvl = plainNum(call(UnitLevel, "player"))
    local xp = plainNum(call(UnitXP, "player"))
    local max = plainNum(call(UnitXPMax, "player"))
    if not (lvl and xp and max) then return nil end
    return { lvl = lvl, xp = xp, max = max }
end

-- Reads the bar and counts its step since the last reading (count false: only remembers it).
local function xpStep(count)
    local cur = readBar()
    if not cur then return end   -- secret (a boss fight) or no answer: the next reading counts it
    local was = bar
    bar = cur
    if not (was and count) then return end
    local d = 0
    if cur.lvl == was.lvl then
        if cur.xp >= was.xp then
            d = cur.xp - was.xp
        else
            -- the bar wrapped before the level says so: the rest of the old bar and the new part
            d = math.max(0, was.max - was.xp) + cur.xp
            bar.lvl, bar.wrapped = was.lvl + 1, true
        end
    elseif was.wrapped and cur.lvl == was.lvl - 1 then
        -- after such a wrap the level still lags: the same new level, its step as it is
        d = math.max(0, cur.xp - was.xp)
        bar.lvl, bar.wrapped = was.lvl, true
    elseif cur.lvl == was.lvl + 1 then
        d = math.max(0, was.max - was.xp) + cur.xp
    end
    -- several levels at once or a level down: not knowable, nothing counted
    add("x", d)
end

-- Whether the character earns no XP: the level cap (GetMaxPlayerLevel, a bar of 0) or XP turned off.
function RG.Capped()
    local lvl = plainNum(call(UnitLevel, "player"))
    local max = plainNum(call(UnitXPMax, "player"))
    if max == 0 then return true end
    local cap = plainNum(call(_G.GetMaxPlayerLevel))
    if lvl and cap and cap > 0 and lvl >= cap then return true end
    return ns.Plain(call(_G.IsXPUserDisabled)) == true
end

-- Gold: rises of the purse outside the trading windows
local purse          -- the money at the last plain reading (this session)
local busy = {}      -- the windows open now in which money moves without loot
for open, close in pairs({ MERCHANT_SHOW = "MERCHANT_CLOSED", TRADE_SHOW = "TRADE_CLOSED", MAIL_SHOW = "MAIL_CLOSED",
                           BANKFRAME_OPENED = "BANKFRAME_CLOSED", AUCTION_HOUSE_SHOW = "AUCTION_HOUSE_CLOSED",
                           GUILDBANKFRAME_OPENED = "GUILDBANKFRAME_CLOSED", QUEST_COMPLETE = "QUEST_FINISHED" }) do
    local name = open
    ns.OnEvent(open, function() busy[name] = true end)
    ns.OnEvent(close, function() busy[name] = nil end)
end
function RG.Busy() return next(busy) ~= nil end

local function moneyStep(count)
    local cur = plainNum(call(_G.GetMoney))
    if not cur then return end
    local was = purse
    purse = cur
    if not (was and count) or cur <= was or RG.Busy() then return end
    add("g", cur - was)
end

-- Rares seen dead
-- The NPC id in a creature's GUID ("Creature-0-3110-0-47-644-00002E7CF2" -> 644), or nil.
local function npcOf(guid)
    guid = ns.Plain(guid)
    if type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    id = tonumber(id)
    if not id or id < 1 or id > MAX_ID or (kind ~= "Creature" and kind ~= "Vehicle") then return nil end
    return id
end
RG.NpcOf = npcOf

-- Whether npc is a rare of a dungeon on instance map inst (a map of several: any of them; the clock's
-- key is a guess until the first kill, D-106).
local function rareOfMap(inst, npc)
    for _, key in ipairs(ns.Runs.KeysOf(inst)) do
        if ns.RunTimes.IsRare(key, npc) then return true end
    end
    return false
end

local function rareDead(npc)
    if not npc then return end
    local _, inst, rec = counting()
    if not inst or not rareOfMap(inst, npc) then return end
    rec.rk = type(rec.rk) == "table" and rec.rk or {}
    if rec.rk[npc] then return end
    rec.rk[npc] = true
    ns.Fire("RUNTIMES", "rare")
end

local function seeUnit(unit)
    -- the cheap question first: UNIT_HEALTH of the target comes often in a fight
    if ns.Plain(call(UnitIsDead, unit)) ~= true then return end
    rareDead(npcOf(call(UnitGUID, unit)))
end

-- unit seen (target, mouseover): a rare creature is learned (F-235), then counted when dead.
local function meetUnit(unit)
    RG.Learn(unit)
    seeUnit(unit)
end

-- A loot window: the corpses it comes from (GetLootSourceInfo: GUID, count, GUID, count, ...).
local function seeLoot()
    if not counting() or type(_G.GetLootSourceInfo) ~= "function" then return end
    local n = tonumber(ns.Plain(call(_G.GetNumLootItems))) or 0
    for slot = 1, math.min(n, 40) do
        local src = { pcall(_G.GetLootSourceInfo, slot) }
        if src[1] then
            for i = 2, math.min(#src, 21), 2 do rareDead(npcOf(src[i])) end
        end
    end
end

-- The vendor value of the looted items (F-235)
local lootMatch      -- the own loot lines' matchers, built on first use (the global strings are loaded then)
local pending = {}   -- { id, n, l, at }: items looted before the client knew their price
local PENDING_AGE = 60   -- seconds a looted item waits for its price

local function ownLoot(text)
    if not lootMatch then
        lootMatch = {}
        -- the line with a count first: the single pattern would also take "...x3"
        for _, key in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF" }) do
            local m = ns.BuildMatcher and type(_G[key]) == "string" and ns.BuildMatcher(_G[key])
            if m then lootMatch[#lootMatch + 1] = m end
        end
    end
    for _, m in ipairs(lootMatch) do
        local a = m(text)
        local id = a and type(a[1]) == "string" and ns.ItemID(a[1])
        if id then return id, math.max(1, math.floor(tonumber(a[2]) or 1)) end
    end
    return nil
end

-- the sell price of item id, or nil while the client has not loaded it
local function sellPrice(id)
    local f = C_Item and C_Item.GetItemInfo
    if type(f) ~= "function" then return nil end
    local ok, name, _, _, _, _, _, _, _, _, _, price = pcall(f, id)
    if not ok or ns.Plain(name) == nil then return nil end
    return math.max(0, math.floor(plainNum(price) or 0))
end

local function addValue(l, d)
    if d <= 0 then return end
    l.v = math.floor((tonumber(l.v) or 0) + d)
    ns.Fire("RUNTIMES", "gain")
end

local function onLoot(text)
    text = ns.Plain(text)
    if type(text) ~= "string" then return end
    local l = counting()
    if not l then return end
    local id, n = ownLoot(text)
    if not id then return end
    local price = sellPrice(id)
    if price then
        addValue(l, price * n)
    else
        for i = #pending, 1, -1 do
            if clockNow() - (pending[i].at or 0) > PENDING_AGE then table.remove(pending, i) end
        end
        if #pending < MAX_PENDING then pending[#pending + 1] = { id = id, n = n, l = l, at = clockNow() } end
    end
end

-- An item's data arrived: the items looted before it count now (into the clock they were looted in,
-- while that clock runs or its run is the one just ended).
local function itemArrived(id)
    id = plainNum(id)
    if not id or #pending == 0 then return end
    local price = sellPrice(id)
    if not price then return end
    local live, d = ns.RunTimes.Live(), ns.RunTimes.lastDone
    local run = live or d and d.run
    for i = #pending, 1, -1 do
        local p = pending[i]
        if p.id == id then
            table.remove(pending, i)
            if p.l == run and clockNow() - (p.at or 0) <= PENDING_AGE then addValue(p.l, price * p.n) end
        end
    end
end

local repMatch      -- the matchers of the gain lines, the most specific first
local questAt       -- clockNow() of the last turned-in quest
local repRecent = {}   -- { n, at, l }: the gains counted in the last seconds (a quest may name itself after)

-- A format of the client with a decimal number ("(+%.1f bonus)") made readable for ns.BuildMatcher: the
-- decimal is read as text.
local function plainFormat(fmt)
    return (fmt:gsub("%%%.?%d*f", "%%s"))
end

local function repGain(text)
    if not repMatch then
        repMatch = {}
        for _, key in ipairs({ "FACTION_STANDING_INCREASED_DOUBLE_BONUS", "FACTION_STANDING_INCREASED_ACH_BONUS",
                               "FACTION_STANDING_INCREASED_BONUS", "FACTION_STANDING_INCREASED" }) do
            local m = ns.BuildMatcher and type(_G[key]) == "string" and ns.BuildMatcher(plainFormat(_G[key]))
            if m then repMatch[#repMatch + 1] = m end
        end
    end
    for _, m in ipairs(repMatch) do
        local a = m(text)
        if a then
            for i = 2, #a do
                local n = type(a[i]) == "string" and a[i]:match("^%d+$") and tonumber(a[i])
                if n then return n end
            end
        end
    end
    return nil
end

local function onFaction(text)
    text = ns.Plain(text)
    if type(text) ~= "string" then return end
    local l = counting()
    if not l then return end
    local n = repGain(text)
    if not n or n <= 0 then return end
    -- a quest's reputation is not the run's
    if busy.QUEST_COMPLETE or (questAt and clockNow() - questAt <= OWE) then return end
    l.f = math.floor((tonumber(l.f) or 0) + n)
    repRecent[#repRecent + 1] = { n = n, at = clockNow(), l = l }
    if #repRecent > 20 then table.remove(repRecent, 1) end
    ns.Fire("RUNTIMES", "gain")
end

-- A quest turned in: the reputation counted just before it was the quest's.
local function repQuest()
    questAt = clockNow()
    local back = false
    for i = #repRecent, 1, -1 do
        local r = repRecent[i]
        if questAt - r.at <= OWE then
            r.l.f = math.max(0, (tonumber(r.l.f) or 0) - r.n)
            back = true
        end
        table.remove(repRecent, i)
    end
    if back then ns.Fire("RUNTIMES", "gain") end
end

local RARE_CLASS = { rare = true, rareelite = true }

-- a name to keep: plain text, not the client's word for a creature not loaded yet (UNKNOWNOBJECT,
-- "Unbekannt"/"Unknown"; the real name is read the next time it is seen)
local function plainName(s)
    if type(s) ~= "string" or s == "" or #s > 60 or s:find("[|%c]") then return nil end
    if s == _G.UNKNOWNOBJECT or s == "Unknown" or s == "Unbekannt" then return nil end   -- l10n-ok: the client's words
    return s
end

-- Shapes AmisiaDB.rares (ADDON_LOADED): keys and NPC ids checked, names plain, the caps kept.
function RG.LearnedLoaded()
    if not AmisiaDB then return nil end
    local src = type(AmisiaDB.rares) == "table" and type(AmisiaDB.rares.list) == "table" and AmisiaDB.rares.list or {}
    local out, keys = {}, {}
    for key, set in pairs(src) do
        if type(key) == "string" and #key <= 40 and key:match("^[%w_%-]+$") and type(set) == "table" then
            local list = {}
            for npc, x in pairs(set) do
                local name = type(x) == "table" and plainName(x.n)
                local t = type(x) == "table" and tonumber(x.t)
                if type(npc) == "number" and npc >= 1 and npc <= MAX_ID and npc == math.floor(npc) and name and t and t > 0 then
                    list[#list + 1] = { npc = npc, n = name, t = math.floor(t) }
                end
            end
            table.sort(list, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.npc < b.npc end)
            if #list > 0 then
                local kept = {}
                for i = 1, math.min(#list, MAX_LEARN_KEY) do kept[list[i].npc] = { n = list[i].n, t = list[i].t } end
                out[key] = kept
                keys[#keys + 1] = { key = key, t = list[1].t }
            end
        end
    end
    if #keys > MAX_LEARN then
        table.sort(keys, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
        for i = MAX_LEARN + 1, #keys do out[keys[i].key] = nil end
    end
    AmisiaDB.rares = { v = 1, list = out }
    return AmisiaDB.rares
end

local function learnedDB()
    if not AmisiaDB then return nil end
    if type(AmisiaDB.rares) ~= "table" or AmisiaDB.rares.v ~= 1 or type(AmisiaDB.rares.list) ~= "table" then
        return RG.LearnedLoaded()
    end
    return AmisiaDB.rares
end

-- The rares learned for key: { { npc, name }, ... } in the order they were first seen.
function RG.Learned(key)
    local learnedSet = learnedDB()
    local set = learnedSet and key and learnedSet.list[key]
    if type(set) ~= "table" then return {} end
    local list = {}
    for npc, x in pairs(set) do list[#list + 1] = { npc, x.n, x.t } end
    table.sort(list, function(a, b) if a[3] ~= b[3] then return a[3] < b[3] end return a[1] < b[1] end)
    for i, x in ipairs(list) do list[i] = { x[1], x[2] } end
    return list
end

-- Whether npc was learned for key: a look-up, nothing built (the loot and dead-unit paths ask often).
function RG.IsLearned(key, npc)
    local learnedSet = AmisiaDB and AmisiaDB.rares
    local set = type(learnedSet) == "table" and type(learnedSet.list) == "table" and key and learnedSet.list[key]
    return type(set) == "table" and set[npc] ~= nil
end

-- Whether npc is a boss of key: of the game's order (the facts' npcs) or of the item data (D-152).
local function isBoss(key, npc)
    local f = ns.Runs.Fact(key)
    for _, id in ipairs(f and type(f.npcs) == "table" and f.npcs or {}) do
        if id == npc then return true end
    end
    local B = ns.BIS
    for _, e in ipairs(type(B) == "table" and type(B.DG) == "table" and B.DG or {}) do
        if e.key == key then return type(e.bossNames) == "table" and e.bossNames[npc] ~= nil end
    end
    return false
end

-- Dungeon key a creature seen now belongs to, and its map's keys: only in a 5-player dungeon (instance type "party"; a
-- raid's adds and bosses are no rares to learn). The map's only key; on a multi-dungeon map (D-106) the one stood in when
-- sure (a kill since entering), else the running clock's when a kill confirmed it; nil otherwise.
local function keyHere()
    local inst, kind = ns.RunTimes.InstanceNow()
    if not inst or kind ~= "party" then return nil end
    local keys = ns.Runs.KeysOf(inst)
    if #keys <= 1 then return keys[1], keys end
    local here, sure = ns.Runs.Here()
    if sure then
        for _, k in ipairs(keys) do
            if k == here then return k, keys end
        end
    end
    local l = ns.RunTimes.Live()
    if l and l.i == inst and type(l.s) == "table" and next(l.s) then return l.k, keys end
    return nil
end

-- unit (target, mouseover, a name plate): a rare creature inside a dungeon is remembered for it; not a
-- boss and not a rare (data or learned) of any dungeon of the map.
local function learn(unit)
    if not RARE_CLASS[ns.Plain(call(UnitClassification, unit)) or ""] then return end
    local npc = npcOf(call(UnitGUID, unit))
    if not npc then return end
    local key, keys = keyHere()
    if not key then return end
    for _, k in ipairs(keys) do
        if isBoss(k, npc) or ns.RunTimes.IsRare(k, npc) then return end
    end
    local name = plainName(ns.Plain(call(UnitName, unit)))
    local learnedSet = name and learnedDB()
    if not learnedSet then return end
    local fresh = learnedSet.list[key] == nil
    local set = learnedSet.list[key] or {}
    learnedSet.list[key] = set
    set[npc] = { n = name, t = time() }
    local n, nKeys = 0, 0
    for _ in pairs(set) do n = n + 1 end
    if fresh then
        for _ in pairs(learnedSet.list) do nKeys = nKeys + 1 end
    end
    -- over a cap: the shaping drops the oldest
    if n > MAX_LEARN_KEY or nKeys > MAX_LEARN then RG.LearnedLoaded() end
    -- "learned": the window and the dungeon bar draw again, the page Dungeons builds its boss list anew
    ns.Fire("RUNTIMES", "learned")
end
RG.Learn = learn

local MAX_COIN_ID = 999999
local MAX_COIN_KEY, MAX_COIN = 8, 80   -- learned currencies per key, keys

-- Shapes AmisiaDB.coins (ADDON_LOADED): keys and currency ids checked, names plain, the caps kept (the
-- newest stay).
function RG.CoinsLoaded()
    if not AmisiaDB then return nil end
    local src = type(AmisiaDB.coins) == "table" and type(AmisiaDB.coins.list) == "table" and AmisiaDB.coins.list or {}
    local out, keys = {}, {}
    for key, set in pairs(src) do
        if type(key) == "string" and #key <= 40 and key:match("^[%w_%-]+$") and type(set) == "table" then
            local list = {}
            for id, x in pairs(set) do
                local name = type(x) == "table" and plainName(x.n)
                local t = type(x) == "table" and tonumber(x.t)
                if type(id) == "number" and id >= 1 and id <= MAX_COIN_ID and id == math.floor(id) and name and t and t > 0 then
                    list[#list + 1] = { id = id, n = name, t = math.floor(t) }
                end
            end
            table.sort(list, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.id < b.id end)
            if #list > 0 then
                local kept = {}
                for i = 1, math.min(#list, MAX_COIN_KEY) do kept[list[i].id] = { n = list[i].n, t = list[i].t } end
                out[key] = kept
                keys[#keys + 1] = { key = key, t = list[1].t }
            end
        end
    end
    if #keys > MAX_COIN then
        table.sort(keys, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
        for i = MAX_COIN + 1, #keys do out[keys[i].key] = nil end
    end
    AmisiaDB.coins = { v = 1, list = out }
    return AmisiaDB.coins
end

local function coinsDB()
    if not AmisiaDB then return nil end
    if type(AmisiaDB.coins) ~= "table" or AmisiaDB.coins.v ~= 1 or type(AmisiaDB.coins.list) ~= "table" then
        return RG.CoinsLoaded()
    end
    return AmisiaDB.coins
end

-- The currencies of dungeon key: the data's (Data/DungeonData.lua coins), then the learned ones not among
-- them, { { id, name }, ... } (name: the client's when it knows the currency, else the one kept).
function RG.Coins(key)
    local out, seen = {}, {}
    local f = key and ns.Runs.Fact(key)
    for _, c in ipairs(f and type(f.coins) == "table" and f.coins or {}) do
        local id = type(c) == "table" and tonumber(c[1])
        if id and not seen[id] then
            seen[id] = true
            out[#out + 1] = { id, type(c[2]) == "string" and c[2] or nil }
        end
    end
    local store = AmisiaDB and AmisiaDB.coins
    local set = type(store) == "table" and type(store.list) == "table" and key and store.list[key]
    if type(set) == "table" then
        local list = {}
        for id, x in pairs(set) do
            if type(id) == "number" and not seen[id] and type(x) == "table" then list[#list + 1] = { id, x.n, tonumber(x.t) or 0 } end
        end
        table.sort(list, function(a, b) if a[3] ~= b[3] then return a[3] < b[3] end return a[1] < b[1] end)
        for _, x in ipairs(list) do out[#out + 1] = { x[1], x[2] } end
    end
    for _, c in ipairs(out) do
        local info = type(C_CurrencyInfo) == "table" and call(C_CurrencyInfo.GetCurrencyInfo, c[1])
        if type(info) == "table" then
            c[2] = plainName(ns.Plain(info.name)) or c[2]
            c[3] = ns.Plain(info.iconFileID)
        end
    end
    return out
end

-- Keeps currency id for dungeon key (the name from the client).
local function keepCoin(key, id)
    local store = coinsDB()
    if not store then return end
    local set = store.list[key]
    if set and set[id] then return end
    local info = type(C_CurrencyInfo) == "table" and call(C_CurrencyInfo.GetCurrencyInfo, id)
    local name = type(info) == "table" and plainName(ns.Plain(info.name))
    if not name then return end
    local fresh = set == nil
    set = set or {}
    store.list[key] = set
    set[id] = { n = name, t = time() }
    local n, nKeys = 0, 0
    for _ in pairs(set) do n = n + 1 end
    if fresh then
        for _ in pairs(store.list) do nKeys = nKeys + 1 end
    end
    if n > MAX_COIN_KEY or nKeys > MAX_COIN then RG.CoinsLoaded() end
    ns.Fire("RUNTIMES", "coin")
end

-- A currency gained now: inside a 5-player dungeon whose key is sure it is kept for that dungeon, unless a
-- quest was turned in within OWE seconds before or after (a quest's reward is not the dungeon's).
local function learnCoin(id)
    id = plainNum(id)
    if not id or id < 1 or id > MAX_COIN_ID or id ~= math.floor(id) then return end
    if busy.QUEST_COMPLETE or (questAt and clockNow() - questAt <= OWE) then return end
    local key = keyHere()
    if not key then return end
    local at = clockNow()
    local function commit()
        if questAt and math.abs(questAt - at) <= OWE then return end
        keepCoin(key, id)
    end
    if C_Timer and C_Timer.After then C_Timer.After(OWE + 0.1, commit) else commit() end
end

-- CURRENCY_DISPLAY_UPDATE (currency id, amount, change): a rise; CHAT_MSG_CURRENCY: the own line with
-- the currency's link ("Ihr erhaltet: [...]")
local function onCurrency(id, _, change)
    change = plainNum(change)
    if change and change > 0 then learnCoin(id) end
end
local function onCurrencyLine(text)
    text = ns.Plain(text)
    local id = type(text) == "string" and text:match("|Hcurrency:(%d+)")
    if id then learnCoin(tonumber(id)) end
end

-- Events
-- A world entered (also after a /reload): the readings start again from here, nothing counted.
local function sync()
    xpStep(false)
    moneyStep(false)
end

ns.OnEvent("PLAYER_ENTERING_WORLD", function() bar, purse = nil, nil; sync() end)
ns.OnEvent("PLAYER_XP_UPDATE", function() xpStep(true) end)
ns.OnEvent("PLAYER_MONEY", function() moneyStep(true) end)
-- after a fight the values are plain again: what a secret reading skipped
ns.OnEvent("PLAYER_REGEN_ENABLED", function()
    xpStep(true)
    moneyStep(true)
    seeUnit("target")
end)
ns.OnEvent("ENCOUNTER_END", function() xpStep(true); moneyStep(true) end)
ns.OnEvent("QUEST_TURNED_IN", function(_, xp, money)
    quest("x", xp)
    quest("g", money)
    repQuest()
end)
ns.OnEvent("PLAYER_TARGET_CHANGED", function() meetUnit("target") end)
ns.OnEvent("UNIT_HEALTH", function(unit) if ns.Plain(unit) == "target" then seeUnit("target") end end)
ns.OnEvent("UPDATE_MOUSEOVER_UNIT", function() meetUnit("mouseover") end)
ns.OnEvent("NAME_PLATE_UNIT_ADDED", function(unit)
    unit = ns.Plain(unit)
    if type(unit) == "string" then RG.Learn(unit) end
end)
ns.OnEvent("LOOT_OPENED", seeLoot)
ns.OnEvent("CHAT_MSG_LOOT", function(text) onLoot(text) end)
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function(id) itemArrived(id) end)
ns.OnEvent("CHAT_MSG_COMBAT_FACTION_CHANGE", function(text) onFaction(text) end)
ns.OnEvent("CURRENCY_DISPLAY_UPDATE", function(id, amount, change) onCurrency(id, amount, change) end)
ns.OnEvent("CHAT_MSG_CURRENCY", function(text) onCurrencyLine(text) end)
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then
        RG.LearnedLoaded()
        RG.CoinsLoaded()
    end
end)
-- a new clock counts from the bar and the purse as they are now
ns.Listen("RUNTIMES", function(what)
    if what == "start" then
        owe, recent, pending, repRecent = {}, {}, {}, {}
        sync()
    elseif what == "done" then
        -- the clock's record became the run's: what still waits or may be taken back goes there
        local run = ns.RunTimes.lastDone.run
        for _, list in ipairs({ pending, recent, repRecent }) do
            for _, p in pairs(list) do p.l = run end
        end
    elseif what == "end" then
        pending = {}
    end
end)

RG._reset = function()
    bar, purse, owe, recent, busy = nil, nil, {}, {}, {}
    pending, repRecent, questAt, lootMatch, repMatch = {}, {}, nil, nil, nil
end
end)
