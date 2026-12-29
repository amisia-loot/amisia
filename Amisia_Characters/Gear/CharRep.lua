-- Reputation and currencies of each character (F-402, D-308, docs/specs/2026-12-29-charaktere-auktionen-ruf.md): read LIM.delay seconds after the login and
-- after a change, never in combat. The client's lists hide what stands under a folded head, and unfolding would change the player's own windows:
-- known factions (FACTIONS and those of any own character) and currencies are asked for by number as well.
-- Kept as e.reps = "faction:standing 1-8:progress in it:its span,..." and e.coins = "currency:amount,...".
local ADDON, ns = ...
ns.Load(function()
local C = ns.Chars
local Kit = C.Kit

local LIM = { delay = 5, max = 100, tries = 3 }
-- the client's factions with a reputation (its table Faction, build 71619), without heads, tests and the profession paths
local FACTIONS = { 21, 47, 54, 59, 68, 69, 70, 72, 76, 81, 87, 92, 93, 270, 349, 369, 470, 471, 509, 510, 529, 530, 576, 577, 589, 609, 729, 730, 749, 809,
    889, 890, 909, 910, 2586, 2587, 2641, 2719, 2740, 2747, 2758, 2765, 2778, 2779, 2782, 2787, 2798, 2799, 2819, 2826, 2827 }

-- where a character that never met a neutral faction starts (its ReputationBase): standing there is no progress
local START = { [21] = { 500 }, [369] = { 500 }, [470] = { 500 }, [577] = { 500 }, [2719] = { 500 }, [2827] = { 500 }, [529] = { 200 }, [92] = { 2000 },
    [93] = { 2000 }, [609] = { 2000 }, [471] = { 150, 500 }, [2787] = { 500 }, [2782] = { 1 }, [2826] = { 1 } }
local function untouched(id, at)
    if at == 0 then return true end
    for _, v in ipairs(START[id] or {}) do if at == v then return true end end
    return false
end

local function api(space, key) return type(_G[space]) == "table" and _G[space][key] or nil end
local function num(v) return tonumber(ns.Plain(v)) end

-- { [faction] = { standing, progress, span } } of an entry
function C.Reps(e)
    local out = {}
    for id, rank, done, span in tostring(type(e) == "table" and e.reps or ""):gmatch("(%d+):(%d):(%d+):(%d+)") do
        rank = tonumber(rank)
        if rank >= 1 and rank <= 8 then out[tonumber(id)] = { rank, tonumber(done), tonumber(span) } end
    end
    return out
end
-- { [currency] = amount } of an entry
function C.Coins(e)
    local out = {}
    for id, n in tostring(type(e) == "table" and e.coins or ""):gmatch("(%d+):(%d+)") do out[tonumber(id)] = tonumber(n) end
    return out
end

local function pack(rows)
    table.sort(rows, function(a, b) return a[1] < b[1] end)
    local out = {}
    for i = 1, math.min(#rows, LIM.max) do out[i] = table.concat(rows[i], ":") end
    return table.concat(out, ",")
end

-- Every faction or currency any own character has: the ones to ask for by number.
local function known(of)
    local ids = {}
    for _, r in ipairs(C.All(true)) do
        for id in pairs(of(r.e)) do ids[id] = true end
    end
    return ids
end

local function readReps(e)
    local byID, count, byIndex = api("C_Reputation", "GetFactionDataByID"), api("C_Reputation", "GetNumFactions"), api("C_Reputation", "GetFactionDataByIndex")
    if type(byID) ~= "function" then return nil end
    local had, listed = C.Reps(e), {}
    for i = 1, Kit.askNumber(count) or 0 do
        local ok, d = Kit.ask(byIndex, i)
        if ok and type(d) == "table" and (ns.Plain(d.isHeader) ~= true or ns.Plain(d.isHeaderWithRep) == true) then
            local id = num(d.factionID)
            if id and id > 0 then listed[id] = true end
        end
    end
    local ids = known(C.Reps)
    for _, id in ipairs(FACTIONS) do ids[id] = true end
    for id in pairs(listed) do ids[id] = true end
    local rows, answers = {}, 0
    for id in pairs(ids) do
        local ok, d = Kit.ask(byID, id)
        local rank, low, high, at
        if ok and type(d) == "table" then
            rank, low, high, at = num(d.reaction), num(d.currentReactionThreshold), num(d.nextReactionThreshold), num(d.currentStanding)
        end
        if rank and low and high and at and rank >= 1 and rank <= 8 then
            answers = answers + 1
            local done = math.max(0, math.floor(at - low))
            -- one never met answers too: only progress, or one the client lists or listed for this character
            if rank > 4 or (rank == 4 and (not untouched(id, at) or had[id] and at > 0)) or (rank < 4 and (listed[id] or had[id])) then
                rows[#rows + 1] = { id, rank, ("%.0f"):format(done), ("%.0f"):format(math.max(0, high - low)) }
            end
        elseif had[id] then
            local h = had[id]
            rows[#rows + 1] = { id, h[1], ("%.0f"):format(h[2]), ("%.0f"):format(h[3]) }
        end
    end
    if answers == 0 then return nil end
    return pack(rows)
end

local function readCoins(e)
    local info, size, row = api("C_CurrencyInfo", "GetCurrencyInfo"), api("C_CurrencyInfo", "GetCurrencyListSize"), api("C_CurrencyInfo", "GetCurrencyListInfo")
    if type(info) ~= "function" then return nil end
    local ids, had = known(C.Coins), C.Coins(e)
    for i = 1, Kit.askNumber(size) or 0 do
        local ok, d = Kit.ask(row, i)
        local id = ok and type(d) == "table" and ns.Plain(d.isHeader) ~= true and num(d.currencyID)
        if id and id > 0 then ids[id] = true end
    end
    local rows = {}
    for id in pairs(ids) do
        local ok, d = Kit.ask(info, id)
        local n = ok and type(d) == "table" and num(d.quantity) or had[id]
        if n and n > 0 and n < 1e12 then rows[#rows + 1] = { id, ("%.0f"):format(n) } end
    end
    return pack(rows)
end

local dirty, due, tries = { reps = true, coins = true }, false, 0
local soon
function C.ReadRep()
    if Kit.combat() then return false end
    local e = Kit.entry()
    if not e then return false end
    local any = false
    for key, read in pairs({ reps = readReps, coins = readCoins }) do
        if dirty[key] then
            dirty[key] = false
            local v = read(e)
            if v and e[key] ~= v then
                e[key] = v
                any = true
            end
            -- no answer yet: asked again a few times
            if v then tries = 0 elseif tries < LIM.tries then
                tries = tries + 1
                soon(key)
            end
        end
    end
    if any then Kit.changed() end
    return true
end
function soon(key)
    if key then dirty[key] = true end
    if due then return end
    due = true
    C_Timer.After(LIM.delay, function()
        due = false
        C.ReadRep()
    end)
end
ns.OnEvent("PLAYER_ENTERING_WORLD", function() dirty.coins = true soon("reps") end)
ns.OnEvent("UPDATE_FACTION", function() soon("reps") end)
ns.OnEvent("CURRENCY_DISPLAY_UPDATE", function() soon("coins") end)
ns.OnEvent("PLAYER_REGEN_ENABLED", function() if dirty.reps or dirty.coins then soon() end end)

-- Names and icons, asked of the client once
local names, coins = {}, {}
function C.FactionName(id)
    if names[id] then return names[id] end
    local ok, d = Kit.ask(api("C_Reputation", "GetFactionDataByID"), id)
    local name = ok and type(d) == "table" and ns.Plain(d.name) or nil
    if type(name) ~= "string" or name == "" then return "#" .. id end
    names[id] = name
    return name
end
-- { name, icon, wide = one amount for the whole account }
function C.CoinInfo(id)
    if coins[id] then return coins[id] end
    local ok, d = Kit.ask(api("C_CurrencyInfo", "GetCurrencyInfo"), id)
    local name = ok and type(d) == "table" and ns.Plain(d.name) or nil
    if type(name) ~= "string" or name == "" then return { name = "#" .. id } end
    coins[id] = { name = name, icon = ns.Plain(d.iconFileID), wide = ns.Plain(d.isAccountWide) == true }
    return coins[id]
end

-- What the pages show. The factions of the shown characters: { { id, name, by = { [character] = { standing, progress, span } }, best } }, the furthest first.
function C.RepRows(chars)
    local by, out = {}, {}
    for _, r in ipairs(chars) do
        for id, x in pairs(C.Reps(r.e)) do
            local f = by[id]
            if not f then
                f = { id = id, name = C.FactionName(id), by = {}, best = -1 }
                by[id] = f
                out[#out + 1] = f
            end
            f.by[r.name] = x
            f.best = math.max(f.best, x[1] * 1e6 + x[2])
        end
    end
    table.sort(out, function(a, b)
        if a.best ~= b.best then return a.best > b.best end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    return out
end
-- The currencies: { { id, name, icon, wide, by = { [character] = amount }, sum } }, by name.
function C.CoinRows(chars)
    local by, out = {}, {}
    for _, r in ipairs(chars) do
        for id, n in pairs(C.Coins(r.e)) do
            local c = by[id]
            if not c then
                local info = C.CoinInfo(id)
                c = { id = id, name = info.name, icon = info.icon, wide = info.wide, by = {}, sum = 0 }
                by[id] = c
                out[#out + 1] = c
            end
            c.by[r.name] = n
            c.sum = c.wide and math.max(c.sum, n) or c.sum + n
        end
    end
    table.sort(out, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    return out
end
end)
