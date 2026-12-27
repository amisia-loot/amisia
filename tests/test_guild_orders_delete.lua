--[[clients Anna_Amboss Ben_Nadel Olga_Rat Paul_Rat Dora_Stein]]
-- An officer deletes a guild order (F-384, D-294, spec 2026-12-27-gildenauftraege-loeschen.md): Olga and Paul are officers. Gone at everyone, Anna reads
-- who did it and so does Ben, who had taken it; a member's OX counts nowhere; deleted while Anna is offline, it is gone at her after her login and
-- does not come back at the others meanwhile; the chat lockdown holds the message back; ten a minute per officer.
local A, B, O, P, Do = "Anna Amboss", "Ben Nadel", "Olga Rat", "Paul Rat", "Dora Stein"
local ALL = { A, B, O, P, Do }
local RANK = { [A] = 5, [B] = 5, [O] = 2, [P] = 2, [Do] = 5 }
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
        list[#list + 1] = { name = name, rank = RANK[name], online = not off[name] }
        if not off[name] then there[#there + 1] = name end
    end
    BUS.setGuild(list)
    BUS.guild = there
    for _, name in ipairs(ALL) do C(name, [[STUB.fire("GUILD_ROSTER_UPDATE")]]) end
    BUS.tick(11)
end
local function setup(name)
    C(name, ([[dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
        STUB.officer = %s
        STUB.instance = { name = "Durotar", type = "none", id = 0 }]]):format(tostring(RANK[name] == 2)))
end
for _, name in ipairs(ALL) do setup(name) end
roster()
C(B, [[AmisiaDB.prof = { chars = { [STUB.player] = { [171] = { rank = 300, max = 300, day = NS.DropsToday(), known = { [2330] = true } } } } }]])
local function heard(name, id) return C(name, ("local o = AmisiaDB.orders; return o and o.heard[%q] and o.heard[%q][%q]"):format(A, A, id)) end
local function order() local id = C(A, [[return NS.GuildOrders.Create(2330, 1, "B")]]); BUS.tick(4); return id end
local function del(name, id) return C(name, ("return NS.GuildOrders.Delete(%q, %q)"):format(A, id)) end
local function state(id) return C(A, ("AmisiaDB.orders.own[%q].state"):format(id)) end

---------------------------------------------------------------------------
-- everyone online, taken by Ben
---------------------------------------------------------------------------
local id = order()
assert(C(B, ("return NS.GuildOrders.Accept(%q, %q)"):format(A, id)) == true)
BUS.tick(5)
assert(state(id) == "T")
local ok, why = del(Do, id)
assert(not ok and has(why, "nur ein Offizier"), "Dora cannot")
-- her client changed by hand: nobody takes it
C(Do, "NS.SelfIsOfficer = function() return true end")
assert(del(Do, id) == true)
BUS.tick(5)
assert(BUS.count({ kind = "OX", sender = Do }) == 1 and state(id) == "T" and heard(B, id) and heard(O, id), "a member's OX counts nowhere")
assert(del(O, id) == true and not heard(O, id), "gone at once")
BUS.tick(5)
assert(state(id) == "X" and lines(A, "Olga Rat hat deinen Gildenauftrag gelöscht: 1x") == 1, "Anna reads who it was")
assert(lines(B, "Olga Rat hat den Gildenauftrag von Anna Amboss gelöscht") == 1 and lines(P, "gelöscht") == 0, "Ben had it")
for _, name in ipairs({ B, O, P, Do }) do assert(not heard(name, id), name .. ": gone") end
assert(not del(P, id), "a second officer finds nothing")

---------------------------------------------------------------------------
-- Anna offline: she learns of it after her login, once, and nobody sees the order again
---------------------------------------------------------------------------
C(Do, "NS.SelfIsOfficer = function() return false end")
local id2 = order()
off[A], off[Do] = true, true
roster()
assert(del(O, id2) == true)
BUS.tick(5)
assert(not heard(P, id2) and not heard(B, id2) and state(id2) == "O")
C(O, "NS.GuildOrdersLoaded(AmisiaDB)")   -- the mark is kept
off[A], off[Do] = nil, nil
roster()
assert(heard(Do, id2), "Dora missed the deletion")
BUS.reload(A)
setup(A)
C(A, [[STUB.messages = {}; STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD", true, false)]])
BUS.tick(75)
assert(state(id2) == "X" and lines(A, "hat deinen Gildenauftrag gelöscht") == 1, "told by whisper, one line")
for _, name in ipairs({ B, O, P, Do }) do assert(not heard(name, id2), name .. ": gone") end
assert(BUS.count({ kind = "OX", chan = "WHISPER", target = A }) <= 2, "at most one of each officer")

---------------------------------------------------------------------------
-- the lockdown; whispers about others; ten a minute
---------------------------------------------------------------------------
local id3 = order()
BUS.lock(true)
assert(del(P, id3) == true)
BUS.tick(20)
assert(state(id3) == "O")
BUS.lock(false)
BUS.tick(10)
assert(state(id3) == "X", "after it")
assert(C(B, ("return NS.GuildOrders.TakeKill(%q, { %q, 'aaaa' }, 'WHISPER')"):format(O, A)) == nil, "by whisper only about an own order")
assert(C(B, ("return NS.GuildOrders.TakeKill(%q, { 'Fremder Mann', 'aaaa' }, 'GUILD')"):format(O)) == nil, "a stranger")
BUS.tick(61)
local n = 0
for i = 1, 14 do
    if C(B, ("return NS.GuildOrders.TakeKill(%q, { %q, %q }, 'GUILD')"):format(O, A, ("%04x"):format(i))) == "marked" then n = n + 1 end
end
assert(n == 10, "ten a minute: " .. n)

-- more deletions than the others take in a minute: the rest waits at the officer instead of getting lost
BUS.tick(70)
local many = {}
for i = 1, 13 do
    many[i] = ("%04x"):format(0xe000 + i)
    local who = ("Gast %s"):format(("abc"):sub(i % 3 + 1, i % 3 + 1))
    many[i] = { who = who, id = many[i] }
end
local list = {}
for _, name in ipairs(ALL) do list[#list + 1] = { name = name, rank = RANK[name], online = true } end
for _, n in ipairs({ "Gast a", "Gast b", "Gast c" }) do list[#list + 1] = { name = n, rank = 5, online = false } end
BUS.setGuild(list)
BUS.guild = ALL
for _, name in ipairs(ALL) do C(name, [[STUB.fire("GUILD_ROSTER_UPDATE")]]) end
BUS.tick(11)
for _, name in ipairs({ O, B }) do
    for _, x in ipairs(many) do
        C(name, ("return NS.GuildOrders.Take(%q, { %q, '1', '2330', '1', 'B', 'O', '-', '0', '-', '118' })"):format(x.who, x.id))
    end
end
for _, x in ipairs(many) do C(O, ("return NS.GuildOrders.Delete(%q, %q)"):format(x.who, x.id)) end
local function left() local n = 0 for _, x in ipairs(many) do if C(B, ("return NS.GuildOrders.Heard(%q, %q) ~= nil"):format(x.who, x.id)) then n = n + 1 end end return n end
BUS.tick(20)
assert(left() == 3, "ten in the first minute: " .. left())
BUS.tick(75)
assert(left() == 0, "the rest after it: " .. left())
print("guild orders delete ok")
