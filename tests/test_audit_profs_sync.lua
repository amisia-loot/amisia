--[[clients Vulo_Sturmwind Fraktur Kim_Eisherz]]
-- Crafters.lua, when a sender with an unchanged digest is pulled again: a list cut to an older recipe index once the own data
-- grew (one stored before the index was kept is left alone), a crafter another sender's whole answer or the store's cap dropped;
-- and a sender asked for lists goes back to bitsets once both sides have the same data.
local VULO, FRAK, KIM = "Vulo Sturmwind", "Fraktur", "Kim Eisherz"
local ME = { [VULO] = "a0010001", [FRAK] = "b0020002", [KIM] = "c0030003" }
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 2 }, { name = KIM, rank = 4 } })
BUS.guild = { VULO, FRAK, KIM }
for _, name in ipairs(CLIENTS) do
    C(name, ([[dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
        STUB.instance = { name = "Durotar", type = "none", id = 0 }
        STUB.combat = false
        AmisiaDB.drops.me = %q
        STUB.fire("GUILD_ROSTER_UPDATE")]]):format(ME[name]))
end
C(VULO, [[assert(STUB.alts("Kim_Eisherz Fraktur"))]])
-- only the messages of this test travel
BUS.drop(function(m) return m.kind == "PV" or m.kind == "PQ" or m.kind == "PW" end)
local function src(who, field) return C(VULO, ("AmisiaDB.crafters.src[%q] and AmisiaDB.crafters.src[%q].%s"):format(who:lower(), who:lower(), field)) end
local function crafter(who) return C(VULO, ("AmisiaDB.crafters and AmisiaDB.crafters.c[%q]"):format(who)) end
local nonce = 7000
local function send(who, f, d, list, cut)
    nonce = nonce + 1
    C(VULO, ("NS.CraftersOpenAsk(%q, %d, %q)"):format(who, nonce, f))
    assert(C(who, ("return NS.CommSendBlob('PK', '0000-00-01:%d', { v = 1, d = %q, f = %q, m = %s, c = { %s } }, 'WHISPER', 'Vulo Sturmwind', {})"):format(
        nonce, d, f, tostring(cut), list)))
    BUS.tick(70)
end
local function build() C(VULO, "NS.Crafters.Changed() NS.Crafters.Has(2663)") end
local H = C(VULO, "NS.Crafters._index(164).hash")
local OTHER = "0badc0de"

-- a list of a sender with other data: cut to the own index, the format stays a list
send(FRAK, "L", "0badf00d", ("{ 'Fraktur', { { 164, 10, 75, %q, { 2663, 658, 46679 } } } }"):format(OTHER))
assert(crafter(FRAK).p[164].l == "2663,3321" and crafter(FRAK).p[164].i == H)
assert(src(FRAK, "f") == "L" and src(FRAK, "d") == "0badf00d")
build()
assert(src(FRAK, "d") == "0badf00d", "the same data: nothing to ask")
-- the own data grows
C(VULO, [[local list = NS.Data("PROFESSIONS").R[164]
    list[#list + 1] = "50000:1:1:1:60:70:T1"
    NS.Prof._reset()]])
build()
assert(src(FRAK, "d") == nil, "asked again at the next announcement")
assert(crafter(FRAK).p[164].l == "2663,3321", "what is known stays meanwhile")
-- a list stored before the index was kept with it
C(VULO, [[local s = AmisiaDB.crafters
    s.c.Fraktur.p[164].i = nil
    s.src.fraktur.d = "0badf00d"]])
build()
assert(src(FRAK, "d") == "0badf00d", "an old entry asks nobody")
-- both have the same data now: bitsets again
H = C(VULO, "NS.Crafters._index(164).hash")
send(FRAK, "L", "0badf00c", ("{ 'Fraktur', { { 164, 10, 75, %q, { 2663 } } } }"):format(H), 1)
assert(src(FRAK, "f") == "L", "a cut answer does not say it of all")
send(FRAK, "L", "0badf00e", ("{ 'Fraktur', { { 164, 10, 75, %q, { 2663, 658, 46679 } } } }"):format(H))
assert(crafter(FRAK).p[164].l == "2663,3321,50000")
assert(src(FRAK, "f") == nil and src(FRAK, "d") == "0badf00e", "back to bitsets")

-- Kim by itself, then named by its main, then left out by it
local kim = ("{ 'Kim Eisherz', { { 164, 300, 300, %q, '01' } } }"):format(H)
local frak = ("{ 'Fraktur', { { 164, 10, 75, %q, '01' } } }"):format(H)
send(KIM, "B", "aaaa0001", kim)
assert(crafter(KIM).via == KIM and src(KIM, "d") == "aaaa0001")
C(VULO, "AmisiaDB.crafters.c['Kim Eisherz'].seen = NS.DropsToday() - 15")
send(FRAK, "B", "bbbb0001", frak .. ", " .. kim)
assert(crafter(KIM).via == FRAK and src(KIM, "d") == "aaaa0001")
send(FRAK, "B", "bbbb0002", frak)
assert(crafter(KIM) == nil and src(FRAK, "d") == "bbbb0002")
assert(src(KIM, "d") == nil, "Kim's next announcement is pulled")

-- the store's cap: whoever goes comes back with its next announcement
send(KIM, "B", "aaaa0001", kim)
C(VULO, [[AmisiaDB.crafters.c['Kim Eisherz'].seen = NS.DropsToday() - 1
    local max = NS.CRAFTERS_LIMITS.storeMax
    NS.CRAFTERS_LIMITS.storeMax = 1
    NS.Crafters.Prune()
    NS.CRAFTERS_LIMITS.storeMax = max]])
assert(crafter(KIM) == nil and crafter(FRAK) ~= nil)
assert(src(KIM, "d") == nil and src(FRAK, "d") == "bbbb0002")
