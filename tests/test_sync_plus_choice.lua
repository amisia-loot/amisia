--[[clients Vulo_Sturmwind Fraktur Kim_Eisherz]]
-- F-354: the choice "Zählt als +1" through the raid sync: from the keeper to officers and raiders, as an officer's wish to
-- the keeper, and past a keeper of an older version, who does not know it.
local VULO, FRAK, KIM = "Vulo Sturmwind", "Fraktur", "Kim Eisherz"
local function S(name, code)
    local expr = loadstring("return " .. code) ~= nil
    return C(name, "local s = NS.Active(); " .. (expr and "return " or "") .. code)
end
local function plus(name, id) return S(name, ("(NS.FindAward(s, %q) or {}).plus"):format(id)) end
BUS.setRaid({ VULO, FRAK, KIM })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 2 }, { name = KIM, rank = 4 } })
for i, name in ipairs(CLIENTS) do
    C(name, ([[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
        STUB.officer = STUB.player ~= "Kim Eisherz"
        STUB.leader = false
        STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 2, 1, %d
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]]):format(i))
end
BUS.tick(30)
assert(C(VULO, "NS.SyncIsKeeper()") == true)

-- the keeper's award: the choice reaches everyone, the raider too
local a1 = S(VULO, "NS.AddAwardTo(s, { name = 'Kim Eisherz', item = 30000, kind = 'MS', src = 'Ragnaros', t = time(), plus = 'no' }).id")
BUS.tick(8)
assert(plus(FRAK, a1) == "no" and plus(KIM, a1) == "no", "the snapshot carries it")
assert(C(FRAK, "NS.PlusCount('Kim Eisherz')") == 0 and C(KIM, "NS.PlusCount('Kim Eisherz')") == 0)

-- an officer's wish: put on, taken off, undone; an award with a choice of its own
S(FRAK, "NS.EditAward(s, '" .. a1 .. "', { plus = '' })")
BUS.tick(8)
assert(plus(VULO, a1) == nil and plus(KIM, a1) == nil and C(KIM, "NS.PlusCount('Kim Eisherz')") == 1, "back to the rule")
S(FRAK, "NS.EditAward(s, '" .. a1 .. "', { plus = 'no' })")
BUS.tick(8)
assert(plus(VULO, a1) == "no" and C(VULO, "NS.PlusCount('Kim Eisherz')") == 0, "the keeper took it")
C(FRAK, "NS.UndoAward() ~= nil")
BUS.tick(8)
assert(plus(VULO, a1) == nil and plus(FRAK, a1) == nil, "undone at the keeper too")
local a2 = S(FRAK, "NS.AddAwardTo(s, { name = 'Kim Eisherz', item = 30001, kind = 'SR', src = 'Ragnaros', t = time(), plus = 'yes' }).id")
BUS.tick(8)
assert(plus(VULO, a2) == "yes" and plus(KIM, a2) == "yes" and C(KIM, "NS.PlusCount('Kim Eisherz')") == 2)
assert(S(FRAK, "#(s.sync.pending or {})") == 0 and S(FRAK, "#(s.sync.conflicts or {})") == 0)

-- undoing another field names no plus: an older keeper would refuse the whole wish
S(FRAK, "NS.EditAward(s, '" .. a1 .. "', { note = 'x' })")
C(FRAK, "NS.UndoAward() ~= nil")
local f = S(FRAK, "s.sync.pending[#s.sync.pending].op.fields")
assert(f.note == false and f.plus == nil, "the undo leaves plus out")
BUS.tick(8)

-- the checksum is the old one: a client that does not know the field reads the same snapshot
assert(S(VULO, [[local sp, so = NS.SyncBuild(s)
    for _, r in ipairs(sp.a) do r[10] = nil end
    sp.pc = nil
    return NS.SyncHashOf(sp, so) == sp.h and NS.SyncCheck(sp, so, s) == true]]))
assert(S(VULO, [[local sp, so = NS.SyncBuild(s); sp.a[1][10] = 7; return NS.SyncCheck(sp, so, s) == nil]]), "a wrong code is refused")

-- an older keeper sends no choice: the officer's own stays
C(VULO, [[local build = NS.SyncBuild
    NS.SyncBuild = function(s)
        local sp, so = build(s)
        for _, r in ipairs(sp.a) do r[10] = nil end
        sp.pc = nil
        return sp, so
    end]])
S(VULO, "NS.EditAward(s, '" .. a1 .. "', { note = 'neu' })")
BUS.tick(8)
assert(S(FRAK, "NS.FindAward(s, '" .. a1 .. "').note") == "neu", "the snapshot arrived")
assert(plus(FRAK, a2) == "yes", "the choice stays")
print("sync plus choice ok")
