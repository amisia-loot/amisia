-- Audit 2026-12-30: the loot table finds a character by its first name instead of looking through all; the same characters as the full look, on
-- made-up names with and without surname, realm and in other cases.
STUB.officer = true
NS.Set("ui.view", "officer")
NS.GuildRaids.LIMITS.guildMin = 0
local seed = 7
local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648 return math.floor(seed / 65536) % n + 1 end
local FIRST = { "Anna", "anna", "Bob", "Äda", "Kim", "Kim-Everlook", "Lia", "Annabell", "Ole" }
local LAST = { "", "", " Berg", " berg", " Berg-Tal", " Stein", "  Stein ", " Berg-Everlook" }
local function name() return FIRST[rnd(#FIRST)] .. LAST[rnd(#LAST)] end
local function slow(names)
    local all, known = {}, {}
    for _, raw in ipairs(names) do
        local n = NS.FullName(raw)
        local c = known[raw]
        if not c then
            for _, o in ipairs(all) do
                if NS.SameName(o.name, n) then
                    if #n > #o.name then o.name = n end
                    c = o
                    break
                end
            end
            if not c then c = { name = n, n = 0 } all[#all + 1] = c end
            known[raw] = c
        end
        c.n = c.n + 1
    end
    local out = {}
    for i, c in ipairs(all) do out[i] = c.name .. "=" .. c.n end
    return table.concat(out, ";")
end
for round = 1, 60 do
    local names, awards = {}, {}
    for i = 1, 25 do
        names[i] = name()
        awards[i] = { id = ("%06x%06x"):format(round, i), name = names[i], item = 32235, t = time() - 50 + i, kind = "MS", to = "player", src = "Boss" }
    end
    AmisiaDB.sessions = nil
    AmisiaDB.sessions = {}
    STUB.fire("ADDON_LOADED", "Amisia")
    table.insert(NS.Sessions(), { id = "r" .. round, date = "2026-01-01", zone = "MC", instanceID = 409, start = time() - 100, last = time(), members = {}, awards = awards,
        gone = {}, kills = {}, loot = {}, items = {}, drops = {}, bench = {}, outside = {} })
    local out = {}
    for i, c in ipairs(NS.LootGrid.Build({}).chars) do out[i] = c.name .. "=" .. c.n end
    assert(table.concat(out, ";") == slow(names), ("round %d: %s | %s"):format(round, table.concat(out, ";"), slow(names)))
end

-- many characters: only the ones of the same first name are compared
local awards = {}
for i = 1, 200 do awards[i] = { id = ("%012x"):format(i), name = ("Name%d Berg"):format(i), item = 32235, t = time(), kind = "MS", to = "player", src = "Boss" } end
NS.Sessions()[1].awards = awards
local calls, same = 0, NS.SameName
NS.SameName = function(...) calls = calls + 1 return same(...) end
assert(#NS.LootGrid.Build({}).chars == 200)
NS.SameName = same
assert(calls < 1000, "not everybody with everybody: " .. calls)
