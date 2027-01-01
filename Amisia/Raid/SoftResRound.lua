-- SR round (F-309, spec docs/specs/2026-12-15-sr-fenster.md, D-233): raiders make their soft-reserves in the game. The host (an officer
-- in the officer view, or raid leader/assistant in an own raid on Forever) starts a round; its list is his AmisiaDB.softres
-- with the round in softres.round. Control messages only, no blob (D-233): SS/SW/SA/SH/SX/SI, handover SG/SK (docs/ARCHITECTURE.md).
-- A round is taken only from a sender in the own raid who leads or assists or is an officer of the own guild; a request
-- counts only for the sender the server names. Raiders without Amisia whisper "!sr [Item]" / "!sr weg [Item]".
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local R = {}
ns.SRRound = R

local GetItemInfo = C_Item.GetItemInfo
local chatLink = ns.ItemChatLink

local MAX_SR = 5
local MAX_ITEM = 9999999
local SS_OPEN_EVERY, SS_CLOSED_EVERY, SS_GAP, SS_BUSY = 60, 240, 2, 8
local ASK_GAP = 10
local PENDING_FOR = 30
local REQ_PER_MIN = 30
local SI_BYTES = 230
local LANE = 1                    -- CommSend's opts.first of every round message: before the rest, behind roll starts
local SI_FIRST, SI_GAP, SI_WAIT = 0.1, 1.5, 0.5   -- seconds from a change to its SI: after a pause, after another SI, while one waits
local WHOLE_TIME = 1.2            -- about so long the group's list takes for every ten entries
local ASK_COLLECT, ASK_MANY, WHOLE_GAP = 1.5, 3, 5   -- askers within this many seconds; from so many on the group gets the list once; at most every
local MAX_NAME = 48

-- RAID (5) is never sent; its number stays taken
R.RESULT = { OK = 0, FULL = 1, DUP = 2, CLOSED = 3, ITEM = 4, RAID = 5, NOTRES = 6, BUSY = 7, HARD = 8, LOST = 9 }
local RES = R.RESULT

local function now() return GetTime() end
local function me() return ns.UnitFullName("player") end
local report = ns.ReportError

local function listName(raw)
    local n = ns.TrustName(raw) or raw
    n = ns.FullName(ns.StripOwnRealm(n) or n)
    if not n or #n > MAX_NAME or n:find("[%d,;:=|%c]") then return nil end
    return n:sub(1, 1):upper() .. n:sub(2)
end

local function raidRank(name)
    if not ns.HomeGroup() then return nil end
    for i = 1, GetNumGroupMembers() or 0 do
        local raw, rank = GetRaidRosterInfo(i)
        local n = ns.FullName(ns.Plain(raw))
        if n and ns.SameNameInGroup(n, name) then return tonumber(ns.Plain(rank)) or 0 end
    end
    return nil
end

local function chan()
    if ns.HomeRaid() then return "RAID" end
    if ns.HomeGroup() then return "PARTY" end
    return nil
end

function R.CanHost()
    if not ns.FOREVER or not ns.HomeGroup() then return false end
    if ns.IsOfficerView() then return true end
    return ns.Plain(UnitIsGroupLeader("player")) == true or ns.Plain(UnitIsGroupAssistant("player")) == true
end

local function facts()
    local F = ns.DUNGEON_FACTS
    return type(F) == "table" and type(F.list) == "table" and F.list or {}
end

function R.Raids()
    local out = {}
    for _, e in ipairs(facts()) do
        if type(e) == "table" and e.kind == "raid" and type(e.key) == "string" and type(e.name) == "string" then
            out[#out + 1] = { key = e.key, name = e.name }
        end
    end
    return out
end

local function factOf(key)
    for _, e in ipairs(facts()) do
        if type(e) == "table" and e.key == key and e.kind == "raid" then return e end
    end
    return nil
end

function R.RaidName(key)
    local e = factOf(key)
    return e and e.name or tostring(key or "?")
end

function R.HereKey()
    local _, kind, _, _, _, _, _, inst = GetInstanceInfo()
    if ns.Plain(kind) ~= "raid" then return nil end
    inst = tonumber(ns.Plain(inst))
    for _, e in ipairs(facts()) do
        if type(e) == "table" and e.kind == "raid" and e.inst == inst then return e.key end
    end
    return nil
end

local function quality(id)
    local known = AmisiaDB and AmisiaDB.itemNames and AmisiaDB.itemNames[id]
    local q = known and known.q
    local _, _, iq = GetItemInfo(id)
    return iq or q
end
R.Quality = quality

local lootCache, lootGear = {}, nil
local LOOT_KEEP = 60

local PROF_NAMES = { [1] = L["Lederverarbeitung"], [2] = L["Schneiderei"], [3] = L["Ingenieurskunst"], [4] = L["Schmiedekunst"],
    [5] = L["Kochkunst"], [6] = L["Alchemie"], [7] = L["Erste Hilfe"], [8] = L["Verzauberkunst"], [9] = L["Angeln"] }
local function recipeProf(id)
    local f = C_Item and C_Item.GetItemInfoInstant
    if not f then return nil end
    local ok, _, _, _, _, _, class, sub = pcall(f, id)
    if not ok or ns.Plain(class) ~= 9 then return nil end
    sub = tonumber(ns.Plain(sub)) or 0
    local name
    local info = (C_Item and C_Item.GetItemSubClassInfo) or _G.GetItemSubClassInfo
    if info then
        local okName, n = pcall(info, 9, sub)
        if okName and type(ns.Plain(n)) == "string" and n ~= "" then name = n end
    end
    return sub, PROF_NAMES[sub] or name or L["Rezepte"]
end
ns.Listen("DROPS_CHANGED", function() lootCache = {} end)
-- The set pieces of a token: { { id, class, list = spec keys } }; empty for any other item (or without the module Dungeons & Raids).
function R.Pieces(token)
    local TT = ns.TierTokens
    return TT and TT.Pieces and TT.Pieces(token) or {}
end

-- The specs a set piece is made for, as text; "" for every spec.
function R.PieceSpecs(p)
    local TT = ns.TierTokens
    return TT and TT.SpecText and TT.SpecText(p) or ""
end

-- The raid's loot as the round window shows it: { bosses = { { name, npc, items } }, trash = { ids }, all = { [id] = true }, piece = { [set
-- piece] = its token } }: a piece whose token the raid drops stands only under the token (F-387), it stays reservable.
-- Bosses in game order; an item whose source names no boss of the order goes to trash. Grey items and the other faction's
-- boss heads never show (F-337). Kept until the item data changes; without item data only the drop records.
function R.Loot(key)
    local d = ns.HasData and ns.HasData("GEAR") and ns.Data("GEAR") or nil
    if lootGear ~= d then lootCache, lootGear = {}, d end
    local fac = ns.OwnFaction and ns.OwnFaction() or ""
    local c = lootCache[key]
    if c and c.fac == fac and now() - c.t < LOOT_KEEP then return c.res end
    local e = factOf(key)
    local res = { bosses = {}, trash = {}, recipes = {}, all = {}, piece = {} }
    if not e then return res end
    local byName, seen = {}, {}
    for i, name in ipairs(type(e.order) == "table" and e.order or {}) do
        local npc = type(e.npcs) == "table" and tonumber(e.npcs[i]) or nil
        -- F-343: bonus boss the clear does not need.
        local b = { name = name, npc = npc and npc > 0 and npc or nil, items = {},
            bonus = ns.Gear and ns.Gear.IsBonusBoss and ns.Gear.IsBonusBoss(e.name, name) or nil }
        res.bosses[#res.bosses + 1] = b
        byName[name:lower()] = b
    end
    local function add(list, id)
        id = tonumber(id)
        if not id or seen[id] then return end
        if quality(id) == 0 or ns.OtherSideHead(id) then return end
        seen[id] = true
        res.all[id] = true
        list[#list + 1] = id
    end
    if d and type(d.S) == "table" and type(d.I) == "table" then
        local raidName = e.name:lower()
        local trashName = "trash (" .. raidName .. ")"
        local srcTo = {}
        for n, rec in ipairs(d.S) do
            if type(rec) == "table" and (rec[1] == "X" or rec[1] == "D") and type(rec[2]) == "string"
                and rec[2]:lower() == raidName then
                srcTo[n] = type(rec[3]) == "string" and byName[rec[3]:lower()] or false
            elseif type(rec) == "table" and rec[1] == "W" and type(rec[2]) == "string" and rec[2]:lower() == trashName then
                srcTo[n] = false
            end
        end
        local first = ns.Gear and ns.Gear.FIRST_SOURCE or 11
        local ids = {}
        for id, row in pairs(d.I) do
            if type(row) == "table" then
                for i = first, #row do
                    local b = srcTo[row[i]]
                    if b ~= nil then ids[#ids + 1] = { id = id, b = b } break end
                end
            end
        end
        table.sort(ids, function(a, b) return a.id < b.id end)
        for _, x in ipairs(ids) do add(x.b and x.b.items or res.trash, x.id) end
        local bl = type(d.BL) == "table" and d.BL or {}
        for _, b in ipairs(res.bosses) do
            for _, id in ipairs(b.npc and type(bl[b.npc]) == "table" and bl[b.npc] or {}) do add(b.items, id) end
        end
        -- F-319: the Forever raids' loot tables name things no item table describes yet, by boss name.
        local rb = type(d.RB) == "table" and type(d.RB[key]) == "table" and d.RB[key] or {}
        for boss, list in pairs(rb) do
            local b = type(boss) == "string" and byName[boss:lower()]
            if type(list) == "table" then
                for _, id in ipairs(list) do add(b and b.items or res.trash, id) end
            end
        end
    end
    local bossOf = {}
    for _, b in ipairs(res.bosses) do
        if b.npc then bossOf[b.npc] = b end
        local more = {}
        for id in pairs(b.npc and ns.DropItems and ns.DropItems(b.npc) or {}) do more[#more + 1] = id end
        table.sort(more)
        for _, id in ipairs(more) do add(b.items, id) end
    end
    local dd = ns.DropsDB and ns.DropsDB()
    if dd and type(dd.k) == "table" and type(e.inst) == "number" then
        local more = {}
        for _, r in pairs(dd.k) do
            if type(r) == "table" and r.inst == e.inst and not bossOf[r.npc] and type(r.it) == "table" then
                for id in pairs(r.it) do more[#more + 1] = id end
            end
        end
        table.sort(more)
        for _, id in ipairs(more) do add(res.trash, id) end
    end
    for id in pairs(res.all) do
        for _, p in ipairs(R.Pieces(id)) do res.piece[p.id] = id end
    end
    if next(res.piece) then
        local function tokensOnly(list)
            local out = {}
            for _, id in ipairs(list) do if not res.piece[id] then out[#out + 1] = id end end
            return out
        end
        for _, b in ipairs(res.bosses) do b.items = tokensOnly(b.items) end
        res.trash = tokensOnly(res.trash)
    end
    local recipeIds = {}
    for id in pairs(res.all) do recipeIds[#recipeIds + 1] = id end
    local P = ns.HasData and ns.HasData("PROFESSIONS") and ns.Data("PROFESSIONS") or nil
    if P and type(P.I) == "table" and next(bossOf) then
        for id, text in pairs(P.I) do
            if type(text) == "string" then
                for npc in text:gmatch("D(%d+)") do
                    if bossOf[tonumber(npc)] then
                        if not res.all[id] then add(bossOf[tonumber(npc)].items, id) end
                        recipeIds[#recipeIds + 1] = id
                        break
                    end
                end
            end
        end
    end
    table.sort(recipeIds)
    local byProf, done = {}, {}
    for _, id in ipairs(recipeIds) do
        local sub, name = recipeProf(id)
        if sub and not done[id] then
            done[id] = true
            local g = byProf[sub]
            if not g then
                g = { sub = sub, name = name, items = {} }
                byProf[sub] = g
                res.recipes[#res.recipes + 1] = g
            end
            g.items[#g.items + 1] = id
        end
    end
    table.sort(res.recipes, function(a, b) return a.name < b.name end)
    lootCache[key] = { res = res, t = now(), fac = fac }
    return res
end

-- Whether item may be reserved in a round for key: any item the client can name (also one the data lacks); ids out of
-- range never.
function R.Allowed(key, item)
    item = tonumber(item)
    if not item or item < 1 or item > MAX_ITEM or item % 1 ~= 0 then return false end
    if R.Loot(key).all[item] then return true end
    local f = C_Item and C_Item.GetItemInfoInstant
    if f then
        local ok, id = pcall(f, item)
        return ok and ns.Plain(id) ~= nil
    end
    return GetItemInfo(item) ~= nil
end

-- Whether an item is something for a class (F-386, the window's class filter): a set token by its pieces, an item with a class limit by it, a weapon
-- or armour by what the class can use at 60 and has a use for. Anything else (recipes, trophies, an item the data lacks) is for everyone.
local BLOWS = { "STR", "AGI", "AP", "RAP", "EXP" }
local TANKING = { "DEF", "BLOCK", "BLOCKVAL", "DODGE", "PARRY" }
local SPELL = { "SPP", "SPD", "HEAL", "SPEN", "MP5" }
local SCHOOLS = { SP_HOLY = { PALADIN = true, PRIEST = true }, SP_SHADOW = { PRIEST = true, WARLOCK = true }, SP_FIRE = { MAGE = true, WARLOCK = true, SHAMAN = true },
    SP_FROST = { MAGE = true, SHAMAN = true }, SP_NATURE = { SHAMAN = true, DRUID = true }, SP_ARCANE = { MAGE = true, DRUID = true } }
local TANKS = { WARRIOR = true, PALADIN = true, DRUID = true }
local HEALERS = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
local NO_SPELLS = { WARRIOR = true, ROGUE = true, HUNTER = true }
local NO_BLOWS = { MAGE = true, PRIEST = true, WARLOCK = true }

-- What an item's stats are for: no tank gear for who does not tank, no healing gear for who does not heal, one school's damage only for who casts it,
-- no pure spell gear for warriors, rogues and hunters, no pure physical gear for the cloth casters, no bare agility for paladins.
local function useful(item, class)
    local s = ns.Gear.ScannedStats(item) or ns.Gear.ComputedStats(item)
    if not s then return true end
    local function has(k) return (tonumber(s[k]) or 0) ~= 0 end
    local function any(keys)
        for _, k in ipairs(keys) do if has(k) then return true end end
        return false
    end
    if any(TANKING) and not TANKS[class] then return false end
    local blows = any(BLOWS)
    local school, own = false, false
    for k, classes in pairs(SCHOOLS) do
        if has(k) then school, own = true, own or classes[class] == true end
    end
    if school and not own and not any({ "SPP", "SPD", "HEAL" }) then return blows and not NO_BLOWS[class] end
    if has("HEAL") and not has("SPP") and s.HEAL >= 2 * (s.SPD or 0) and not blows and not HEALERS[class] then return false end
    if class == "PALADIN" and has("AGI") and not any({ "STR", "AP", "INT" }) and not any(TANKING) then return false end
    local spells = school or any(SPELL) or (class ~= "HUNTER" and has("INT"))
    if NO_SPELLS[class] then return blows or any(TANKING) or not spells end
    if NO_BLOWS[class] then return spells or not blows end
    return true
end
local classKept = {}           -- the answers by class and item (the item data does not change in a session)
local forClass
function R.ForClass(item, class)
    if not class then return true end
    local kept = classKept[class]
    if not kept then
        kept = {}
        classKept[class] = kept
    end
    if kept[item] == nil then kept[item] = forClass(item, class) end
    return kept[item]
end
forClass = function(item, class)
    local pieces = R.Pieces(item)
    if #pieces > 0 then
        for _, p in ipairs(pieces) do if p.class == class then return true end end
        return false
    end
    local Gear = ns.Gear
    local row = Gear and Gear.Item and Gear.Item(item)
    if not row then return true end
    if (tonumber(row[8]) or 0) > 0 and not Gear.HasClassBit(row[8], class) then return false end
    if row[2] ~= 2 and row[2] ~= 4 then return true end
    return Gear.Usable(class, row, 60) and useful(item, class) or false
end

-- The order and the kind of the window's items (F-388): set tokens, weapons, shields and off-hands, armour from head to feet, cloaks, jewellery, the rest;
-- with a class the lighter pieces it can wear too come last; then quality and name.
local MAIN_ARMOR = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2, PRIEST = 1, MAGE = 1, WARLOCK = 1 }
local PLACE = { ["2HWEAPON"] = 11, WEAPON = 12, WEAPONMAINHAND = 13, WEAPONOFFHAND = 14, RANGED = 15, RANGEDRIGHT = 15, THROWN = 16, RELIC = 17, SHIELD = 18, HOLDABLE = 19,
    HEAD = 31, SHOULDER = 32, CHEST = 33, ROBE = 33, WRIST = 34, HAND = 35, WAIST = 36, LEGS = 37, FEET = 38, CLOAK = 71, NECK = 72, FINGER = 73, TRINKET = 74 }
local LIGHTER = 60                -- added to armour below the class's own kind: behind everything else (91-98)
local function armorKind(row)
    local sub = tonumber(row[3])
    return row[2] == 4 and row[1] ~= "CLOAK" and sub and sub >= 1 and sub <= 4 and sub or nil
end
function R.Place(item, class)
    if #R.Pieces(item) > 0 then return 1 end
    local row = ns.Gear and ns.Gear.Item and ns.Gear.Item(item)
    local place = row and (row[2] == 2 or row[2] == 4) and PLACE[row[1]] or 90
    local kind = place < 90 and armorKind(row)
    if class and kind and kind < (MAIN_ARMOR[class] or 0) then place = place + LIGHTER end
    return place
end

-- Armour below the class's own kind ("cloth" for a paladin): it can wear it, but looks for it last.
function R.IsLighter(item, class) return class ~= nil and R.Place(item, class) > 90 end

function R.Sorted(ids, class)
    local list = {}
    for _, id in ipairs(ids) do
        local row = ns.Gear and ns.Gear.Item and ns.Gear.Item(id)
        list[#list + 1] = { id = id, place = R.Place(id, class), kind = row and armorKind(row) or 0, q = quality(id) or 1, name = ns.ItemName(id) }
    end
    table.sort(list, function(a, b)
        if a.place ~= b.place then return a.place < b.place end
        if a.kind ~= b.kind then return a.kind > b.kind end
        if a.q ~= b.q then return a.q > b.q end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    local out = {}
    for i, x in ipairs(list) do out[i] = x.id end
    return out
end

-- "Kopf, Platte", "Zweihand, Schwerter", "Hals" in the client's words; "" for what is no gear.
function R.KindText(item)
    if #R.Pieces(item) > 0 then return L["Set-Marke"] end
    local row = ns.Gear and ns.Gear.Item and ns.Gear.Item(item)
    if not row or (row[2] ~= 2 and row[2] ~= 4) then return "" end
    local slot = _G["INVTYPE_" .. tostring(row[1])]
    local info = (C_Item and C_Item.GetItemSubClassInfo) or _G.GetItemSubClassInfo
    local kind
    if info and (row[2] == 2 or armorKind(row)) then
        local ok, name = pcall(info, row[2], tonumber(row[3]) or 0)
        name = ok and ns.Plain(name)
        kind = type(name) == "string" and name ~= "" and name or nil
    end
    slot = type(slot) == "string" and slot ~= "" and slot or nil
    return slot and kind and slot ~= kind and (slot .. ", " .. kind) or slot or kind or ""
end

local function srTimes(sr, item, name) return ns.SoftResTimes(sr, item, name) end

local function spellingIn(sr, name)
    local roster = ns.GroupRoster()
    for _, names in pairs(sr.byItem or {}) do
        for _, n in ipairs(names) do
            if ns.SameNameIn(n, name, roster) then return n end
        end
    end
    return name
end

local function holds(sr, name, item)
    local roster = ns.GroupRoster()
    local total, here = 0, 0
    for it, names in pairs(sr.byItem or {}) do
        for _, n in ipairs(names) do
            if ns.SameNameIn(n, name, roster) then
                local t = srTimes(sr, it, n)
                total = total + t
                if it == item then here = here + t end
            end
        end
    end
    return total, here
end

local function itemsOf(sr, name)
    local roster, out = ns.GroupRoster(), {}
    for it, names in pairs(sr.byItem or {}) do
        for _, n in ipairs(names) do
            if ns.SameNameIn(n, name, roster) then
                for _ = 1, srTimes(sr, it, n) do out[#out + 1] = it end
            end
        end
    end
    table.sort(out)
    return out
end
R.ItemsOf = itemsOf

local function addOne(sr, item, name)
    sr.byItem[item] = sr.byItem[item] or {}
    local names = sr.byItem[item]
    for _, n in ipairs(names) do
        if n == name then
            sr.times[item] = sr.times[item] or {}
            sr.times[item][name] = srTimes(sr, item, name) + 1
            sr.count = (tonumber(sr.count) or 0) + 1
            return
        end
    end
    names[#names + 1] = name
    table.sort(names)
    sr.count = (tonumber(sr.count) or 0) + 1
end

local function removeOne(sr, item, name)
    local names = sr.byItem[item]
    if not names then return false end
    local roster = ns.GroupRoster()
    for i, n in ipairs(names) do
        if ns.SameNameIn(n, name, roster) then
            local t = srTimes(sr, item, n)
            if t > 1 then
                sr.times[item][n] = t - 1
                if t - 1 == 1 then sr.times[item][n] = nil end
                if sr.times[item] and next(sr.times[item]) == nil then sr.times[item] = nil end
            else
                table.remove(names, i)
                if sr.times[item] then
                    sr.times[item][n] = nil
                    if next(sr.times[item]) == nil then sr.times[item] = nil end
                end
                if #names == 0 then sr.byItem[item] = nil end
            end
            sr.count = math.max(0, (tonumber(sr.count) or 1) - 1)
            return true
        end
    end
    return false
end

local function expanded(sr, item)
    local out = {}
    for _, n in ipairs(sr.byItem[item] or {}) do
        for _ = 1, srTimes(sr, item, n) do out[#out + 1] = n end
    end
    table.sort(out)
    return out
end

local function hashOf(items, hard, extra)
    local ids = {}
    for id, names in pairs(items) do if #names > 0 then ids[#ids + 1] = id end end
    table.sort(ids)
    local parts = {}
    for i, id in ipairs(ids) do parts[i] = id .. "=" .. table.concat(items[id], ",") end
    local h = ns.SortedKeys(hard or {})
    if #h > 0 then parts[#parts + 1] = "H=" .. table.concat(h, ",") end
    if type(extra) == "table" and #extra > 0 then parts[#parts + 1] = "X=" .. table.concat(extra, ",") end
    return ns.Checksum(table.concat(parts, ";"))
end

local function hostItems(sr)
    local items = {}
    for item in pairs(sr.byItem or {}) do items[item] = expanded(sr, item) end
    return items
end

local function reservers(sr)
    local set, n = {}, 0
    for _, names in pairs(sr.byItem or {}) do
        for _, name in ipairs(names) do
            if not set[name] then set[name] = true; n = n + 1 end
        end
    end
    return n
end

-- F-360: who had reserved what when the round was opened again: { [name] = { item, ... sorted } }, from entries { [item] = { names } }.
local function snapshot(items)
    local base = {}
    for item, names in pairs(items) do
        for _, n in ipairs(names) do
            base[n] = base[n] or {}
            table.insert(base[n], item)
        end
    end
    for _, list in pairs(base) do table.sort(list) end
    return base
end

-- The entry of name in such a stand: its spelling there and the items, or nil.
local function baseOf(base, name)
    if type(base) ~= "table" or not name then return nil end
    if base[name] then return name, base[name] end
    local roster = ns.GroupRoster()
    for n, items in pairs(base) do
        if ns.SameNameIn(n, name, roster) then return n, items end
    end
    return nil
end

local function hosted()
    local sr = AmisiaDB and AmisiaDB.softres
    if not sr or sr.from or type(sr.round) ~= "table" then return nil, nil end
    return sr.round, sr
end
R.Hosted = hosted

local function isOpen(round)
    if not round or not round.open then return false end
    return not round.ends or ns.ServerTime() < round.ends
end

local lastSS
local ssSoon = false
local gen = 0
local prevList
local hashCache
local giveChanged                  -- F-317: a change while the round is offered goes to the new host too (set below)
local giving                       -- F-317, the old host: { to, name, n, id, at } (here: R.Finish and R.Cancel drop it)
local handedTo                     -- F-317: { name, id, at } the round this client handed over (the "!sr" hint)
local askedBy = {}
local ASKED_GAP = 10
local ASKED_SAME_GAP = 120
local ROUND_TTL = 12 * 3600        -- a round older than this ends by itself
local reqTimes = {}

local function flags(round)
    local f = (round.dup and "d" or "") .. (round.hidden and "h" or "")
    return f ~= "" and f or "-"
end

-- F-360: tells that the round is open again, for whom, and the how many-eth time (a new number: a new stand to compare with).
-- Goes with every SS, so a lost one is made up for (target: one asker by whisper, else the group).
local function sendSO(round, target)
    if not round.reopened or not isOpen(round) then return end
    local channel = target and "WHISPER" or chan()
    if channel then
        ns.CommSend("SO", { tostring(round.id), round.late and "l" or "r", tostring(round.reopened) }, channel, target,
            { ttl = 60, key = not target and "SO" or nil, first = LANE })
    end
end

-- F-428: the rounds whose hosts were gone and that another took over: AmisiaDB.srTook = { { id = the new round's, ids = { the rounds it
-- runs in place of, oldest first }, by = its host, hand = how often it was handed over since, over = it has ended, mine = this client took
-- or led it } }. Kept apart from the list and over a /reload: an old host back hours later must not start his round again.
local MAX_TOOK = 8
local SU_EVERY = 50
local suAt = -1e9

local function tookList()
    local out, t = {}, ns.ServerTime()
    for _, e in ipairs(type(AmisiaDB.srTook) == "table" and AmisiaDB.srTook or {}) do
        if type(e) == "table" and type(e.id) == "number" and type(e.ids) == "table" and t - e.id < ROUND_TTL then out[#out + 1] = e end
    end
    while #out > MAX_TOOK do table.remove(out, 1) end
    AmisiaDB.srTook = #out > 0 and out or nil
    return out
end

local function holdsId(list, id)
    for _, x in ipairs(type(list) == "table" and list or {}) do if x == id then return true end end
    return false
end

-- The entry of the round id itself, and the newest one that took id over.
local function tookEntry(id)
    for _, e in ipairs(tookList()) do if e.id == id then return e end end
    return nil
end
local function takenBy(id)
    local hit
    for _, e in ipairs(tookList()) do
        if holdsId(e.ids, id) and (not hit or e.id > hit.id) then hit = e end
    end
    return hit
end

local function noteTook(id, ids, by)
    local e = tookEntry(id)
    if not e then
        e = { id = id }
        local list = tookList()
        list[#list + 1] = e
        AmisiaDB.srTook = list
    end
    e.ids, e.by = ids, by
    return e
end

-- Whether the list of the time newAt goes on with the one of oldAt, and when the first of its rounds began.
function R.Continues(oldAt, newAt)
    local e = tonumber(newAt) and tookEntry(newAt)
    return e ~= nil and holdsId(e.ids, oldAt)
end
function R.Began(at)
    local e = tonumber(at) and tookEntry(at)
    return e and e.ids[1] or nil
end

-- Goes before an SS of such a round: whoever still runs one of the rounds it took gives it up.
local function sendSU(e, force)
    if not chan() or (not force and now() - suAt < SU_EVERY) then return end
    suAt = now()
    local round = hosted()
    local running = not e.over and round ~= nil and round.id == e.id and not round.over
    ns.CommSend("SU", { tostring(e.id), running and "t" or "x", table.concat(e.ids, ","), e.by or "-", tostring(e.hand or 0) }, chan(), nil,
        { ttl = 60, key = "SU", first = LANE })
end

local flushSI, entriesDue
local ssOut = 0                   -- SS that wait in the send queue
local function sendSS(force, key)
    local round, sr = hosted()
    local channel = chan()
    if not round or not channel then return end
    local state = round.over and "x" or (isOpen(round) and "o" or "c")
    local h = "-"
    if not round.hidden then
        local c = hashCache
        if not c or c.gen ~= gen or c.sr ~= sr or now() - c.t > 30 then
            c = { gen = gen, sr = sr, h = hashOf(hostItems(sr), sr.hard, round.extra), t = now() }
            hashCache = c
        end
        h = c.h
    end
    local fields = { tostring(round.id), round.key, tostring(round.max), flags(round), round.ends and tostring(round.ends) or "-",
                     state, h, tostring(math.min(tonumber(sr.count) or 0, 9999)) }
    local sig = table.concat(fields, " ")
    local t = now()
    local every = state == "o" and SS_OPEN_EVERY or SS_CLOSED_EVERY
    -- one that waits still fits the entries before it; replacing it with every change kept it waiting for good
    if not force and ssOut > 0 then return end
    if not force and lastSS and lastSS.sig == sig and t - lastSS.t < every then return end
    if lastSS and t - lastSS.t < SS_GAP and not force then return end
    -- while entries still go out they say what changed: the state after them, at the latest after SS_BUSY
    if lastSS and not force and entriesDue() and t - lastSS.t < SS_BUSY then return end
    -- behind every entry it counts: a hash that overtakes its SI made the whole raid ask for the list (F-385)
    flushSI()
    local gone = false
    local function out() if not gone then gone = true; ssOut = math.max(0, ssOut - 1) end end
    ns.CommCancel(key or "SS")
    local took = tookEntry(round.id)
    if took then
        if round.over then took.over = true end
        sendSU(took, force)
    end
    ssOut = key and ssOut + 1 or 1
    if not ns.CommSend("SS", fields, channel, nil, { ttl = 60, key = key or "SS", first = LANE, sent = out, lost = out }) then
        out()
    else
        lastSS = { t = t, sig = sig }
        sendSO(round)
    end
end

local function soon()
    if ssSoon then return end
    ssSoon = true
    C_Timer.After(SS_GAP, function()
        ssSoon = false
        sendSS(false)
    end)
end

-- One or more SI messages with the entries of items (ids) on chan; full: the first starts the receiver empty. An item whose
-- names do not fit one message goes over several: its first part replaces ("u"/"r"), the others add ("a"). adds: { [item] = { names } },
-- only these are sent, to add ("a").
local siOut = 0                   -- SI messages that wait in the send queue
local function sendSI(sr, round, ids, channel, target, full, head, adds)
    local batch, bytes = {}, 0
    local first = full
    local kind = head and "SG" or "SI"
    local limit = head and SI_BYTES - 14 or SI_BYTES
    local function send(marker, entries)
        local fields = { tostring(round.id) }
        for _, h in ipairs(head or {}) do fields[#fields + 1] = h end
        fields[#fields + 1] = marker
        for _, e in ipairs(entries) do fields[#fields + 1] = e end
        if head then
            ns.CommSend(kind, fields, channel, target, { ttl = 120, first = LANE })
            return
        end
        siOut = siOut + 1
        local function out() siOut = math.max(0, siOut - 1) end
        if not ns.CommSend(kind, fields, channel, target, { ttl = 120, first = LANE, sent = out, lost = out }) then out() end
    end
    local function flush(force)
        if #batch == 0 and not force then return end
        send(adds and "a" or first and "r" or "u", batch)
        first, batch, bytes = false, {}, 0
    end
    for _, item in ipairs(ids) do
        local names = adds and adds[item] or expanded(sr, item)
        local entry = item .. "=" .. table.concat(names, ",")
        if #entry <= limit then
            if bytes + #entry + 1 > limit then flush(false) end
            batch[#batch + 1] = entry
            bytes = bytes + #entry + 1
        else
            flush(false)
            local idLen = #tostring(item) + 1
            local chunks, chunk, len = {}, {}, idLen
            for _, n in ipairs(names) do
                if #chunk > 0 and len + #n + 1 > limit then
                    chunks[#chunks + 1] = chunk
                    chunk, len = {}, idLen
                end
                chunk[#chunk + 1] = n
                len = len + #n + 1
            end
            chunks[#chunks + 1] = chunk
            for k, c in ipairs(chunks) do
                send(k == 1 and not adds and (first and "r" or "u") or "a", { item .. "=" .. table.concat(c, ",") })
                first = false
            end
        end
    end
    flush(full)
end

local function sendIds(kind, round, ids, channel, target, head)
    local parts, cur = {}, {}
    local limit = head and SI_BYTES - 14 or SI_BYTES
    local len = 0
    for _, id in ipairs(ids) do
        local s1 = tostring(id)
        if #cur > 0 and len + #s1 + 1 > limit then
            parts[#parts + 1] = table.concat(cur, ",")
            cur, len = {}, 0
        end
        cur[#cur + 1] = s1
        len = len + #s1 + 1
    end
    if #cur > 0 then parts[#parts + 1] = table.concat(cur, ",") end
    if #parts == 0 then parts[1] = "-" end
    for i, text in ipairs(parts) do
        local fields = { tostring(round.id) }
        for _, h in ipairs(head or {}) do fields[#fields + 1] = h end
        fields[#fields + 1] = i == 1 and "r" or "a"
        fields[#fields + 1] = text
        ns.CommSend(kind, fields, channel, target, { ttl = 120, first = LANE })
    end
end

local function sendSH(sr, round, channel, target)
    sendIds("SH", round, ns.SortedKeys(type(sr.hard) == "table" and sr.hard or {}), channel, target)
end

local function sendSX(round, channel, target)
    sendIds("SX", round, type(round.extra) == "table" and round.extra or {}, channel, target)
end

local function cleanIds(list)
    local out, seen = {}, {}
    for _, id in ipairs(type(list) == "table" and list or {}) do
        id = tonumber(id)
        if id and id >= 1 and id <= MAX_ITEM and id % 1 == 0 and not seen[id] then
            seen[id] = true
            out[#out + 1] = id
        end
    end
    return out
end

-- The items changed since the last SI: { [item] = { names added } or true (something went: the whole entry) }. The game lets an addon send
-- about one message a second, so (F-385, D-295): the first change goes out at once, the next ones together SI_GAP later and never while an SI
-- still waits (what changes meanwhile joins the next one); a reservation sends only the new name, not everybody on the item.
local siDue, siSoon, siAt = {}, false, -1e9
local ackDue = {}                 -- a hidden round: the last click taken, by raider ({ [name] = number })
entriesDue = function() return siOut > 0 or next(siDue) ~= nil end

-- A hidden round's answers: which click of whom was the last one taken, many raiders in one message. It says nothing of the items.
local function sendAcks(round)
    local batch, bytes = {}, 0
    local names = ns.SortedKeys(ackDue)
    local due = ackDue
    ackDue = {}
    local function send()
        if #batch == 0 then return end
        siOut = siOut + 1
        local function out() siOut = math.max(0, siOut - 1) end
        table.insert(batch, 1, tostring(round.id))
        if not ns.CommSend("SC", batch, chan(), nil, { ttl = 60, first = LANE, sent = out, lost = out }) then out() end
        batch, bytes = {}, 0
    end
    for _, name in ipairs(names) do
        local entry = name .. "=" .. due[name]
        if bytes + #entry + 1 > SI_BYTES or #batch >= 40 then send() end
        batch[#batch + 1] = entry
        bytes = bytes + #entry + 1
    end
    send()
end
flushSI = function()
    local round, sr = hosted()
    local due = siDue
    siDue = {}
    if round and round.hidden and chan() and next(ackDue) then
        siAt = now()
        sendAcks(round)
    end
    if not round or round.hidden or not chan() or next(due) == nil then return end
    siAt = now()
    local whole, adds = {}, {}
    for item, x in pairs(due) do
        if x == true then whole[item] = true else adds[item] = x end
    end
    if next(whole) then sendSI(sr, round, ns.SortedKeys(whole), chan()) end
    if next(adds) then sendSI(sr, round, ns.SortedKeys(adds), chan(), nil, nil, nil, adds) end
end

local function siLater(delay)
    if siSoon then return end
    siSoon = true
    C_Timer.After(delay, function()
        siSoon = false
        if siOut > 0 and (next(siDue) or next(ackDue)) then return siLater(SI_WAIT) end
        flushSI()
    end)
end

-- added: the name that was added to item; nil: anything else changed there.
local function changed(sr, item, added)
    local round = sr.round
    gen = gen + 1
    ns.MarkSoftResLoot()
    if not round.hidden and item then
        local due = siDue[item]
        if not added or due == true then
            siDue[item] = true
        else
            due = due or {}
            due[#due + 1] = added
            siDue[item] = due
        end
        siLater(math.max(SI_FIRST, siAt + SI_GAP - now()))
    end
    soon()
    if giveChanged then giveChanged(sr, item) end
    ns.Fire("SRROUND", "list")
    if ns.Refresh then ns.Refresh() end
end

-- The entries of items changed from outside (ns.RenameReserve): the own round tells it.
function R.Touched(items)
    local round, sr = hosted()
    if not round then return end
    for _, item in ipairs(items) do changed(sr, item) end
end

local function sayRaid(text, english)
    ns.Say(text, "RAID", nil, { ttl = 120 })
    if english and ns.GERMAN and ns.Get("rolls.announceEnglish") then ns.Say(english, "RAID", nil, { ttl = 120 }) end
end

local function clock(epoch) return date("%H:%M", epoch) end

-- Starts a round. o = { key, max (1-5), dup, hidden, minutes (nil: no end), keep (continue the loaded list), hard (item ids
-- nobody reserves), extra (the host's own items, F-311) }. Returns true, or nil and the reason.
function R.Start(o)
    if not R.CanHost() then return nil, L["Eine SR-Runde starten Offiziere oder die Leitung, in einer eigenen Gruppe oder einem Raid."] end
    if R.OtherHost() then
        return nil, L["Die SR-Runde von %s läuft noch. Eine neue startet erst, wenn sie beendet ist."]:format(R.OtherHost())
    end
    if type(o) ~= "table" or not factOf(o.key) then return nil, L["Kein Raid gewählt."] end
    local max = math.floor(tonumber(o.max) or 0)
    if max < 1 or max > MAX_SR then return nil, L["1 bis 5 SRs je Raider."] end
    local minutes = tonumber(o.minutes)
    if minutes and (minutes < 1 or minutes > 600) then return nil, L["Ende nach 1 bis 600 Minuten, oder leer."] end
    local t = ns.ServerTime()
    local old = AmisiaDB.softres
    local sr
    local keep = o.keep and old and not old.from
    prevList = { list = (not keep) and old or nil, kept = keep and true or false, added = {},
                 hidden = keep and old.hidden or nil, date = keep and old.date or nil, at = keep and old.at or nil }
    -- A list hidden on softres.it stays hidden in the round that continues it (D-223).
    local hidden = (o.hidden or (keep and old.hidden)) and true or nil
    if keep then
        sr = old
        if hidden and not old.hidden and ns.SoftResShareCleared then ns.SoftResShareCleared(old) end
    else
        sr = { version = 3, date = date("%Y-%m-%d"), byItem = {}, raw = "", count = 0, times = {}, renamed = {}, reminded = {},
               src = "round", notes = {}, classes = {}, plus = {}, hard = {}, at = t }
        prevList.filed = ns.SoftResReplaced(old, sr)
        AmisiaDB.softres = sr
        if old and ns.SoftResShareCleared and hidden then ns.SoftResShareCleared(old) end
    end
    sr.hard = type(sr.hard) == "table" and sr.hard or {}
    for _, id in ipairs(type(o.hard) == "table" and o.hard or {}) do
        id = tonumber(id)
        if id and id >= 1 and id <= MAX_ITEM and id % 1 == 0 and not sr.hard[id] then
            sr.hard[id] = { to = "", note = "" }
            prevList.added[#prevList.added + 1] = id
        end
    end
    local extra = cleanIds(o.extra)
    handedTo = nil
    sr.round = { id = t, key = o.key, max = max, dup = o.dup and true or nil, hidden = hidden,
                 ends = minutes and (t + math.floor(minutes * 60)) or nil, open = true, none = {},
                 extra = #extra > 0 and extra or nil }
    sr.hidden = hidden
    sr.date, sr.at = date("%Y-%m-%d"), t
    lastSS, gen = nil, gen + 1
    sendSS(true)
    if chan() then R.TellWhole() end
    local until_ = sr.round.ends and L[", bis %s"]:format(clock(sr.round.ends)) or ""
    local raid, host = R.RaidName(o.key), me() or "?"
    sayRaid(L["Amisia SR-Runde für %s offen: %d SRs je Raider%s. Fenster: /amisia sr fenster. Ohne Amisia: '!sr [Item]' an %s flüstern."]
            :format(raid, max, until_, host),
        ("Amisia SR round for %s open: %d SRs per raider%s. Window: /amisia sr window. Without Amisia: whisper '!sr [item]' to %s.")
            :format(raid, max, sr.round.ends and (", until " .. clock(sr.round.ends)) or "", host))
    local links = {}
    for _, id in ipairs(ns.SortedKeys(sr.hard)) do links[#links + 1] = chatLink(id) end
    if #links > 0 then
        for _, line in ipairs(ns.ChatLines(L["Hard-Reserves (nicht reservierbar): "], links)) do
            ns.Say(line, "RAID", nil, { ttl = 120 })
        end
    end
    ns.MarkSoftResLoot()
    ns.Fire("SRROUND", "start")
    if ns.Refresh then ns.Refresh() end
    return true
end

local function closeLine(sr)
    local n = reservers(sr)
    return L["SR-Runde geschlossen: %d Reservierungen von %d Raidern."]:format(tonumber(sr.count) or 0, n),
        ("SR round closed: %d reservations by %d raiders."):format(tonumber(sr.count) or 0, n)
end

function R.Close(quiet)
    local round, sr = hosted()
    if not round or not round.open then return false end
    round.open = nil
    if round.ends and ns.ServerTime() >= round.ends then round.ends = nil end
    if not quiet then sayRaid(closeLine(sr)) end
    sendSS(true)
    ns.Fire("SRROUND", "state")
    if ns.Refresh then ns.Refresh() end
    return true
end

-- Opens the closed round again (F-360): what everybody has now is kept as round.base, so a swap afterwards shows (Raid/SoftResWatch.lua).
-- late: only for those without a reservation; who has one can change nothing any more.
function R.Reopen(late)
    local round, sr = hosted()
    if not round or round.open or round.over then return false end
    round.open, round.ends = true, nil
    round.base = snapshot(hostItems(sr))
    round.reopened = (tonumber(round.reopened) or 0) + 1
    round.late = late and next(round.base) ~= nil and true or nil
    local who = me() or "?"
    if round.late then
        sayRaid(L["SR-Runde wieder offen, nur für Nachzügler: '/amisia sr fenster' oder '!sr [Item]' an %s."]:format(who),
            ("SR round open again, only for late joiners: '/amisia sr window' or whisper '!sr [item]' to %s."):format(who))
    else
        sayRaid(L["SR-Runde wieder offen: '/amisia sr fenster' oder '!sr [Item]' an %s."]:format(who),
            ("SR round open again: '/amisia sr window' or whisper '!sr [item]' to %s."):format(who))
    end
    sendSS(true)
    ns.Fire("SRROUND", "state")
    if ns.Refresh then ns.Refresh() end
    return true
end

function R.SetExtra(ids)
    local round = hosted()
    if not round then return false end
    local extra = cleanIds(ids)
    round.extra = #extra > 0 and extra or nil
    gen = gen + 1
    if chan() then sendSX(round, chan()) end
    sendSS(true)
    ns.Fire("SRROUND", "list")
    return true
end

function R.Finish()
    local round, sr = hosted()
    if not round then return false end
    round.open, round.over = nil, true
    sendSS(true)
    sr.round = nil
    gen = gen + 1
    lastSS = nil
    -- an offer that still waits goes with the round (review 2026-12-20: a late yes brought the ended round back)
    giving = nil
    ns.Fire("SRROUND", "state")
    if ns.Refresh then ns.Refresh() end
    return true
end

-- The own list sr was deleted or its round cancelled: the group hears it, so copies of the round's list go at once.
-- SoftResShare's "SV -" reaches only a raid, from an officer who announced the list since its last change.
-- F-340: seconds after which the "deleted" goes out once more.
local DELETED_AGAIN = { 20, 60, 180 }
function R.Deleted(sr)
    local channel = chan()
    if not ns.FOREVER or not channel or type(sr) ~= "table" or sr.from or sr.hidden or not tonumber(sr.at) then return false end
    local fields = { tostring(sr.at), "deleted", "1", "-", "-", "x", "-", "0", "d" }
    local ok = ns.CommSend("SS", fields, channel, nil, { ttl = 30, key = "SS" }) and true or false
    -- again a few times (review 2026-12-20: a raider who missed the one message, held in a fight or away, kept the deleted list
    -- as a plain list until it expired); harmless for anyone who heard it: only that host's list of that time goes
    local at = sr.at
    for _, after in ipairs(DELETED_AGAIN) do
        C_Timer.After(after, function()
            local c = chan()
            if c then ns.CommSend("SS", fields, c, nil, { ttl = 30, key = "SSd:" .. tostring(at) }) end
        end)
    end
    return ok
end

function R.CanCancel()
    return hosted() ~= nil and prevList ~= nil
end

-- Cancels the own round (a wrong raid chosen): it ends as R.Finish does, the raid drops its copies of the round's list, and a
-- list the round replaced comes back (a kept list stays, with what was reserved meanwhile). Returns true.
function R.Cancel()
    local round, sr = hosted()
    if not round then return false end
    round.open, round.over = nil, true
    sendSS(true)
    R.Deleted({ at = round.id, hidden = round.hidden })
    sr.round = nil
    gen = gen + 1
    lastSS = nil
    giving = nil
    if prevList and not prevList.kept then
        AmisiaDB.softres = prevList.list
        for i, e in ipairs(prevList.filed and ns.SoftResHistory() or {}) do
            if e == prevList.filed then table.remove(ns.SoftResHistory(), i) break end
        end
    elseif prevList then
        for _, id in ipairs(prevList.added) do sr.hard[id] = nil end
        sr.hidden, sr.date, sr.at = prevList.hidden, prevList.date or sr.date, prevList.at or sr.at
    end
    ns.MarkSoftResLoot()
    prevList = nil
    if ns.SoftResShareNow then ns.SoftResShareNow() end
    sayRaid(L["SR-Runde abgebrochen."], "SR round cancelled.")
    ns.Fire("SRROUND", "state")
    if ns.Refresh then ns.Refresh() end
    return true
end

local function apply(sr, round, name, op, item)
    if not isOpen(round) then return RES.CLOSED end
    -- open again only for late joiners (F-360): who had reserved is done
    if round.late and baseOf(round.base, name) then return RES.CLOSED end
    if op == "n" then
        if holds(sr, name) > 0 then return RES.OK end
        round.none = round.none or {}
        round.none[name] = true
        return RES.OK, true
    end
    local total, here = holds(sr, name, item)
    if op == "+" then
        if not R.Allowed(round.key, item) then return RES.ITEM end
        if ns.HardReserveOf(item) then return RES.HARD end
        if total >= round.max then return RES.FULL end
        if here > 0 and not round.dup then return RES.DUP end
        local spelled = spellingIn(sr, name)
        addOne(sr, item, spelled)
        if round.none then round.none[name] = nil end
        return RES.OK, true, item, spelled
    end
    if not removeOne(sr, item, name) then return RES.NOTRES end
    return RES.OK, true, item
end

local function limited(name)
    local k = name:lower()
    local t, keep = now(), {}
    for _, at in ipairs(reqTimes[k] or {}) do if t - at < 60 then keep[#keep + 1] = at end end
    if #keep >= REQ_PER_MIN then reqTimes[k] = keep return true end
    keep[#keep + 1] = t
    reqTimes[k] = keep
    return false
end

function R.Handle(name, op, item)
    local round, sr = hosted()
    if not round then return RES.CLOSED, 0, {} end
    if name ~= me() and limited(name) then return RES.BUSY, 0, itemsOf(sr, name) end
    local ok, res, did, which, added = pcall(apply, sr, round, name, op, item)
    if not ok then report(res); res = RES.CLOSED end
    if did then changed(sr, which, added) end
    local mine = itemsOf(sr, name)
    return res, math.max(0, round.max - #mine), mine
end

local function sendSA(target, round, sr, name, item, res, left, mine)
    local list = #mine > 0 and table.concat(mine, ",") or "-"
    if #list > 200 then list = list:sub(1, 200):gsub(",[^,]*$", "") end
    ns.CommSend("SA", { tostring(round.id), tostring(item or 0), tostring(res), tostring(left), list,
                        round.none and round.none[name] and "1" or "0" }, "WHISPER", target, { ttl = 60, first = LANE })
end

-- Who asked for the whole list: a few get it by whisper; when many ask at once (a list a whole raid lost) it goes to the group once, not to each (F-385).
local askers, askersSoon, wholeAt = {}, false, -1e9
local tellAskers
local function sendWhole(sr, round)
    wholeAt = now()
    sendSH(sr, round, chan())
    sendSX(round, chan())
    if not round.hidden then sendSI(sr, round, ns.SortedKeys(sr.byItem), chan(), nil, true) end
    sendSS(true, "SS2")               -- behind the list: who has another one then, asks
end

function R.TellWhole()
    local round, sr = hosted()
    if round and chan() then sendWhole(sr, round) end
end

local function answerAskers()
    local round, sr = hosted()
    local list = askers
    askers = {}
    if not round then return end
    flushSI()                         -- first what is still due: an added name must not come after a list that holds it
    if chan() and now() - wholeAt < WHOLE_GAP + WHOLE_TIME * math.ceil((tonumber(sr.count) or 0) / 10) and not round.hidden then
        -- the list is on its way to the group; who lacks something after it asks again
        for k in pairs(list) do askedBy[k] = nil end
        return
    end
    local many = chan() and ns.Count(list) >= ASK_MANY
    if many then
        if not round.hidden then
            sendWhole(sr, round)
        elseif now() - wholeAt >= WHOLE_GAP then
            wholeAt = now()
            sendSH(sr, round, chan())
            sendSX(round, chan())
        end
    end
    for _, x in pairs(list) do
        local mine = itemsOf(sr, x.name)
        if not many or round.hidden or (round.none and round.none[x.name]) then
            sendSA(x.target, round, sr, x.name, 0, RES.OK, math.max(0, round.max - #mine), mine)
        end
        if not many then
            sendSH(sr, round, "WHISPER", x.target)
            sendSX(round, "WHISPER", x.target)
            sendSO(round, x.target)
            if not round.hidden then sendSI(sr, round, ns.SortedKeys(sr.byItem), "WHISPER", x.target, true) end
        end
    end
end
tellAskers = function(delay)
    if askersSoon then return end
    askersSoon = true
    C_Timer.After(delay or ASK_COLLECT, function()
        askersSoon = false
        answerAskers()
    end)
end

ns.CommOn("SW", function(sender, f)
    local round, sr = hosted()
    if not round then return end
    local id, op, item = tonumber(f[1]), f[2], tonumber(f[3])
    if id ~= round.id then return end
    local name = listName(sender)
    if not name or not ns.InMyGroup(name) or not ns.HomeGroup() then return end
    if op == "?" then
        -- the whole state at most every 10 s per raider; the same unchanged state at most every 2 minutes (a client older than the
        -- own items' hash would ask every minute)
        local k, t = name:lower(), now()
        local h = hashOf(hostItems(sr), sr.hard, round.extra)
        local prev = askedBy[k]
        if prev and t - prev.t < ((prev.h == h) and ASKED_SAME_GAP or ASKED_GAP) then return end
        askedBy[k] = { t = t, h = h }
        askers[k] = { target = sender, name = name }
        tellAskers()
        return
    end
    local res, left, mine = R.Handle(name, op, item)
    -- a reservation that worked reaches the raider with the raid's next SI (his name on the item); only a refusal, a hidden
    -- round (no SI) and "nothing wanted" get their own answer
    local click = tonumber(f[4])
    if res == RES.OK and round.hidden and op ~= "n" and click then
        ackDue[name] = click
        siLater(math.max(SI_FIRST, siAt + SI_GAP - now()))
    elseif res ~= RES.OK or round.hidden or op == "n" then
        sendSA(sender, round, sr, name, item or 0, res, left, mine)
    end
end)


local CHAT_TEXT = {
    [RES.FULL] = L["Amisia: Du hast schon %d von %d. '!sr weg [Item]' gibt eins frei."],
    [RES.DUP] = L["Amisia: %s hast du schon reserviert."],
    [RES.CLOSED] = L["Amisia: Die SR-Runde ist geschlossen."],
    [RES.ITEM] = L["Amisia: Dieses Item ist nicht reservierbar."],
    [RES.NOTRES] = L["Amisia: %s hattest du nicht reserviert."],
    [RES.BUSY] = L["Amisia: Zu viele Anfragen, kurz warten."],
    [RES.HARD] = L["Amisia: %s ist eine Hard-Reserve und nicht reservierbar."],
}

function R.Chat(sender, rest, who)
    local round = hosted()
    rest = type(rest) == "string" and rest or ""
    if not round and handedTo and now() - handedTo.at < ROUND_TTL and ns.ItemID(rest) and ns.Get("softres.roundChat") then
        ns.Say(L["Amisia: Die SR-Runde führt jetzt %s: '!sr [Item]' an %s flüstern."]:format(handedTo.name, handedTo.name),
            "WHISPER", sender, { ttl = 120 })
        return true
    end
    if not round or not isOpen(round) or not ns.Get("softres.roundChat") then return false end
    local item = ns.ItemID(rest)
    if not item then return false end
    local name = listName(who or sender)
    if not name or not ns.InMyGroup(name) then return false end
    local word = rest:match("^(%S+)")
    local op = word and (word:lower() == "weg" or word:lower() == "remove" or word == "-") and "-" or "+" -- l10n-ok: chat words
    local res, left, mine = R.Handle(name, op, item)
    if res == RES.BUSY then return true, left end
    local text
    if res == RES.OK then
        text = (op == "+" and L["Amisia: Reserviert: %s (%d von %d)."] or L["Amisia: Zurückgenommen: %s (%d von %d)."])
            :format(chatLink(item), #mine, round.max)
    elseif res == RES.FULL then
        text = CHAT_TEXT[res]:format(#mine, round.max)
    elseif res == RES.DUP or res == RES.NOTRES or res == RES.HARD then
        text = CHAT_TEXT[res]:format(chatLink(item))
    elseif res == RES.CLOSED and round.late and isOpen(round) then
        text = L["Amisia: Die SR-Runde ist nur noch für Nachzügler offen; deine Reservierung steht."]
    else
        text = CHAT_TEXT[res] or CHAT_TEXT[RES.CLOSED]
    end
    ns.Say(text, "WHISPER", sender, { ttl = 120 })
    return true, left
end

local view
local askedAt
local pendingOpen = false
local warnedOf
-- F-428, a host who is gone (offline or out of the group): another may take his round over, under a new, higher round id.
local orphan                       -- the last view of a round whose host left, or stayed offline until it was dropped
local claiming                     -- this client is about to take one over: { id, v, by = the one who goes first }
local stayed                       -- the id of the round this client started or took in this session and never left the group with
local loadedAt, JUST_IN = now(), 60
local TELL_GAP = 5
local toldAt = -1e9

-- Whether the game shows a group member as offline; a name not found or a value the client hides counts as online.
local function offline(name)
    if not name or not ns.HomeGroup() then return false end
    for i = 1, GetNumGroupMembers() or 0 do
        local raw, _, _, _, _, _, _, online = GetRaidRosterInfo(i)
        local n = ns.FullName(ns.Plain(raw))
        if n and ns.SameNameInGroup(n, name) then return type(online) == "nil" or ns.Plain(online) == false end
    end
    return false
end

local heardAt = {}                 -- [id of an entry] = when its SU was last heard

-- The entry that stands in for the round id here: over, this client's own, or the round held now with its host there; nil: the round id counts.
local function replacing(id)
    local e = takenBy(id)
    if e and (e.over or e.mine or (view and view.id == e.id and ns.InMyGroup(e.by) and not offline(e.by))) then return e end
    return nil
end

-- Says again that e took another's round over (its host is back, or a second one wants it). The one who took it at once; when that round
-- is over and he may be gone, another who could lead a round, a few seconds later and only if nobody said it.
local function tellTaken(e)
    if now() - toldAt < TELL_GAP then return end
    if e.mine then
        toldAt = now()
        local round = hosted()
        if not round or round.id ~= e.id then sendSU(e, true) end
        if round then sendSS(true) end
    elseif e.over and R.CanHost() then
        toldAt = now()
        local since = now()
        C_Timer.After(2 + math.random() * 6, function()
            if (heardAt[e.id] or -1e9) < since then sendSU(e, true) end
        end)
    end
end

-- The held round goes. One whose host is gone is kept aside, so it can still be taken over.
local function dropView()
    local v = view
    view = nil
    if ns.HomeGroup() and (not ns.InMyGroup(v.hostName) or offline(v.hostName)) then
        orphan = v
    end
    ns.Fire("SRROUND", "view")
end

-- Out of the group, or its host is: the held round goes.
local function checkView()
    if not ns.HomeGroup() then orphan, stayed = nil, nil end
    -- in a boss fight the names are secret: who cannot be read has not left
    if view and not InCombatLockdown() and not ns.CommHeld() and (not ns.HomeGroup() or not ns.InMyGroup(view.hostName)) then dropView() end
end

-- The name of another loot lead whose round this client holds (heard, not ended), or nil: a new round of this client waits
-- until that one is over.
function R.OtherHost()
    if not view or hosted() then return nil end
    -- F-428: a hidden round cannot be taken over (only its host knows the entries), so it holds nobody up once he is offline
    if view.hidden and offline(view.hostName) then return nil end
    return view.hostName
end

-- Whether sender is the held round's host: the same sender, or the same player written another way (a whisper's sender may
-- carry the realm where the group's does not; 2026-12-16: a late joiner saw only his own SRs).
local function fromHost(sender)
    if not view then return false end
    if view.host == sender then return true end
    local n = listName(sender)
    return n ~= nil and view.hostName ~= nil and ns.SameNameIn(n, view.hostName, ns.GroupRoster())
end

local function viewHash()
    return hashOf(view and view.items or {}, view and view.hard, view and view.extra)
end

local checkLater
local function ask()
    if not view then return end
    if askedAt and now() - askedAt < ASK_GAP then
        checkLater(askedAt + ASK_GAP - now(), askedAt + ASK_GAP - now() + 1)
        return
    end
    askedAt = now()
    ns.CommSend("SW", { tostring(view.id), "?", "0" }, "WHISPER", view.host, { ttl = 30, first = LANE })
end

-- Whether the entries here are the host's (a hidden round: whether the own ones are known).
local function whole()
    if view.hidden then return view.left ~= nil end
    return not view.hash or view.hash == viewHash()
end

-- A whole list that came in parts (view.incoming) takes the place of the old one once it is the lead's: until then the old one stays, brought up to date.
local function swapWhole()
    if not view or not view.incoming then return end
    if view.hash == viewHash() then
        view.incoming = nil
    elseif view.hash and view.hash == hashOf(view.incoming, view.hard, view.extra) then
        view.items, view.incoming = view.incoming, nil
    end
end

-- The own copy of the stand at the reopening (F-360), once the entries are whole.
local function takeBase()
    if not view or not view.baseDue or not view.open or not whole() then return end
    view.base, view.baseDue = snapshot(view.items), nil
end

-- Open again only for late joiners, and this raider had reserved. Without a sure stand not: the host decides then.
local function viewLocked()
    return view.open and view.mode == "l" and #view.mine > 0 and baseOf(view.base, me()) ~= nil
end

local function deriveMine()
    if not view or view.hidden then return end
    local self, roster, mine = me(), ns.GroupRoster(), {}
    for id, names in pairs(view.items) do
        for _, n in ipairs(names) do
            if ns.SameNameIn(n, self, roster) then mine[#mine + 1] = id end
        end
    end
    table.sort(mine)
    view.mine = mine
    if view.max then view.left = math.max(0, view.max - #mine) end
end

-- Asks for the whole state only where still missing: a hidden round's own SRs, or entries whose hash is not the host's.
-- Checked a moment later, so the raid does not ask at once and entries on their way arrive first.
local checkGen = 0
checkLater = function(lo, hi)
    checkGen = checkGen + 1
    local g = checkGen
    C_Timer.After(lo + math.random() * (hi - lo), function()
        if g ~= checkGen or not view then return end
        if view.hidden then
            if view.left == nil then ask() end
        elseif view.hash and view.hash ~= viewHash() then
            ask()
        end
    end)
end

local function openWindow()
    if not ns.Get("softres.roundOpen") or not R.Window then return end
    if InCombatLockdown() then pendingOpen = true return end
    R.Window.Show()
end

-- Whether name may run a round for this client: in the own raid, its leader or an assistant, the master looter (a round
-- handed to him, F-317), or an officer of the own guild. fn(true|false).
local function mayHost(name, fn)
    if not ns.InMyGroup(name) or not ns.HomeGroup() then return fn(false) end
    if (raidRank(name) or 0) >= 1 then return fn(true) end
    local ml = ns.MasterLooterNow and ns.MasterLooterNow()
    if ml and ns.SameNameIn(name, ml, ns.GroupRoster()) then return fn(true) end
    ns.TrustWait(name, "officer", function(ok) fn(ok and ns.InMyGroup(name) and true or false) end)
end

-- Another runs the own round now (ended: ran it to its end) while this client was away: it is his, the list here a copy.
local function giveUp(to, id, ended)
    local round, sr = hosted()
    ns.CommCancel("SS")
    siDue, ackDue, giving = {}, {}, nil
    -- who joined late and followed this round hears that it is over
    if ended then round.open, round.over = nil, true; sendSS(true) end
    handedTo = not ended and { name = to, id = round.id, at = now() } or nil
    local took = tookEntry(round.id)
    if took and took.id ~= id then took.mine = nil end
    sr.began = sr.began or round.id
    sr.round = nil
    sr.from, sr.live, sr.src, sr.at = to, not ended or nil, "shared", id
    prevList, lastSS, hashCache = nil, nil, nil
    gen = gen + 1
    ns.MarkSoftResLoot()
    ns.msg(ended and L["SR-Runde: %s hat sie übernommen, während du weg warst, und inzwischen beendet."]:format(to)
        or L["SR-Runde: %s hat sie übernommen, während du weg warst."]:format(to))
    ns.Fire("SRROUND", "state")
    if ns.Refresh then ns.Refresh() end
end

ns.CommOn("SU", function(sender, f)
    if not ns.FOREVER then return end
    local name, id = listName(sender), tonumber(f[1])
    if not name then return end
    mayHost(name, function(ok)
        if not ok then return end
        local own = hosted()
        local self = (me() or ""):lower()
        if f[2] == "w" then
            local e = takenBy(id)
            if own and own.id == id then
                sendSS(true)               -- the host is here after all
            elseif e and e.mine then
                tellTaken(e)
            elseif claiming and claiming.id == id and name:lower() < self then
                claiming.by = name         -- two at the same moment: the first by name goes on
            end
            return
        end
        local ids, hand = {}, tonumber(f[5]) or 0
        for x in f[3]:gmatch("%d+") do
            x = tonumber(x)
            if x < id then ids[#ids + 1] = x end
        end
        if #ids == 0 then return end
        local by = f[2] == "t" and name or f[4] ~= "-" and listName(f[4]) or name
        local mine = own and tookEntry(own.id)
        if own and own.id == id and f[2] == "x" then return end     -- it runs here
        if own and (mine or own.id == id) and f[2] == "t" then
            -- two lead the same round: both took it over without hearing each other, or one is back with a save from before he handed it on.
            -- The raiders follow the higher id, so does this client; with the same id the one it was handed to last
            local both = own.id == id
            for _, x in ipairs(ids) do both = both or mine ~= nil and holdsId(mine.ids, x) end
            if both and not holdsId(ids, own.id) then
                local held = mine and mine.hand or 0
                local his = id > own.id or id == own.id and (hand > held or hand == held and name:lower() < self)
                if not his then
                    if mine then tellTaken(mine) end
                    return
                end
                local e = noteTook(id, ids, by)
                e.hand, e.over, e.mine = hand, nil, nil
                return giveUp(by, id)
            end
        end
        local e = noteTook(id, ids, by)
        e.hand, heardAt[id] = math.max(e.hand or 0, hand), now()
        if f[2] == "x" then e.over = true end
        if not own or not holdsId(ids, own.id) then return end
        -- a host who was here all the time keeps his round, whoever says so
        if stayed == own.id then return sendSS(true) end
        giveUp(by, id, f[2] == "x")
    end)
end)

ns.CommOn("SS", function(sender, f)
    if not ns.FOREVER then return end
    local host = listName(sender)
    if not host then return end
    if f[6] == "x" and orphan and orphan.id == tonumber(f[1]) and ns.SameNameIn(host, orphan.hostName, ns.GroupRoster()) then orphan = nil end
    if f[6] == "x" and f[9] == "d" then
        local at = tonumber(f[1])
        if not ns.InMyGroup(host) then return end
        if view and fromHost(sender) and view.id == at then
            view = nil
            ns.Fire("SRROUND", "view")
        end
        ns.SoftResWithdrawn(host, at)
        return
    end
    local nextOk = view and view.next and view.id == tonumber(f[1]) and ns.SameNameIn(host, view.next, ns.GroupRoster())
    local check = nextOk and function(_, fn) fn(true) end or mayHost
    check(host, function(ok)
        if not ok then return end
        local id = tonumber(f[1])
        local e = f[6] ~= "x" and replacing(id)
        if e then return tellTaken(e) end
        if f[6] == "x" then
            e = tookEntry(id)
            if e and not e.mine and ns.SameNameIn(host, e.by, ns.GroupRoster()) then e.over = true end
        end
        local own = hosted()
        if own and id > own.id and f[6] ~= "x" and warnedOf ~= id then
            warnedOf = id
            ns.msg(L["SR-Runde: %s hat eine neuere Runde gestartet. Deine läuft weiter, bis du sie beendest."]:format(host))
        end
        if view and not fromHost(sender) and id < view.id then return end
        if f[6] == "x" then
            if view and fromHost(sender) and id <= view.id then
                view = nil
                ns.Fire("SRROUND", "view")
            end
            return
        end
        local fresh = not view or view.id ~= id or not fromHost(sender)
        if fresh then
            view = { host = sender, hostName = host, id = id, items = {}, mine = {}, left = nil, pending = {}, hard = {}, extra = {} }
            orphan = nil
        end
        local fl = f[4]
        view.key, view.max = f[2], tonumber(f[3])
        view.dup, view.hidden = fl:find("d", 1, true) ~= nil, fl:find("h", 1, true) ~= nil
        view.ends = tonumber(f[5])
        local wasOpen = view.open
        view.open = f[6] == "o"
        if not view.open then view.mode, view.sawClosed = nil, true end
        view.hash, view.count, view.heard = f[7] ~= "-" and f[7] or nil, tonumber(f[8]) or 0, now()
        if fresh then askedAt = nil end
        if fresh and view.hidden and view.count == 0 then view.left = view.max end   -- nobody reserved yet: nothing to ask for
        swapWhole()
        takeBase()
        deriveMine()
        if fresh and now() - loadedAt < JUST_IN then
            checkLater(0.3, 1.5)       -- just logged in: he asks alone, the raid does not
        elseif fresh then
            checkLater(2, 12)
        elseif (view.hidden and view.left == nil) or (view.hash and view.hash ~= viewHash()) then
            checkLater(3, 6)
        end
        if view.open and (fresh or not wasOpen) then openWindow() end
        ns.Fire("SRROUND", "view")
    end)
end)

ns.CommOn("SA", function(sender, f)
    if not view or not fromHost(sender) or tonumber(f[1]) ~= view.id then return end
    local item, res = tonumber(f[2]), tonumber(f[3])
    view.left = tonumber(f[4])
    local mine = {}
    if f[5] ~= "-" then
        for id in f[5]:gmatch("%d+") do mine[#mine + 1] = tonumber(id) end
    end
    view.mine = mine
    view.none = f[6] == "1"
    if item and item > 0 then
        -- a refusal, or the answer to the last click on the item: one to an earlier click leaves it waiting
        local p = view.pending[item]
        if p and res ~= RES.OK then view.pending[item] = nil end
        view.result = { item = item, res = res, t = now() }
    end
    for id, p in pairs(view.pending) do
        if R.MineCount(view, id) == p.want then view.pending[id] = nil end
    end
    if view.hidden then
        view.items = {}
        local who = me()
        for _, id in ipairs(mine) do
            view.items[id] = view.items[id] or {}
            table.insert(view.items[id], who)
        end
    end
    ns.Fire("SRROUND", "view")
end)

-- A hidden round's lead took this raider's clicks up to a number: what they were to bring counts now.
ns.CommOn("SC", function(sender, f)
    if not view or not view.hidden or not fromHost(sender) or tonumber(f[1]) ~= view.id then return end
    local self, roster, upTo = me(), ns.GroupRoster(), nil
    for i = 2, #f do
        local name, n = f[i]:match("^(.+)=(%d+)$")
        if name and ns.SameNameIn(name, self, roster) then upTo = tonumber(n) end
    end
    if not upTo then return end
    local count = {}
    for _, id in ipairs(view.mine) do count[id] = (count[id] or 0) + 1 end
    for id, p in pairs(view.pending) do
        if p.n <= upTo then
            count[id] = p.want
            view.pending[id] = nil
            view.result = { item = id, res = RES.OK, t = now() }
        end
    end
    view.mine, view.items = {}, {}
    for id, n in pairs(count) do
        for _ = 1, n do
            view.mine[#view.mine + 1] = id
            view.items[id] = view.items[id] or {}
            table.insert(view.items[id], self)
        end
    end
    table.sort(view.mine)
    if view.max then view.left = math.max(0, view.max - #view.mine) end
    ns.Fire("SRROUND", "view")
end)

ns.CommOn("SO", function(sender, f)
    if not view or not fromHost(sender) or tonumber(f[1]) ~= view.id then return end
    if f[2] == "k" then
        local key = baseOf(view.base, f[3])
        if not key then return end
        local stand = snapshot(view.items)
        local _, items = baseOf(stand, key)
        view.base[key] = items
        ns.Fire("SRROUND", "list")
        return
    end
    if not view.open then return end
    view.mode = f[2]
    local n = tonumber(f[3]) or 1
    if view.reopened ~= n then
        view.reopened, view.base, view.baseDue = n, nil, nil
        if f[2] == "r" then
            view.baseDue = true
            takeBase()
        elseif view.sawClosed and whole() then
            -- only a stand seen while closed: later it may hold the entry of a late joiner, who would be locked out of his own
            view.base = snapshot(view.items)
        end
        view.sawClosed = nil
    end
    ns.Fire("SRROUND", "view")
end)

-- The raid leader's side of R.Compared: from the entries he hears.
function R.ComparedHeard()
    if not view or view.hidden or not view.base or not whole() then return nil end
    if not ns.HomeGroup() or ns.Plain(UnitIsGroupLeader("player")) ~= true then return nil end
    return { base = view.base, now = snapshot(view.items), host = false, id = view.id }
end

ns.CommOn("SH", function(sender, f)
    if not view or not fromHost(sender) or tonumber(f[1]) ~= view.id then return end
    if f[2] == "r" then view.hard = {} end
    if f[3] ~= "-" then
        for id in f[3]:gmatch("%d+") do view.hard[tonumber(id)] = true end
    end
    ns.Fire("SRROUND", "view")
end)

ns.CommOn("SX", function(sender, f)
    if not view or not fromHost(sender) or tonumber(f[1]) ~= view.id then return end
    if f[2] == "r" then view.extra = {} end
    if f[3] ~= "-" then
        local seen = {}
        for _, id in ipairs(view.extra) do seen[id] = true end
        for id in f[3]:gmatch("%d+") do
            id = tonumber(id)
            if not seen[id] then seen[id] = true; view.extra[#view.extra + 1] = id end
        end
    end
    ns.Fire("SRROUND", "view")
end)

ns.CommOn("SI", function(sender, f)
    if not view or not fromHost(sender) or tonumber(f[1]) ~= view.id or view.hidden then return end
    local touched = {}
    if f[2] == "r" then view.incoming = {} end
    local function put(items, id, names, add)
        local list, there = {}, {}
        if add then for _, n in ipairs(items[id] or {}) do list[#list + 1] = n; there[n] = true end end
        for n in names:gmatch("[^,]+") do
            if view.dup or not there[n] then list[#list + 1] = n end
        end
        table.sort(list)
        items[id] = #list > 0 and list or nil
    end
    for i = 3, #f do
        local id, names = f[i]:match("^(%d+)=(.*)$")
        id = tonumber(id)
        if id then
            touched[id] = true
            put(view.items, id, names, f[2] == "a")
            if view.incoming then put(view.incoming, id, names, f[2] == "a") end
        end
    end
    swapWhole()
    takeBase()
    deriveMine()
    for id, p in pairs(view.pending) do
        if touched[id] and R.MineCount(view, id) == p.want then
            view.pending[id] = nil
            view.result = { item = id, res = RES.OK, t = now() }
        end
    end
    ns.Fire("SRROUND", "view")
end)

function R.Request(op, item)
    local round = hosted()
    if round then
        local res = R.Handle(me(), op, item)
        return res == RES.OK, res
    end
    if not view then return nil, L["Keine SR-Runde."] end
    if not view.open then return nil, L["Die SR-Runde ist geschlossen."] end
    if viewLocked() then return nil, L["Die SR-Runde ist nur noch für Nachzügler offen; deine Reservierung steht."] end
    if op == "+" and item and view.hard and view.hard[item] then return false, RES.HARD end
    if ns.CommHeld() then return nil, L["Im Bosskampf nicht möglich."] end
    -- what the raider sees counts, with the clicks still on their way: the lead gets them in their order
    local v = R.View()
    local have = R.MineCount(v, item)
    if whole() then
        if op == "+" and v.left and v.left <= 0 then return false, RES.FULL end
        if op == "+" and have > 0 and not v.dup then return false, RES.DUP end
        if op == "-" and have == 0 and v.left then return false, RES.NOTRES end
    end
    local held, p = view, nil
    if item and item > 0 then
        view.clicks = (view.clicks or 0) % 9999 + 1
        p = { op = op, t = now(), n = view.clicks, want = math.max(0, have + (op == "+" and 1 or -1)) }
    end
    -- it never went out (a boss fight began): the row goes back at once and says so
    local function lost()
        if not p or view ~= held or held.pending[item] ~= p then return end
        held.pending[item] = nil
        held.result = { item = item, res = RES.LOST, t = now() }
        ns.Fire("SRROUND", "view")
    end
    local before = p and view.pending[item]
    if p then view.pending[item] = p end
    local ok, why = ns.CommSend("SW", { tostring(view.id), op, tostring(item or 0), p and tostring(p.n) or nil }, "WHISPER", view.host,
        { ttl = 20, first = LANE, lost = lost })
    if not ok then
        if p then view.pending[item] = before end
        return nil, why
    end
    ns.Fire("SRROUND", "view")
    return true
end

function R.Absent()
    local round, sr = hosted()
    if not round or not ns.HomeGroup() then return {}, 0 end
    local names, seen, n = {}, {}, 0
    for item, list in pairs(sr.byItem or {}) do
        for _, name in ipairs(list) do
            if not ns.InMyGroup(name) then
                n = n + srTimes(sr, item, name)
                if not seen[name] then
                    seen[name] = true
                    names[#names + 1] = name
                end
            end
        end
    end
    table.sort(names)
    return names, n
end

-- The host allowed or took something himself: the raid leader's own copy of the stand follows for this raider, once the entries
-- of the moment are out (SI a second after a change).
local function tellFollow(round, key)
    if round.hidden then return end
    C_Timer.After(3, function()
        local now_ = hosted()
        if now_ and now_ == round and chan() then ns.CommSend("SO", { tostring(round.id), "k", key }, chan(), nil, { ttl = 60 }) end
    end)
end

-- The host takes an item from a raider himself: that is no swap, the kept stand follows (F-360).
local function followBase(round, item, name)
    local key, items = baseOf(round.base, name)
    if not key then return end
    tellFollow(round, key)
    local known
    for i, id in ipairs(items) do
        if id == item then table.remove(items, i); known = true; break end
    end
    -- the item he had swapped to: the host has decided, what is left is fine
    if not known then items = itemsOf(AmisiaDB.softres, name) end
    round.base[key] = #items > 0 and items or nil
end

-- A raider who left and was taken out.
local function dropBase(round, name)
    local key = baseOf(round.base, name)
    if not key then return end
    round.base[key] = nil
    tellFollow(round, key)
end

-- In a hidden round nobody hears an SI: the raider whose entries the host changed gets his own.
local function tellHidden(round, sr, name)
    if not round.hidden or (me() and ns.SameName(name, me())) then return end
    for _, n in ipairs(ns.GroupRoster()) do
        if ns.SameNameIn(name, n, ns.GroupRoster()) then
            local mine = itemsOf(sr, n)
            sendSA(n, round, sr, n, 0, RES.OK, math.max(0, round.max - #mine), mine)
            return
        end
    end
end

R.StandOf = baseOf

-- The stand to compare with (F-360): { base, now (both { [name] = { item, ... } }, R.StandOf), host } for the host of a round opened again, and for the raid
-- leader who hears it (nothing in a hidden round: he does not know the entries); nil for everybody else.
function R.Compared()
    local round, sr = hosted()
    if round then
        if not round.reopened or round.over or type(round.base) ~= "table" then return nil end
        return { base = round.base, now = snapshot(hostItems(sr)), host = true, id = round.id }
    end
    return R.ComparedHeard and R.ComparedHeard() or nil
end

-- "Erlauben": what the raider has now counts from here on.
function R.Permit(name)
    local round, sr = hosted()
    local key = round and baseOf(round.base, name)
    if not key then return false end
    local now_ = itemsOf(sr, name)
    round.base[key] = #now_ > 0 and now_ or nil
    tellFollow(round, key)
    ns.Fire("SRROUND", "list")
    return true
end

-- "Zurücksetzen": the raider gets back what he had when the round was opened again; a hard reserve of today stays out. Returns
-- true and the items left out.
function R.ResetTo(name)
    local round, sr = hosted()
    local key, old = baseOf(round and round.base, name)
    if not key then return false end
    local touched, left = {}, {}
    for _, item in ipairs(itemsOf(sr, name)) do
        if removeOne(sr, item, name) then touched[item] = true end
    end
    for _, item in ipairs(old) do
        if ns.HardReserveOf(item) then
            left[#left + 1] = item
        else
            addOne(sr, item, key)
            touched[item] = true
        end
    end
    for n in pairs(round.none or {}) do
        if ns.SameNameIn(n, name, ns.GroupRoster()) then round.none[n] = nil end
    end
    local back = itemsOf(sr, name)
    round.base[key] = #back > 0 and back or nil
    for _, item in ipairs(ns.SortedKeys(touched)) do changed(sr, item) end
    tellFollow(round, key)
    tellHidden(round, sr, name)
    if not (me() and ns.SameName(name, me())) then
        ns.Say(L["Amisia: Die Lootleitung hat deine Reservierung auf den Stand vor dem Wiederöffnen gesetzt."], "WHISPER", key, { ttl = 120 })
    end
    for _, item in ipairs(left) do ns.msg(L["%s ist jetzt eine Hard-Reserve und bleibt weg."]:format(chatLink(item))) end
    return true, left
end

function R.RemoveAbsent()
    local round, sr = hosted()
    if not round then return 0 end
    local n = 0
    for _, name in ipairs((R.Absent())) do
        for _, item in ipairs(itemsOf(sr, name)) do
            if removeOne(sr, item, name) then
                n = n + 1
                dropBase(round, name)
                changed(sr, item)
            end
        end
    end
    return n
end

function R.Remove(item, name)
    local round, sr = hosted()
    if not round or not removeOne(sr, item, name) then return false end
    followBase(round, item, name)
    changed(sr, item)
    tellHidden(round, sr, name)
    ns.Say(L["Amisia: Die Lootleitung hat deine Reservierung %s entfernt."]:format(chatLink(item)), "WHISPER", name, { ttl = 120 })
    return true
end

-- The heard entries as they will be once the lead answered the clicks still on their way (F-385): items, mine, left.
local function expected()
    if next(view.pending) == nil then return view.items, view.mine, view.left end
    local self, roster = me(), ns.GroupRoster()
    local items, count = {}, {}
    for id, names in pairs(view.items) do items[id] = names end
    for _, id in ipairs(view.mine) do count[id] = (count[id] or 0) + 1 end
    for id, p in pairs(view.pending) do
        local list = {}
        for _, n in ipairs(view.items[id] or {}) do
            if not ns.SameNameIn(n, self, roster) then list[#list + 1] = n end
        end
        for _ = 1, p.want do list[#list + 1] = self end
        table.sort(list)
        items[id] = #list > 0 and list or nil
        count[id] = p.want
    end
    local mine = {}
    for id, n in pairs(count) do for _ = 1, n do mine[#mine + 1] = id end end
    table.sort(mine)
    return items, mine, view.left and view.max and math.max(0, view.max - #mine) or view.left
end

-- What the window shows: the own round as host, else the heard one { host (true: this client), hostName, key, max, dup,
-- hidden, ends, open, items = { [id] = { names } }, mine, left, none, pending = { [id] = { op } }, result }, or nil.
function R.View()
    local round, sr = hosted()
    if round then
        local mine = itemsOf(sr, me() or "")
        return { host = true, hostName = me(), key = round.key, max = round.max, dup = round.dup, hidden = round.hidden,
                 ends = round.ends, open = isOpen(round), items = hostItems(sr), mine = mine,
                 left = math.max(0, round.max - #mine), none = round.none and round.none[me() or ""] or false, pending = {},
                 count = tonumber(sr.count) or 0, reservers = reservers(sr), noneCount = ns.Count(round.none or {}),
                 hard = type(sr.hard) == "table" and sr.hard or {}, extra = round.extra or {},
                 reopened = round.reopened and isOpen(round) or false, late = round.late and isOpen(round) or false,
                 locked = round.late and baseOf(round.base, me()) ~= nil or false }
    end
    if not view then return nil end
    local t = now()
    for item, p in pairs(view.pending) do
        if t - p.t >= PENDING_FOR then
            view.pending[item] = nil
            view.result = { item = item, res = RES.LOST, t = t }
            ask()                      -- no answer: what the lead has
        end
    end
    local items, mine, left = expected()
    local open = view.open and (not view.ends or ns.ServerTime() < view.ends)
    local stale = open and (view.heard and t - view.heard > SS_OPEN_EVERY * 2.5 or offline(view.hostName)) or false
    return { host = false, stale = stale, hostName = view.hostName, key = view.key, max = view.max, dup = view.dup, hidden = view.hidden,
             ends = view.ends, open = open, items = items, mine = mine, left = left, none = view.none,
             pending = view.pending, result = view.result, count = view.count, hard = view.hard or {}, extra = view.extra or {},
             reopened = open and view.mode ~= nil, late = open and view.mode == "l",
             locked = open and viewLocked() or false }
end

-- f(name) -> how many of entries (name -> number) are his, as ns.SameNameIn(entry, name, list) says it for a name of list, without comparing
-- every entry with every name.
local function tally(entries, list)
    local exact, first, bare, carry = {}, {}, {}, {}
    for x, n in pairs(entries) do
        x = ns.FullName(x)
        if x then
            local low = x:lower()
            local f = low:match("^(%S+)")
            exact[low] = (exact[low] or 0) + n
            first[f] = (first[f] or 0) + n
            if low == f then bare[f] = (bare[f] or 0) + n end
        end
    end
    for _, x in ipairs(list) do
        x = ns.FullName(x)
        if x then
            local f = x:lower():match("^(%S+)")
            carry[f] = (carry[f] or 0) + 1
        end
    end
    return function(name)
        name = ns.FullName(name)
        if not name then return 0 end
        local low = name:lower()
        local f = low:match("^(%S+)")
        -- by the first name alone only where one side has no surname, and one of the list carries it
        if low == f and carry[f] == 1 then return first[f] or 0 end
        return (exact[low] or 0) + (low ~= f and carry[f] == 1 and bare[f] or 0)
    end
end

-- The group's members and how far each is with the shown round (host: everyone; raider: from the entries, not in a hidden
-- round): { { name, class, n, none, state = full/none/part/open } }, open ones first, then by name; and how many are done.
-- nil when it cannot be told.
local STATE_ORDER = { open = 1, part = 2, none = 3, full = 4 }
function R.Raiders(v)
    v = v or R.View()
    if not v or (v.hidden and not v.host) then return nil end
    local idx = ns.GroupIndex()
    local list = #idx.list > 0 and idx.list or { me() }
    local round = hosted()
    local self = me()
    local out, done = {}, 0
    local entries, nones = {}, {}
    for _, names in pairs(v.items or {}) do
        for _, x in ipairs(names) do entries[x] = (entries[x] or 0) + 1 end
    end
    for x in pairs(round and round.none or {}) do nones[x] = 1 end
    local countOf, noneOf = tally(entries, list), tally(nones, list)
    for k, name in ipairs(list) do
        local n = countOf(name)
        local none = false
        if round then
            none = noneOf(name) > 0
        elseif self and ns.SameName(name, self) then
            none = v.none and true or false
        end
        local state = (v.max and n >= v.max and "full") or (none and n == 0 and "none") or (n > 0 and "part") or "open"
        if state == "full" or state == "none" then done = done + 1 end
        out[#out + 1] = { name = name, class = idx.class[k], n = n, none = none, state = state }
    end
    table.sort(out, function(a, b)
        if a.state ~= b.state then return STATE_ORDER[a.state] < STATE_ORDER[b.state] end
        return a.name < b.name
    end)
    return out, done
end

function R.MineCount(v, item)
    local n = 0
    for _, id in ipairs(v and v.mine or {}) do if id == item then n = n + 1 end end
    return n
end

C_Timer.NewTicker(1, ns.Perf.Wrap("Ticker SoftResRound", function()
    local round = hosted()
    if round and ns.ServerTime() - round.id > ROUND_TTL then
        local ok, err = pcall(R.Finish)
        if not ok then report(err) end
        round = nil
    end
    if round then
        if round.open and round.ends and ns.ServerTime() >= round.ends then
            local ok, err = pcall(R.Close)
            if not ok then report(err) end
        else
            sendSS(false)
        end
    end
    if view and view.open and view.ends and ns.ServerTime() >= view.ends then
        view.open = false
        ns.Fire("SRROUND", "view")
    end
    if view and view.heard and now() - view.heard > SS_CLOSED_EVERY * 2 then dropView() end
end))

local members = 0
ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    local n = GetNumGroupMembers() or 0
    if n > members and lastSS then lastSS.sig = nil; lastSS.t = 0 end
    members = n
    checkView()
end)

ns.OnEvent("PLAYER_REGEN_ENABLED", function()
    checkView()                       -- a host who left during the fight
    if pendingOpen then
        pendingOpen = false
        local v = R.View()
        if v and v.open and R.Window then R.Window.Show() end
    end
end)

-- Handing the round over (F-317, spec docs/specs/2026-12-16-sr-uebergabe.md, D-237): the host offers it to another who may run
-- a round (SG o), whispers him the whole state (SG e/h/x/n, then z) and every change meanwhile; he checks it against the
-- hash, says yes (SK ok) and announces it with the same round id, which raiders take as the new host.
local OFFER_FOR, OFFER_GAP = 60, 30
local taking               -- the new host: { from, fromName, id, n, key, max, flags, ends, open, hash, count, items, hard, extra, none, at }
local offerNo, offerAt = 0, nil

local function noneNames(round)
    local out = {}
    for name in pairs(round.none or {}) do out[#out + 1] = name end
    table.sort(out)
    return out
end

local function sendGive(round, sr)
    local g = giving
    local no = tostring(g.n)
    sendSI(sr, round, ns.SortedKeys(sr.byItem), "WHISPER", g.to, true, { no, "e" })
    sendIds("SG", round, ns.SortedKeys(type(sr.hard) == "table" and sr.hard or {}), "WHISPER", g.to, { no, "h" })
    sendIds("SG", round, type(round.extra) == "table" and round.extra or {}, "WHISPER", g.to, { no, "x" })
    sendIds("SG", round, noneNames(round), "WHISPER", g.to, { no, "n" })
    ns.CommSend("SG", { tostring(round.id), no, "z" }, "WHISPER", g.to, { ttl = 120, first = LANE })
end

-- What changed while the offer waits, together every SI_GAP seconds: two messages per change never let the new host catch up (F-385).
local giveDue, giveSoon, giveNone = {}, false, nil
giveChanged = function(sr, item)
    local round = sr.round
    if not giving or not round or giving.id ~= round.id then return end
    if item then giveDue[item] = true end
    if giveSoon then return end
    giveSoon = true
    C_Timer.After(SI_GAP, function()
        giveSoon = false
        local ids = ns.SortedKeys(giveDue)
        giveDue = {}
        local r, list = hosted()
        if not giving or not r or giving.id ~= r.id then return end
        local no = tostring(giving.n)
        if #ids > 0 then sendSI(list, r, ids, "WHISPER", giving.to, false, { no, "e" }) end
        local none = giving.n .. ":" .. table.concat(noneNames(r), ",")
        if none ~= giveNone then
            giveNone = none
            sendIds("SG", r, noneNames(r), "WHISPER", giving.to, { no, "n" })
        end
    end)
end

-- Who in the group could take the round over (F-317): with an Amisia that knows the handover, and an officer of the own
-- guild, the raid leader or the master looter (a five-man leader alone is not enough); sorted.
local HANDOVER_SINCE = "2.154.0"
local function mayTake(n)
    if ns.HomeRaid() and (raidRank(n) or 0) >= 2 then return "leader" end
    local ml = ns.MasterLooterNow and ns.MasterLooterNow()
    if ml and ns.SameNameIn(n, ml, ns.GroupRoster()) then return "master" end
    return ns.IsVerifiedOfficer(n) == true and "officer" or nil
end
local function isMasterLooter()
    local ml, self = ns.MasterLooterNow and ns.MasterLooterNow(), me()
    return ml ~= nil and self ~= nil and ns.SameName(ml, self)
end
function R.HandoverCandidates()
    local out, self = {}, me()
    for _, e in ipairs(ns.VersionSeen and ns.VersionSeen() or {}) do
        local n = e.name
        if e.where == "raid" and n and not (self and ns.SameName(n, self)) and ns.InMyGroup(n)
            and ns.CompareVersion(e.v, HANDOVER_SINCE) >= 0 and mayTake(n) then
            out[#out + 1] = n
        end
    end
    table.sort(out)
    return out
end

-- For the menu "Übergeben...": everyone in the group who may take the round: { name, class, role (mayTake), v (version
-- seen, nil without Amisia), ok (can take it now) }, those who can first, then by name.
function R.HandoverList()
    local out, self, group = {}, me(), ns.GroupRoster()
    local seen = {}
    for _, e in ipairs(ns.VersionSeen and ns.VersionSeen() or {}) do
        if e.where == "raid" then seen[#seen + 1] = e end
    end
    local can = R.HandoverCandidates()
    for _, n in ipairs(group) do
        local role = not (self and ns.SameName(n, self)) and mayTake(n)
        if role then
            local _, class = ns.InGroup(n)
            local x = { name = n, class = class, role = role, ok = false }
            for _, e in ipairs(seen) do if ns.SameNameIn(e.name, n, group) then x.v = e.v end end
            for _, c in ipairs(can) do if ns.SameNameIn(c, n, group) then x.ok = true end end
            out[#out + 1] = x
        end
    end
    table.sort(out, function(a, b)
        if a.ok ~= b.ok then return a.ok end
        return a.name:lower() < b.name:lower()
    end)
    return out
end

function R.Handover(name)
    local round, sr = hosted()
    if not round or round.over then return nil, L["Keine eigene SR-Runde."] end
    if type(name) ~= "string" or (me() and ns.SameName(name, me())) or not ns.InMyGroup(name) then
        return nil, L["%s ist nicht in der Gruppe."]:format(tostring(name))
    end
    local ok
    for _, n in ipairs(R.HandoverCandidates()) do if ns.SameName(n, name) then ok = true end end
    if not ok then return nil, L["%s kann die SR-Runde nicht übernehmen (Offizier, Raidleiter oder Plündermeister mit aktuellem Amisia)."]:format(name) end
    if offerAt and now() - offerAt < OFFER_GAP then return nil, L["Gerade erst angeboten: kurz warten."] end
    offerNo = offerNo % 999999 + 1
    offerAt = now()
    giving = { to = name, name = name, n = offerNo, id = round.id, at = now() }
    ns.CommSend("SG", { tostring(round.id), tostring(offerNo), "o", round.key, tostring(round.max), flags(round),
        round.ends and tostring(round.ends) or "-", isOpen(round) and "o" or "c", hashOf(hostItems(sr), sr.hard, round.extra),
        tostring(math.min(tonumber(sr.count) or 0, 9999)) }, "WHISPER", name, { ttl = OFFER_FOR, first = LANE })
    sendSO(round, name)   -- F-360: he goes on with the same rule
    sendGive(round, sr)
    ns.msg(L["SR-Runde an %s angeboten, warte auf die Antwort."]:format(name))
    ns.Fire("SRROUND", "state")
    return true
end

function R.Giving() return giving end

ns.CommOn("SK", function(sender, f)
    local round, sr = hosted()
    if not giving or not round or tonumber(f[1]) ~= round.id or tonumber(f[2]) ~= giving.n then return end
    local name = listName(sender)
    if not name or not ns.SameNameIn(name, giving.name, ns.GroupRoster()) then return end
    local to = giving.name
    giving = nil
    if f[3] ~= "ok" then
        ns.msg(L["%s hat die SR-Runde nicht übernommen; du führst sie weiter."]:format(to))
        ns.Fire("SRROUND", "state")
        return
    end
    ns.CommCancel("SS")
    siDue = {}
    handedTo = { name = to, id = round.id, at = now() }
    local took = tookEntry(round.id)
    if took then took.mine, took.by = nil, to end
    sr.round = nil
    sr.from, sr.live, sr.src = to, true, "shared"
    prevList, lastSS, hashCache = nil, nil, nil
    gen = gen + 1
    if chan() then ns.CommSend("SG", { tostring(handedTo.id), f[2], "t", to }, chan(), nil, { ttl = 30, first = LANE }) end
    ns.MarkSoftResLoot()
    ns.msg(L["SR-Runde an %s übergeben."]:format(to))
    ns.Fire("SRROUND", "state")
    if ns.Refresh then ns.Refresh() end
end)

ns.CommOn("SG", function(sender, f)
    local id, n, k = tonumber(f[1]), tonumber(f[2]), f[3]
    if k == "t" then
        -- the old host confirms the handover: only now does this client lead the round (review 2026-12-20: it led at its own yes, and
        -- a yes after the old host stopped waiting gave the round two hosts)
        local t = taking
        local from = listName(sender)
        if t and t.accepted and t.id == id and t.n == n and (t.from == sender or (from and ns.SameName(from, t.fromName or "")))
            and type(f[4]) == "string" and ns.SameName(f[4], me() or "") then
            R.BecomeHost(t)
            return
        end
        if view and fromHost(sender) and view.id == id then view.next = f[4] end
        return
    end
    if k == "?" then
        local round, sr = hosted()
        local name = listName(sender)
        if giving and round and id == round.id and n == giving.n and name and ns.SameNameIn(name, giving.name, ns.GroupRoster()) then
            sendGive(round, sr)
        end
        return
    end
    if k == "o" then
        if not view or not fromHost(sender) or view.id ~= id or hosted() or not (R.CanHost() or isMasterLooter()) then
            ns.CommSend("SK", { f[1], f[2], "no" }, "WHISPER", sender, { ttl = 30 })
            return
        end
        taking = { from = sender, fromName = view.hostName, id = id, n = n, key = f[4], max = tonumber(f[5]), flags = f[6],
                   ends = tonumber(f[7]), open = f[8] == "o", hash = f[9], count = tonumber(f[10]) or 0,
                   items = {}, hard = {}, extra = {}, none = {}, at = now() }
        return
    end
    local t = taking
    if not t or t.id ~= id or t.n ~= n or t.from ~= sender then return end
    -- while the yes is on its way the old host still takes requests and sends them here: they stay in t
    if k == "e" then
        if f[4] == "r" then t.items = {} end
        for i = 5, #f do
            local item, names = f[i]:match("^(%d+)=(.*)$")
            item = tonumber(item)
            if item then
                local list = {}
                if f[4] == "a" then for _, x in ipairs(t.items[item] or {}) do list[#list + 1] = x end end
                for x in names:gmatch("[^,]+") do list[#list + 1] = x end
                table.sort(list)
                t.items[item] = #list > 0 and list or nil
            end
        end
    elseif k == "h" then
        if f[4] == "r" then t.hard = {} end
        if f[5] ~= "-" then for x in f[5]:gmatch("%d+") do t.hard[tonumber(x)] = true end end
    elseif k == "x" then
        if f[4] == "r" then t.extra = {} end
        if f[5] ~= "-" then for x in f[5]:gmatch("%d+") do t.extra[#t.extra + 1] = tonumber(x) end end
    elseif k == "n" then
        if f[4] == "r" then t.none = {} end
        if f[5] ~= "-" then for x in f[5]:gmatch("[^,]+") do t.none[x] = true end end
    elseif k == "z" then
        if t.shown then return end
        if t.accepted then return end
        if hashOf(t.items, t.hard, t.extra) ~= t.hash then
            if not t.asked then
                t.asked = true
                ns.CommSend("SG", { f[1], f[2], "?" }, "WHISPER", sender, { ttl = 30 })
            else
                taking = nil
                ns.CommSend("SK", { f[1], f[2], "no" }, "WHISPER", sender, { ttl = 30 })
                ns.msg(L["Die SR-Runde kam nicht vollständig an; sie bleibt bei %s."]:format(t.fromName or "?"))
            end
            return
        end
        t.shown = true
        if R.Window and R.Window.AskTakeover then R.Window.AskTakeover(t) else R.AcceptHandover() end
    end
end)

function R.Taking() return taking end

-- The new host says yes: the old host hears it and confirms to the raid (SG "t"); only then is the round his
-- (R.BecomeHost). The old host waits OFFER_FOR from his offer; a later yes finds nobody waiting.
local ACCEPT_WAIT = 20
function R.AcceptHandover()
    local t = taking
    if not t or t.accepted or hosted() or now() - t.at > OFFER_FOR - 5 then
        if t and not t.accepted then taking = nil end
        return nil, L["Das Angebot ist abgelaufen."]
    end
    t.accepted = now()
    ns.CommSend("SK", { tostring(t.id), tostring(t.n), "ok" }, "WHISPER", t.from, { ttl = 15 })
    ns.Fire("SRROUND", "state")
    return true
end

-- This client leads the round t from now on (handed to it, or taken over); v: how it heard the round until now.
local function leadRound(t, v)
    local sr = { version = 3, date = date("%Y-%m-%d"), raw = "", byItem = {}, times = {}, renamed = {}, reminded = {}, src = "round",
                 notes = {}, classes = {}, plus = {}, hard = {}, at = t.id, count = 0, began = R.Began(t.id) }
    for item, names in pairs(t.items) do
        local uniq, seen = {}, {}
        for _, x in ipairs(names) do
            if seen[x] then
                sr.times[item] = sr.times[item] or {}
                sr.times[item][x] = (sr.times[item][x] or 1) + 1
            else
                seen[x] = true
                uniq[#uniq + 1] = x
            end
            sr.count = sr.count + 1
        end
        if #uniq > 0 then sr.byItem[item] = uniq end
    end
    for item in pairs(t.hard) do sr.hard[item] = { to = "", note = "" } end
    local fl = t.flags or "-"
    sr.round = { id = t.id, key = t.key, max = t.max, dup = fl:find("d", 1, true) and true or nil,
                 hidden = fl:find("h", 1, true) and true or nil, ends = t.ends, open = t.open or nil, none = t.none,
                 extra = #t.extra > 0 and t.extra or nil }
    -- F-360: a round that was open again stays that for its new host; he compares with what he took over
    local mode = v and v.mode
    if mode and t.open then
        local held = mode == "l" and v.base
        sr.round.base = held or snapshot(hostItems(sr))
        sr.round.reopened = (v.reopened or 1) + (held and 0 or 1)
        sr.round.late = mode == "l" and next(sr.round.base) ~= nil and true or nil
    end
    sr.hidden = sr.round.hidden
    ns.SoftResReplaced(AmisiaDB.softres, sr)
    AmisiaDB.softres = sr
    prevList, lastSS, hashCache, handedTo = nil, nil, nil, nil
    view = nil
    gen = gen + 1
    sendSS(true)
    local channel = chan()
    if channel then R.TellWhole() end
    C_Timer.After(4, function() if hosted() then sendSS(true) end end)
    local host = me() or "?"
    sayRaid(L["SR-Runde jetzt bei %s: '!sr [Item]' an %s flüstern."]:format(host, host),
        ("SR round now with %s: whisper '!sr [item]' to %s."):format(host, host))
    ns.MarkSoftResLoot()
    ns.Fire("SRROUND", "start")
    if ns.Refresh then ns.Refresh() end
    return true
end

function R.BecomeHost(t)
    if taking ~= t or hosted() then return false end
    taking = nil
    -- F-428: a round that was taken over before stays that; the count says who has it last
    local e = tookEntry(t.id)
    if e then e.by, e.hand, e.mine, e.over = me(), (e.hand or 0) + 1, true, nil end
    return leadRound(t, view and view.id == t.id and view or nil)
end

function R.DeclineHandover()
    local t = taking
    taking = nil
    if t then ns.CommSend("SK", { tostring(t.id), tostring(t.n), "no" }, "WHISPER", t.from, { ttl = 30 }) end
end

-- Taking a round over whose host is gone (F-428, spec docs/specs/2027-01-01-sr-uebernahme.md, D-327): only while the game shows him offline
-- or he left the group; as long as he is there, the round changes hands only by his own offer (above).
local CLAIM_WAIT = 3               -- seconds for an objection: the host himself, one who took it already, another who clicked too
local HINT_AFTER = 20
local BACK_FOR = 90                -- a host back in the group this long without a word of his round has ended it

-- The heard round this player could take over now and why ("offline", "left"), or nil.
local function takeable()
    if not ns.FOREVER or hosted() or not ns.HomeGroup() then return nil end
    if not (ns.IsOfficerView() or isMasterLooter() or (ns.HomeRaid() and ns.Plain(UnitIsGroupLeader("player")) == true)) then return nil end
    local v = view or orphan
    if not v or v.hidden or ns.ServerTime() - v.id > ROUND_TTL then return nil end
    if offline(v.hostName) then return v, "offline" end
    if v == orphan and #ns.GroupRoster() > 0 and not ns.InMyGroup(v.hostName) then return v, "left" end
    return nil
end

local function openNow(v) return v.open and (not v.ends or ns.ServerTime() < v.ends) or false end

-- For the window: { hostName, key, why, count (what the host announced), known (the reservations this client has) }, or nil.
function R.Lost()
    local v, why = takeable()
    if not v then return nil end
    local known = 0
    for _, names in pairs(v.items) do known = known + #names end
    return { hostName = v.hostName, key = v.key, why = why, count = math.max(v.count or 0, known), known = known, busy = claiming ~= nil }
end

-- Raiders outside the guild take a round only from the raid's lead, an assistant or the master looter.
local function needsAssist()
    if isMasterLooter() or not me() or (raidRank(me()) or 0) >= 1 then return false end
    for _, n in ipairs(ns.GroupRoster()) do
        if ns.IsVerifiedMember(n) == false then return true end
    end
    return false
end

local function takeNow(c)
    local v = takeable()
    if c.by then
        ns.msg(L["SR-Runde: %s übernimmt sie gerade."]:format(c.by))
    elseif v ~= c.v or (v == view and v.heard and v.heard > c.t) then
        ns.msg(L["SR-Runde nicht übernommen: %s führt sie."]:format(view and view.hostName or c.v.hostName))
    elseif ns.CommHeld() then
        ns.msg(L["SR-Runde nicht übernommen: im Bosskampf nicht möglich."])
    else
        local before, ids = tookEntry(v.id), {}
        for _, id in ipairs(before and before.ids or {}) do ids[#ids + 1] = id end
        ids[#ids + 1] = v.id
        -- the first stays: it says when the raid's list began
        while #ids > MAX_TOOK do table.remove(ids, 2) end
        local id = math.max(ns.ServerTime(), v.id + 1)
        noteTook(id, ids, me()).mine = true
        local open = openNow(v)
        taking = nil
        leadRound({ id = id, key = v.key, max = v.max, flags = v.dup and "d" or "-", ends = open and v.ends or nil,
                    open = open, items = v.items, hard = v.hard or {}, extra = cleanIds(v.extra), none = {} }, v)
        if needsAssist() then
            ns.msg(L["Raider außerhalb der Gilde sehen deine SR-Runde erst, wenn du Assistent bist."])
        end
    end
    ns.Fire("SRROUND", "state")
end

-- Takes the round over: asks the group, and without an objection leads it CLAIM_WAIT later. Returns true, or nil and the reason.
function R.TakeOver()
    local v = takeable()
    if not v then return nil, L["Die Lootleitung ist wieder da, oder die SR-Runde ist vorbei."] end
    if ns.CommHeld() then return nil, L["Im Bosskampf nicht möglich."] end
    if claiming then return true end
    local c = { id = v.id, v = v, t = now() }
    claiming = c
    ns.CommSend("SU", { tostring(v.id), "w" }, chan(), nil, { ttl = CLAIM_WAIT, first = LANE })
    C_Timer.After(CLAIM_WAIT, function()
        if claiming ~= c then return end
        claiming = nil
        takeNow(c)
    end)
    ns.Fire("SRROUND", "state")
    return true
end

ns.Listen("SRROUND", function(what)
    if what ~= "start" then return end
    view, orphan, claiming = nil, nil, nil
    local round = hosted()
    stayed = round and round.id or nil
end)

-- Who could take the round over hears it once, in the chat and only while it is open: a short drop of the host says nothing.
local lostId, lostSince, hintedId
C_Timer.NewTicker(5, ns.Perf.Wrap("Ticker SR host gone", function()
    checkView()
    if not view and not orphan then lostId = nil return end
    if orphan and not ns.CommHeld() then
        if not ns.InMyGroup(orphan.hostName) or offline(orphan.hostName) then
            orphan.back = nil
        else
            orphan.back = orphan.back or now()
            if now() - orphan.back > BACK_FOR then orphan = nil end
        end
    end
    local v, why = takeable()
    local id = v and v.id or nil
    if id ~= lostId then
        lostId, lostSince = id, now()
        ns.Fire("SRROUND", "state")
        if ns.Refresh then ns.Refresh() end
    end
    if not v or hintedId == id or not openNow(v) or now() - lostSince < HINT_AFTER or ns.CommHeld() then return end
    hintedId = id
    ns.msg((why == "left" and L["%s hat die Gruppe verlassen, die SR-Runde läuft noch. Du kannst sie übernehmen: SR-Fenster, \"Runde übernehmen\"."]
        or L["%s ist offline, die SR-Runde läuft noch. Du kannst sie übernehmen: SR-Fenster, \"Runde übernehmen\"."]):format(v.hostName))
end))

-- The question (D-237 addendum 2026-12-17): only when the group's leader changes and the new one also leads the loot (master
-- looter, or no master looter) and may take it; never at a join or another roster change.
local lastLeader, askedLead
local function askNewLeader(lead)
    local round = hosted()
    if not round or round.over or giving then return end
    local now_ = ns.GroupLeaderNow and ns.GroupLeaderNow()
    if not now_ or not ns.SameName(now_, lead) then return end
    local ml = ns.MasterLooterNow and ns.MasterLooterNow()
    if ml and not ns.SameNameIn(ml, lead, ns.GroupRoster()) then return end
    if askedLead and ns.SameName(askedLead, lead) then return end
    for _, n in ipairs(R.HandoverCandidates()) do
        if ns.SameNameIn(n, lead, ns.GroupRoster()) then
            askedLead = lead
            if R.Window and R.Window.AskHandover then R.Window.AskHandover(n) end
            return
        end
    end
end
local function leaderChanged()
    if InCombatLockdown() or not ns.HomeGroup() then return end
    local lead = ns.GroupLeaderNow and ns.GroupLeaderNow()
    if not lead then return end
    local before = lastLeader
    lastLeader = lead
    if not before or ns.SameName(before, lead) or (me() and ns.SameName(lead, me())) then return end
    C_Timer.After(3, function() askNewLeader(lead) end)
end
local leaderGen = 0
for _, ev in ipairs({ "PARTY_LEADER_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD" }) do
    ns.OnEvent(ev, function()
        leaderGen = leaderGen + 1
        local mine = leaderGen
        C_Timer.After(1, function() if mine == leaderGen then leaderChanged() end end)
    end)
end

-- F-318: at a login (not /reload) outside any group, the own round still running from before: asked whether it ends (else
-- it ends only after 12 h, and no list moves to the old raids until then).
ns.OnEvent("PLAYER_ENTERING_WORLD", function(login)
    if not login then return end
    C_Timer.After(8, function()
        local round = hosted()
        if not round or round.over or ns.HomeGroup() or not (R.Window and R.Window.AskFinishOld) then return end
        R.Window.AskFinishOld(round)
    end)
end)

C_Timer.NewTicker(5, ns.Perf.Wrap("Ticker SR handover", function()
    if giving and now() - giving.at > OFFER_FOR then
        ns.msg(L["Keine Antwort von %s; du führst die SR-Runde weiter."]:format(giving.name))
        giving = nil
        ns.Fire("SRROUND", "state")
    end
    if taking and taking.accepted and now() - taking.accepted > ACCEPT_WAIT then
        ns.msg(L["Die Übergabe kam nicht zustande; die SR-Runde bleibt bei %s."]:format(taking.fromName or "?"))
        taking = nil
        ns.Fire("SRROUND", "state")
    elseif taking and not taking.accepted and now() - taking.at > OFFER_FOR * 2 then
        taking = nil
    end
end))

-- The live list (2026-12-16): while another loot lead's round is open and not hidden, this client keeps its entries as the
-- soft-reserve list (src "shared", from the host, live), so tooltips, loot window and rolls know them before the round
-- closes; an own imported list stays. When the round goes, the live copy goes; the host's shared list (SoftResShare)
-- follows once it is closed.
local liveSoon = false
local function liveChanged()
    ns.MarkSoftResLoot()
    if ns.SoftResImportChanged then ns.SoftResImportChanged() end
    if ns.Refresh then ns.Refresh() end
end

local function syncLive()
    liveSoon = false
    local sr = AmisiaDB and AmisiaDB.softres
    if hosted() then return end
    if not view then
        -- the round went: the live copy stays as the host's plain list (his shared list replaces it once it comes; a group round
        -- or a host who does not share sends none); an empty one goes
        if sr and sr.live then
            if (tonumber(sr.count) or 0) > 0 then sr.live = nil else AmisiaDB.softres = nil end
            liveChanged()
        end
        return
    end
    if view.hidden then
        if sr and sr.live then
            AmisiaDB.softres = nil
            liveChanged()
        end
        return
    end
    if not view.open then return end
    if sr and not sr.from and not sr.live then return end
    if not view.hash or view.hash ~= viewHash() then return end
    local list = { version = 3, date = date("%Y-%m-%d"), raw = "", byItem = {}, times = {}, renamed = {}, reminded = {},
                   src = "shared", from = view.hostName, at = view.id, notes = {}, classes = {}, plus = {}, hard = {},
                   count = 0, live = true, used = true, raid = R.RaidName(view.key), began = R.Began(view.id) }
    for id, names in pairs(view.items or {}) do
        local uniq, seen = {}, {}
        for _, n in ipairs(names) do
            if seen[n] then
                list.times[id] = list.times[id] or {}
                list.times[id][n] = (list.times[id][n] or 1) + 1
            else
                seen[n] = true
                uniq[#uniq + 1] = n
            end
            list.count = list.count + 1
        end
        if #uniq > 0 then list.byItem[id] = uniq end
    end
    for id in pairs(view.hard or {}) do list.hard[id] = { to = "", note = "" } end
    ns.SoftResReplaced(sr, list)
    AmisiaDB.softres = list
    liveChanged()
end

-- Whether this client keeps a live list of an open round now: SoftResShare takes no other shared list meanwhile (the two
-- would replace each other every few minutes).
function R.LiveHeld()
    local sr = AmisiaDB and AmisiaDB.softres
    return sr ~= nil and sr.live == true and view ~= nil and view.open and not view.hidden or false
end

ns.Listen("SRROUND", function(what)
    if what == "view" and not liveSoon then
        liveSoon = true
        C_Timer.After(1, syncLive)
    end
    if R.Window and R.Window.Refresh then R.Window.Refresh() end
    if what == "view" and ns.Refresh then ns.Refresh() end
end)

end)
