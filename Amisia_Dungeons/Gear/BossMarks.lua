-- The bosses the player wants to kill (F-294, D-220, ns.BossMarks): a right click on a boss of the instance map
-- (UI/DungeonMapView.lua, the page's and the small window's) or in the dungeon bar's boss list marks it, another one
-- takes the mark away. A marked boss carries the game's skull mark; while a dungeon has marks, "the next boss"
-- (DBar.Bosses, so the bar, the map and its status line alike) is the next marked one alive, and none once all are dead.
-- Per character in AmisiaDB.bossMarks = { v = 1, list = { [character] = { [dungeon or raid key] = { [boss key of
-- DungeonNotes.lua] = true } } } }; a mark stays until it is taken away, over runs too. Nothing is ever sent.
-- Fires "BOSS_MARKS" with the key on every change.
local ADDON, ns = ...
ns.Load(function()
local R = ns.Runs

local B = {}
ns.BossMarks = B

B.MAX_CHARS, B.MAX_BOSSES = 100, 60
B.FILE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"
B.ICON = "|T" .. B.FILE .. ":13:13|t"

local function validKey(k) return type(k) == "string" and #k >= 1 and #k <= 40 and k:find("^[%w_:%-]+$") ~= nil end
local function validBoss(k)
    return type(k) == "string" and #k <= 64 and (k:find("^%d+$") ~= nil or k:find("^n:[^|%c]+$") ~= nil)
end

-- Shapes AmisiaDB.bossMarks (ADDON_LOADED): names and keys checked, whatever holds no mark dropped.
function B.Loaded()
    if not AmisiaDB then return nil end
    local src = AmisiaDB.bossMarks
    local list, chars = {}, 0
    for name, dungeons in pairs(type(src) == "table" and type(src.list) == "table" and src.list or {}) do
        if type(name) == "string" and name ~= "" and #name <= 80 and type(dungeons) == "table" and chars < B.MAX_CHARS then
            local own = {}
            for dkey, bosses in pairs(dungeons) do
                if validKey(dkey) and type(bosses) == "table" then
                    local set, n = {}, 0
                    for bk, on in pairs(bosses) do
                        if on == true and validBoss(bk) and n < B.MAX_BOSSES then set[bk], n = true, n + 1 end
                    end
                    if n > 0 then own[dkey] = set end
                end
            end
            if next(own) then list[name], chars = own, chars + 1 end
        end
    end
    AmisiaDB.bossMarks = { v = 1, list = list }
    return AmisiaDB.bossMarks
end

-- The marks of this character: { [dungeon key] = set }, made on first use with make; nil without any.
local function own(make)
    if not AmisiaDB then return nil end
    local t = AmisiaDB.bossMarks
    if type(t) ~= "table" or type(t.list) ~= "table" or t.v ~= 1 then t = B.Loaded() end
    local name = ns.UnitFullName("player")
    if not name then return nil end
    if not t.list[name] and make then t.list[name] = {} end
    return t.list[name], t.list, name
end

-- The saved key of the i-th boss of dkey's order, nil without such a boss.
local function keyOf(dkey, i)
    local f = R.Fact(dkey)
    local name = f and type(f.order) == "table" and f.order[i] or nil
    return name and ns.DungeonNotes.BossKey(dkey, i, name) or nil
end

-- Whether the i-th boss of dkey's order is marked.
function B.Has(dkey, i)
    local t = own()
    local set = t and dkey and t[dkey]
    local k = set and keyOf(dkey, i)
    return k ~= nil and k ~= false and set[k] == true
end

-- Marks the i-th boss of dkey's order or takes its mark away; answers whether it is marked now, nil without such a boss.
function B.Toggle(dkey, i)
    local k = validKey(dkey) and keyOf(dkey, i)
    if not k then return nil end
    local t, list, name = own(true)
    if not t then return nil end
    local set = t[dkey] or {}
    local on = not set[k]
    set[k] = on or nil
    t[dkey] = next(set) and set or nil
    if not next(t) then list[name] = nil end
    ns.Fire("BOSS_MARKS", dkey)
    return on
end

-- Takes all marks of dkey away.
function B.Clear(dkey)
    local t, list, name = own()
    if not (t and dkey and t[dkey]) then return end
    t[dkey] = nil
    if not next(t) then list[name] = nil end
    ns.Fire("BOSS_MARKS", dkey)
end

-- How many marked bosses of dkey's order are dead in this run, and how many are marked.
function B.Count(dkey)
    local f = R.Fact(dkey)
    local dead, n = 0, 0
    for i in ipairs(f and type(f.order) == "table" and f.order or {}) do
        if B.Has(dkey, i) then
            n = n + 1
            if R.Killed(dkey, i) then dead = dead + 1 end
        end
    end
    return dead, n
end

ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then B.Loaded() end
end)
end)
