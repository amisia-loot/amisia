--[[clients Anna_Amboss Ben_Nadel Clara_Kessel Dora_Stein Emil_Faden]]
-- Guild orders passed on while the requester is offline (F-382, D-293, spec 2026-12-27-gildenauftraege-weitergabe.md): Anna
-- orders and logs off; Ben logs in and hears it from Clara or Dora, only one of them says it; the login line counts it;
-- an order Anna took back does not return through Emil, who missed it; back online Anna's own word counts again; a
-- member cannot bring orders of somebody online, of an own character or of a stranger, nor keep one alive.
local A, B, Cl, Do, E = "Anna Amboss", "Ben Nadel", "Clara Kessel", "Dora Stein", "Emil Faden"
local ALL = { A, B, Cl, Do, E }
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function lines(name, part)
    local n = 0
    for _, m in ipairs(C(name, "STUB.messages")) do if has(m, part) then n = n + 1 end end
    return n
end
local off = {}
local function roster()
    local list, there = {}, {}
    for _, name in ipairs(ALL) do
        list[#list + 1] = { name = name, rank = 3, online = not off[name] }
    end
    BUS.setGuild(list)
    for _, name in ipairs(ALL) do if not off[name] then there[#there + 1] = name end end
    BUS.guild = there
    for _, name in ipairs(ALL) do C(name, [[STUB.fire("GUILD_ROSTER_UPDATE")]]) end
    BUS.tick(11)   -- the roster is read again at most every 10 s
end
local function setup(name)
    C(name, [[dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
        STUB.instance = { name = "Durotar", type = "none", id = 0 }]])
end
roster()
for _, name in ipairs(ALL) do setup(name) end
local knows = [[AmisiaDB.prof = { chars = { [STUB.player] = { [171] = { rank = 300, max = 300, day = NS.DropsToday(), known = { [2330] = true } } } } }]]
C(B, knows)
local function heard(name, id, from) return C(name, ("local o = AmisiaDB.orders; return o and o.heard[%q] and o.heard[%q][%q]"):format(from or A, from or A, id)) end
local function login(name)
    BUS.reload(name)
    setup(name)
    C(name, [[STUB.messages = {}; STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD", true, false)]])
end

---------------------------------------------------------------------------
-- Ben is away while Anna orders; she logs off, he logs in
---------------------------------------------------------------------------
off[B] = true
roster()
local id = C(A, [[return NS.GuildOrders.Create(2330, 4, "B", "Stoff hab ich")]])
local taken = C(A, [[return NS.GuildOrders.Create(3321, 1, "H")]])
BUS.tick(4)
assert(heard(Cl, id) and heard(Do, id) and heard(E, id) and not heard(B, id), "the three online heard it")
-- Emil misses that Anna takes the second order back
off[E] = true
roster()
C(A, ("NS.GuildOrders.Withdraw(%q)"):format(taken))
BUS.tick(4)
assert(not heard(Cl, taken) and heard(E, taken), "Emil still has the closed one")
off[A], off[E], off[B] = true, nil, nil
roster()
BUS.tick(3600)
login(B)
BUS.tick(105)
local e = heard(B, id)
assert(e and e.state == "O" and e.n == 4 and e.note == "Stoff hab ich" and (e.via == Cl or e.via == Do or e.via == E), "passed on")
assert(BUS.count({ kind = "OR", chan = "GUILD" }) <= 4, "nobody repeats what was said: " .. BUS.count({ kind = "OR" }))
local t = C(B, "time()")
assert(t - e.seen >= 3600 and t - e.at >= 3600, "last heard when Anna said it, not now")
assert(not heard(B, taken) and not heard(E, taken), "the closed order does not come back, and Emil learns of it")
BUS.tick(10)
assert(lines(B, "1 Gildenauftrag kannst du herstellen.") == 1 and lines(B, "Gildenauftrag von") == 0, "the login line, no line per order")
BUS.tick(130)
assert(lines(B, "kannst du herstellen.") == 1, "once")
-- the page: "laut", grey "Annehmen", the green ground of what one can make
C(B, [[NS.Dispatch("auftraege")]])
local row = [[local f = NS.PageFrame("professions"); for _, r in ipairs(f.orList.rows) do if r:IsShown() and r.item and r.item.order then return ]]
assert(has(C(B, row .. "r.line:GetText() end end"), "laut " .. e.via) and has(C(B, row .. "r.line:GetText() end end"), "offline"))
assert(C(B, row .. "r.can:IsShown() and not r.a2:IsEnabled() end end") == true, "marked, Annehmen grey")
-- saved and loaded again
BUS.reload(B)
setup(B)
assert(heard(B, id).via == e.via and heard(B, id).seen == e.seen, "kept over a /reload")

---------------------------------------------------------------------------
-- Anna is back: her own word counts, even against a made-up newer revision
---------------------------------------------------------------------------
local function relayed(name, from, ...)
    return C(name, ("return NS.GuildOrders.TakeRelay(%q, { %s })"):format(from, table.concat((function(...)
        local out = {}
        for i = 1, select("#", ...) do out[i] = ("%q"):format((select(i, ...))) end
        return out
    end)(...), ", ")))
end
assert(relayed(B, E, A, id, "900000", "2330", "1", "A", "O", "-", "7200", "falsch", "118", "7200") == "update")
off[A] = nil
roster()
assert(relayed(B, E, A, id, "900001", "2330", "1", "A", "O", "-", "7200", "-", "118", "7200") == nil, "online: only Anna speaks for Anna")
login(A)
BUS.tick(65)
e = heard(B, id)
assert(e and e.n == 4 and e.via == nil and e.rev < 900000 and e.note == "Stoff hab ich", "Anna's own state")
assert(C(B, ("return NS.GuildOrders.Accept(%q, %q)"):format(A, id)) == true)
BUS.tick(10)
assert(C(A, ("AmisiaDB.orders.own[%q].by"):format(id)) == B, "accepted")

---------------------------------------------------------------------------
-- bounds
---------------------------------------------------------------------------
off[A] = true
roster()
local ok = { "2330", "1", "A", "O", "-", "7200", "-", "118" }
local function try(from, who, oid, rev, quiet, change)
    local f = { who, oid, rev, unpack(ok) }
    f[12] = quiet
    for k, v in pairs(change or {}) do f[k] = v end
    return relayed(B, from, unpack(f))
end
assert(try(Cl, A, "beef", "1", "7200") == "new", "a good one")
assert(try(Cl, A, "beef", "1", "100") == "seen" and heard(B, "beef").seen > t, "a later word of Anna")
assert(try(A, A, "bee1", "1", "100") == nil, "the requester itself uses OA")
assert(try(Cl, B, "bee1", "1", "100") == nil, "never an own character's")
assert(try(Cl, "Fremder Mann", "bee1", "1", "100") == nil, "a stranger to the roster")
assert(try(Cl, A, "bee1", "1", tostring(15 * 86400), { [9] = tostring(20 * 86400) }) == nil, "not heard for 15 days")
assert(try(Cl, A, "bee1", "1", "9000") == nil, "last heard before it was placed")
assert(try(Cl, A, "bee1", "1", "100", { [5] = "21" }) == nil and try(Cl, A, "bee1", "1", "100", { [6] = "Z" }) == nil, "bad fields")
-- its end: only with a newer revision, and then it stays gone
assert(try(Do, A, id, tostring(heard(B, id).rev), "100", { [7] = "X" }) == nil and heard(B, id), "what Anna said herself needs a newer one")
assert(try(Do, A, "beef", "2", "100", { [7] = "X" }) == "closed" and not heard(B, "beef"))
assert(try(Cl, A, "beef", "5", "100") == "gone" and not heard(B, "beef"), "does not come back")
assert(try(Cl, A, "beef", "5", "10", { [9] = "10" }) == "gone", "not with a younger age either")
-- at most five open ones of one requester, and none pushes out what is there
for i = 1, 6 do try(Cl, A, ("aa0%d"):format(i), "1", "100") end
local n = C(B, ("local n = 0; for _ in pairs(AmisiaDB.orders.heard[%q]) do n = n + 1 end; return n"):format(A))
assert(n == 5 and heard(B, id), "five: " .. n)
-- off: nothing taken, nothing said
C(B, [[NS.Set("orders.on", false)]])
assert(try(Cl, A, "bee2", "1", "100") == nil)
C(B, [[NS.Set("orders.on", true)]])
-- the chat lockdown holds the round back
local before = BUS.count({ kind = "OR" })
BUS.lock(true)
C(Cl, [[STUB.fire("CHAT_MSG_ADDON", "Amisia", "1OQ\tabcd", "GUILD", "Emil Faden", "", 0, 0, "", 0)]])
BUS.tick(40)
assert(BUS.count({ kind = "OR" }) == before, "nothing in the lockdown")
BUS.lock(false)

---------------------------------------------------------------------------
-- review 2026-12-27
---------------------------------------------------------------------------
-- an end known elsewhere reaches who logs in with the outdated order; it is not counted
for _, name in ipairs(ALL) do C(name, "AmisiaDB.orders = nil") end
off = {}
roster()
local old = C(A, [[return NS.GuildOrders.Create(2330, 1, "B")]])
BUS.tick(4)
off[B] = true
roster()
C(A, ("NS.GuildOrders.Withdraw(%q)"):format(old))
BUS.tick(4)
off[A], off[B] = true, nil
roster()
BUS.tick(60)
login(B)
BUS.tick(112)
assert(not heard(B, old) and lines(B, "kannst du herstellen.") == 0, "Clara, Dora or Emil say it is closed")
-- a stale order nobody corrected falls once the requester is back and has spoken for itself
BUS.tick(130)
assert(try(E, A, "0dd1", "1", "100") == "new")
off[A] = nil
roster()
BUS.tick(130)
assert(heard(B, "0dd1"), "Anna gets the time to say it")
BUS.tick(130)
assert(not heard(B, "0dd1"), "then it is gone")
assert(lines(B, "kannst du herstellen.") == 0, "no late line")
-- the late line counts what was passed on after the first, never an order heard live
login(B)
BUS.tick(115)
local live = C(A, [[return NS.GuildOrders.Create(2330, 1, "B")]])
BUS.tick(130)
assert(heard(B, live) and lines(B, "Gildenauftrag von") == 1 and lines(B, "kannst du herstellen.") == 0, "one line for it")
-- a whispered state that changed while it waited is not sent
C(Do, [[STUB.fire("CHAT_MSG_ADDON", "Amisia", "1OQ\tabce", "GUILD", "Emil Faden", "", 0, 0, "", 0)]])
C(A, [[STUB.fire("CHAT_MSG_ADDON", "Amisia", "1OQ\tabcd", "GUILD", "Ben Nadel", "", 0, 0, "", 0)]])
BUS.tick(0.1)
C(A, ("NS.GuildOrders.Withdraw(%q)"):format(live))
BUS.tick(70)
assert(not heard(B, live), "an old answer does not bring it back")
-- at most 20 orders from one member, and they go first when the list is full
off[A], off[Cl], off[Do] = true, true, true
local crowd = {}
for i = 1, 6 do crowd[i] = ("Gast %s"):format(("abcdef"):sub(i, i)) end
for _, name in ipairs(crowd) do ALL[#ALL + 1] = name; off[name] = true end
local list = {}
for _, name in ipairs(ALL) do list[#list + 1] = { name = name, rank = 3, online = not off[name] } end
BUS.setGuild(list)
BUS.guild = { B, E }
C(B, [[AmisiaDB.orders = nil; STUB.fire("GUILD_ROSTER_UPDATE")]])
BUS.tick(11)
local took = 0
for i, name in ipairs(crowd) do
    for k = 1, 4 do if try(E, name, ("%02x%02x"):format(i, k), "1", "0") == "new" then took = took + 1 end end
end
assert(took == 20, "20 from one member: " .. took)
C(B, "NS.GuildOrders.LIM.heardMax = 21")
C(B, ([[local GO = NS.GuildOrders
    GO.Take(%q, { "c001", "1", "2330", "1", "B", "O", "-", "0", "-", "118" }); STUB.tick(5)
    GO.Take(%q, { "c002", "1", "2330", "1", "B", "O", "-", "0", "-", "118" })]]):format(Cl, Cl))
assert(heard(B, "c001", Cl) and heard(B, "c002", Cl), "what was passed on goes first")
-- the marks of closed orders: 20 per requester, so one member cannot push out another's
C(B, ([[local GO = NS.GuildOrders
    GO.Take(%q, { "c002", "2", "2330", "1", "B", "X", "-", "0", "-", "118" })
    for i = 1, 110 do GO.Take(%q, { ("%%04x"):format(i), "1", "2330", "1", "B", "X", "-", "0", "-", "0" }) end]]):format(Cl, E))
assert(C(B, ("AmisiaDB.orders.gone[%q].c002"):format(Cl)) ~= nil, "Clara's mark stays")
assert(C(B, ("local n = 0; for _ in pairs(AmisiaDB.orders.gone[%q]) do n = n + 1 end; return n"):format(E)) == 20)
print("guild orders relay ok")
