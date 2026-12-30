-- F-421, D-319: for attendance every group and evening of an instance in one lockout week is one raid; a boss killed again by the same group is a new
-- one; without a known weekly reset an evening stands alone. Bosses of a group whose recorders sent no kills come from its awards; "Unknown" is nobody;
-- a random run counts nowhere; who was late stays late beside another officer's copy.
local DAY = 86400
local now = STUB.now
STUB.guild = { { name = "Vuloo", rank = 1, self = true } }; STUB.rankFlags = { [1] = { [22] = true } }
local A, B = {}, {}
for i = 1, 6 do
    A[i], B[i] = "Anna " .. ("abcdef"):sub(i, i), "Bert " .. ("abcdef"):sub(i, i)
    STUB.guild[#STUB.guild + 1] = { name = A[i], rank = 3 }
    STUB.guild[#STUB.guild + 1] = { name = B[i], rank = 3 }
end
STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(12); NS.GuildMember("Vuloo")
STUB.officer = true
NS.Set("ui.view", "officer")
-- the week began three days before now
STUB.weekReset = 4 * DAY
local GR = NS.GuildRaids
GR.Raids()   -- makes the store

local function own(id, start, members, kills, inst)
    local s = { id = id, date = date("%Y-%m-%d", start), zone = "Z", instanceID = inst or 3052, start = start, last = start + 5400, guild = "Amisia", members = {}, loot = {},
        items = {}, drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
    for _, n in ipairs(members) do s.members[n] = { class = "MAGE", first = start, last = start + 5400 } end
    for i, k in ipairs(kills or {}) do s.kills[i] = { name = k, start = start + 60 * i, t = start + 60 * i + 30, ok = true } end
    table.insert(AmisiaDB.sessions, s)
    return s
end
-- what another officer recorded, without kills when nil (an Amisia before F-419); awards { winner, item, source }
local copies = 0
local function copy(by, start, members, awards, kills, inst)
    copies = copies + 1
    local r = { v = 1, d = date("%Y-%m-%d", start), i = inst or 3052, z = "Z", t0 = start, l = start + 5400, ld = "", a = {}, g = {}, m = {}, k = kills }
    for i, n in ipairs(members) do r.m[i] = { n, "MAGE" } end
    for i, a in ipairs(awards) do r.a[i] = { ("%06x%06x"):format(a.id or copies, i), a[1], a[2], 60 * i, "MS", 0, a[3], "player", "", 0 } end
    r.h, r.at, r.by = GR._test.digest(r), start + 6000, by
    AmisiaDB.guildRaids.list[("%07x"):format(copies)] = r
    return r
end
local function with(list, ...) local out = { ... } for _, n in ipairs(list) do out[#out + 1] = n end return out end
local function stat(range)
    NS.Fire("DATA_CHANGED")
    local res, by = NS.StatsBuild({ range = range or "all" }), {}
    for _, p in ipairs(res.all) do by[p.name] = p end
    return res, by
end
local function att(p) return p and ("%d/%d/%d"):format(p.raids, p.total, p.streak) or "none" end

-- 1. Vuloo's group ran the evening before yesterday; group Bert too, and it went on yesterday without its last player
AmisiaDB.sessions = {}
own("w0", now - 9 * DAY, with(A, "Vuloo"))
own("w1", now - 2 * DAY, with(A, "Vuloo"), { "Frostheuler" })
copy("Bert a", now - 2 * DAY + 60, B, { { "Bert a", 1, "Chillhowl" }, { "Bert b", 2, "Amethrax" }, { "Bert b", 3, "Amethrax" }, { "Bert c", 4, "Tiefschluchtyeti" } })
copy("Bert a", now - DAY, { B[1], B[2], B[3], B[4], B[5], "Unknown" }, { { "Bert a", 5, "Sonya Darkhallow" } })
local res, P = stat()
assert(#GR.Raids() == 2 and res.raids == 2 and res.runs == 4, res.raids .. " " .. res.runs)
assert(att(P.Vuloo) == "2/2/2", "the other group's second evening is no missed raid: " .. att(P.Vuloo))
assert(att(P["Bert a"]) == "1/1/1" and att(P["Bert f"]) == "1/1/1", att(P["Bert a"]) .. " " .. att(P["Bert f"]))
assert(P["Bert a"].chars[1].raids == 1 and P["Bert a"].items == 2 and P["Bert a"].perRaid == 2)
assert(not P.Unknown, "a name that had not loaded is nobody")
-- 2. the bosses of group Bert from its awards: each once, no trash
assert(P["Bert a"].bosses == 3 and P["Bert f"].bosses == 2 and P.Vuloo.bosses == 1, P["Bert a"].bosses .. " " .. P["Bert f"].bosses)

-- 3. another week is another raid; the same boss again for the same group within the week too (an instance that resets more often)
own("o1", now - 2 * DAY, with(A, "Vuloo"), { "Onyxia" }, 249)
own("o2", now - DAY, A, { "Onyxia" }, 249)
res, P = stat()
assert(res.raids == 4 and att(P.Vuloo) == "3/4/3" and att(P["Anna a"]) == "4/4/4", res.raids .. " " .. att(P.Vuloo))

-- 4. without the client's weekly reset each evening stands alone
STUB.weekReset = nil
res, P = stat()
assert(res.raids == 5 and att(P["Bert f"]) == "1/4/1", res.raids .. " " .. att(P["Bert f"]))
STUB.weekReset = 4 * DAY

-- 5. a random run with four of the guild: not in the statistics, still in the own list
local n = #AmisiaDB.sessions
own("p1", now - 5 * 3600, { "Vuloo", A[1], A[2], A[3], "Frem Da", "Frem De", "Frem Di", "Frem Do", "Frem Du", "Frem Dy" }, { "Onyxia" }, 9999)
res, P = stat()
assert(#NS.Sessions() == n + 1 and res.raids == 4 and not P["Frem Da"] and att(P.Vuloo) == "3/4/3", "a random run counts nowhere")
assert(GR.Counts(AmisiaDB.sessions[n + 1]) == false)
-- with a fifth it is the guild's, and stays so when players leave the guild
AmisiaDB.sessions[n + 1].members[A[4]] = { class = "MAGE", first = now - 5 * 3600, last = now }
res, P = stat()
assert(res.raids == 5 and P["Frem Da"])
STUB.guild = { STUB.guild[1] }; STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(12)
assert(stat().raids == 5, "it was the guild's raid then")

-- 6. late stays late, although another officer's copy with an award more knows nothing of it; a kill named in two languages is one
AmisiaDB.sessions, AmisiaDB.guildRaids.list = {}, {}
STUB.guild = { STUB.guild[1] }
for i = 1, 6 do STUB.guild[#STUB.guild + 1] = { name = A[i], rank = 3 } end
STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(12)
local s = own("l1", now - DAY, with(A, "Vuloo"), { "Frostheuler" })
s.members[A[1]].late, s.members[A[1]].first = true, s.start + 60
copy("Anna b", s.start, with(A, "Vuloo"), { { "Anna b", 7, "Chillhowl" } }, { { "Chillhowl", 92 } })
res, P = stat()
assert(res.raids == 1 and P["Anna b"].items == 1 and P["Anna b"].bosses == 1, P["Anna b"].bosses)
assert(P["Anna a"].late == 1 and P["Anna b"].late == 0, "who was late stays late")
print("stats lockouts ok")
