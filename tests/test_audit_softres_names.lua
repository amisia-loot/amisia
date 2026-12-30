-- The quick paths of the name checks say what the plain comparison says, on random names (umlauts, surnames, dashes, realms, first names only):
-- R.Raiders against ns.SameNameIn over every entry, the suggestions of ns.SoftResCheck against the whole edit distance of every pair.
local seed = 4711
local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return math.floor(seed / 65536) % n + 1 end
local FIRST = { "Jörg", "Jorg", "Ändra", "Anna", "Ana", "Annabell", "Bob", "Bobby", "Bobbington", "Bobingtn", "Çelik", "Vulo", "Vuloo", "Al", "Fraktur", "Fractur", "jörg", "Éowyn" }
local LAST = { "Stein", "Stein-Herz", "Sturmwind", "Sturmwint", "Eisherz", "Übel", "Ubel", "Tal", "Müller", "Mueller" }
local function name()
    local n = FIRST[rnd(#FIRST)]
    local k = rnd(10)
    if k <= 6 then n = n .. " " .. LAST[rnd(#LAST)] elseif k == 7 then n = n .. "-Donnerstein" elseif k == 8 then n = n .. "  " .. LAST[rnd(#LAST)] .. "-DieAldor" end
    return n
end
local CLASSES = { "MAGE", "PRIEST", "ROGUE" }
local R = NS.SRRound

local function distance(a, b)
    local prev = {}
    for j = 0, #b do prev[j] = j end
    for i = 1, #a do
        local cur = { [0] = i }
        for j = 1, #b do cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a:byte(i) == b:byte(j) and 0 or 1)) end
        prev = cur
    end
    return prev[#b]
end
local function first(n) return n:match("^(%S+)"):lower() end

local suggested, counted = 0, 0
for round = 1, 60 do
    local roster, seen, classes = {}, {}, {}
    STUB.roster = {}
    for _ = 1, rnd(24) do
        local n = NS.FullName(name())
        if not seen[n:lower()] then
            seen[n:lower()] = true
            roster[#roster + 1] = n
            classes[n:lower()] = CLASSES[rnd(3)]
            STUB.roster[#STUB.roster + 1] = { name = n, class = classes[n:lower()] }
        end
    end
    STUB.fire("GROUP_ROSTER_UPDATE")
    local by, all, wants = {}, {}, {}
    for item = 1, 12 do
        by[item] = {}
        for _ = 1, rnd(4) do
            local n = name()
            table.insert(by[item], n)
            all[#all + 1] = n
            if rnd(2) == 1 then wants[n] = CLASSES[rnd(3)] end
        end
    end

    -- how many entries are whose
    for _, x in ipairs((R.Raiders({ items = by, max = 9 }))) do
        local n = 0
        for _, e in ipairs(all) do if NS.SameNameIn(e, x.name, NS.GroupRoster()) then n = n + 1 end end
        assert(x.n == n, ("round %d, %s: %d instead of %d"):format(round, x.name, x.n, n))
        counted = counted + n
    end
    -- the host's "will nichts": the same names in the round
    AmisiaDB.softres = { byItem = {}, count = 0, round = { id = NS.ServerTime(), key = "barrow", max = 2, none = {} } }
    for _, e in ipairs(by[1]) do AmisiaDB.softres.round.none[e] = true end
    for _, x in ipairs((R.Raiders())) do
        local none = false
        for _, e in ipairs(by[1]) do none = none or NS.SameNameIn(e, x.name, NS.GroupRoster()) end
        assert(x.none == none, ("round %d, %s: none"):format(round, x.name))
    end
    AmisiaDB.softres = nil

    -- the suggestions for a name nobody carries
    local c = NS.SoftResCheck({ byItem = by, times = {}, classes = wants }, roster, classes)
    local got = {}
    for _, u in ipairs(c.unclear) do got[u.name] = table.concat(u.suggest, ",") end
    local surname = {}
    for _, u in ipairs(c.unclear) do if u.kind == "surname" then surname[u.name] = true end end
    for _, n in ipairs(c.absent) do
        if not surname[n] then
            local list = {}
            for _, r in ipairs(c.missing) do
                local d = (#n >= 4 and #r >= 4) and distance(n:lower(), r:lower()) or 99
                local same = wants[n] ~= nil and classes[r:lower()] == wants[n]
                if d <= (same and 3 or 2) or first(n) == first(r) then list[#list + 1] = { r = r, d = d, s = same and 0 or 1 } end
            end
            table.sort(list, function(a, b)
                if a.s ~= b.s then return a.s < b.s end
                if a.d ~= b.d then return a.d < b.d end
                return a.r < b.r
            end)
            local out = {}
            for i = 1, math.min(3, #list) do out[i] = list[i].r end
            local want = #out > 0 and table.concat(out, ",") or nil
            assert(got[n] == want, ("round %d, %s: %s instead of %s"):format(round, n, tostring(got[n]), tostring(want)))
            if want then suggested = suggested + 1 end
        end
    end
end
assert(suggested > 50 and counted > 200, "the names meet: " .. suggested .. " " .. counted)
print("softres names ok")
