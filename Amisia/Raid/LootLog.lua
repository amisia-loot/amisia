-- Loot log (F-261, D-194): rare-or-better items anyone looted in chat sight, with the boss killed in the same
-- instance at most BOSS_FOR s before (LOOT_ITEM* lines, never quest rewards, purchases or crafts). Where it records
-- follows record.lootLog. AmisiaDB.lootLog = { v = 1, list = { { t, who, id, n, q, nm, boss, zone } } }, oldest first.
-- Local only. Page: UI/Pages/LootLog.lua.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local LL = {}
ns.LootLog = LL

local MAX = 200
LL.MAX = MAX
local BOSS_FOR = 300
local MAX_TEXT = 64
local MAX_ITEM = 100

local function text(v, max)
    v = ns.Plain(v)
    if type(v) ~= "string" then return nil end
    v = ns.CleanNote(v, max or MAX_TEXT)
    return v ~= "" and v or nil
end

local shapedFor

local function shape(d)
    local keep = {}
    for _, e in ipairs(type(d.list) == "table" and d.list or {}) do
        if type(e) == "table" and type(e.t) == "number" and type(e.id) == "number" and e.id > 0
            and type(e.who) == "string" and e.who ~= "" then
            keep[#keep + 1] = { t = e.t, who = e.who:sub(1, MAX_TEXT), id = math.floor(e.id),
                n = math.max(1, math.floor(tonumber(e.n) or 1)), q = math.floor(tonumber(e.q) or 3),
                nm = type(e.nm) == "string" and e.nm ~= "" and e.nm:sub(1, MAX_ITEM) or nil,
                boss = type(e.boss) == "string" and e.boss ~= "" and e.boss:sub(1, MAX_TEXT) or nil,
                zone = type(e.zone) == "string" and e.zone ~= "" and e.zone:sub(1, MAX_TEXT) or nil }
        end
    end
    while #keep > MAX do table.remove(keep, 1) end
    d.v, d.list = 1, keep
end

local function store()
    if not AmisiaDB then return nil end
    local d = AmisiaDB.lootLog
    if type(d) ~= "table" or d.v ~= 1 then
        d = { v = 1, list = type(d) == "table" and d.list or {} }
        AmisiaDB.lootLog = d
    end
    if shapedFor ~= d then
        shape(d)
        shapedFor = d
    end
    return d
end

function LL.List()
    local d = store()
    return d and d.list or {}
end

function LL.Clear()
    local d = store()
    if not d then return 0 end
    local n = #d.list
    d.list = {}
    if ns.RefreshSoon then ns.RefreshSoon() end
    return n
end

function LL.Mode()
    local m = ns.Get("record.lootLog")
    return (m == "dungeon" or m == "always") and m or "raid"
end

local function where()
    local name, kind, _, _, _, _, _, inst = GetInstanceInfo()
    return ns.Plain(kind), text(name), ns.Plain(inst)
end

function LL.Records(kind)
    local mode = LL.Mode()
    if kind == "raid" then return true end
    if kind == "party" then return mode ~= "raid" end
    return mode == "always"
end

-- The loot lines only (most specific first: a single-item pattern would also take a line ending in "x3"),
-- built on first use, when the global strings are certainly there.
local matchers
local function getMatchers()
    if matchers then return matchers end
    matchers = {}
    for _, m in ipairs({ { "LOOT_ITEM_SELF_MULTIPLE", true, true }, { "LOOT_ITEM_SELF", true, false },
                         { "LOOT_ITEM_MULTIPLE", false, true }, { "LOOT_ITEM", false, false } }) do
        local fn = type(_G[m[1]]) == "string" and ns.BuildMatcher(_G[m[1]])
        if fn then matchers[#matchers + 1] = { match = fn, mine = m[2], hasCount = m[3] } end
    end
    return matchers
end
function LL._resetMatchers() matchers = nil end

local function parse(line)
    for _, m in ipairs(getMatchers()) do
        local a = m.match(line)
        if a then
            local who, link, count
            if m.mine then
                who, link, count = ns.UnitFullName("player"), a[1], m.hasCount and a[2] or 1
            else
                who, link, count = a[1], a[2], m.hasCount and a[3] or 1
            end
            if type(who) == "string" and who ~= "" and type(link) == "string" then
                return ns.FullName(who), link, tonumber(count) or 1
            end
        end
    end
    return nil
end

local lastKill

local function onKill(_, name)
    local _, _, inst = where()
    lastKill = { name = text(name), inst = inst, t = time() }
end

local function onLoot(line)
    line = ns.Plain(line)
    if type(line) ~= "string" then return end
    local kind, zone, inst = where()
    if not LL.Records(kind) then return end
    local who, link, count = parse(line)
    if not who then return end
    local id = tonumber(link:match("item:(%d+)"))
    if not id or (ns.IGNORE and ns.IGNORE[id]) then return end
    local q = ns.LinkQuality(link)
    if not q or q < (ns.MIN_QUALITY or 3) then return end
    local d = store()
    if not d then return end
    local t = time()
    local boss
    if lastKill and lastKill.name and lastKill.inst == inst and t - lastKill.t <= BOSS_FOR then boss = lastKill.name end
    local list = d.list
    list[#list + 1] = { t = t, who = who:sub(1, MAX_TEXT), id = id, n = math.max(1, math.floor(count)), q = q,
        nm = text(link:match("|h%[(.-)%]|h"), MAX_ITEM), boss = boss, zone = zone }
    while #list > MAX do table.remove(list, 1) end
    if ns.RefreshSoon then ns.RefreshSoon() end
end

ns.OnEvent("CHAT_MSG_LOOT", onLoot)
ns.OnEvent("ENCOUNTER_END", function(enc, name, _, _, success)
    if tonumber(ns.Plain(success)) == 1 then onKill(enc, name) end
end)
ns.OnEvent("BOSS_KILL", onKill)

-- Text for the page: name, search, CSV
-- The item's name: the client's, else the one from the loot line.
function LL.ItemName(e)
    local name = C_Item.GetItemInfo(e.id)
    return name or e.nm or ns.ItemName(e.id)
end

function LL.Matches(e, q, words)
    if (e.q or 0) < (q or 0) then return false end
    if not words or #words == 0 then return true end
    local hay = ns.Fold(table.concat({ e.who or "", LL.ItemName(e), e.boss or "", e.zone or "" }, " "))
    for _, w in ipairs(words) do
        if not hay:find(w, 1, true) then return false end
    end
    return true
end

function LL.Words(search)
    local out = {}
    for w in ns.Fold(search or ""):gmatch("%S+") do out[#out + 1] = w end
    return out
end

local function csvField(v)
    v = tostring(v == nil and "" or v)
    if v:find('[",\r\n]') then v = '"' .. v:gsub('"', '""') .. '"' end
    return v
end

local function qualityName(q)
    return _G["ITEM_QUALITY" .. tostring(q) .. "_DESC"] or tostring(q)
end

function LL.CSV(entries)
    local lines = { table.concat({ csvField(L["Wann"]), csvField(L["Spieler"]), csvField("Item"), csvField("ItemID"),
        csvField(L["Anzahl"]), csvField(L["Qualität"]), csvField("Boss"), csvField(L["Instanz"]) }, ",") }
    for _, e in ipairs(entries or {}) do
        lines[#lines + 1] = table.concat({ csvField(date("%Y-%m-%d %H:%M", e.t)), csvField(e.who), csvField(LL.ItemName(e)),
            csvField(e.id), csvField(e.n or 1), csvField(qualityName(e.q)), csvField(e.boss), csvField(e.zone) }, ",")
    end
    return table.concat(lines, "\n")
end
end)
