--[[clients Vulo_Sturmwind Fraktur]]
-- The drop exchange with a sender that holds less than the asker (audit 2026-12-30): it answers with an empty blob at once, so the
-- pull is over in minutes, and its next announcement of the same records asks for nothing. An asker of an older version drops
-- the empty blob as before, a sender of an older version stays silent; real news still come.
local VULO, FRAK = "Vulo Sturmwind", "Fraktur"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 2 } })
BUS.guild = { VULO, FRAK }
for n, me in pairs({ [VULO] = "a0000001", [FRAK] = "b0000002" }) do
    C(n, ([[STUB.instance = { name = "Sturmwind", type = "none", id = 0 }; STUB.combat = false
        AmisiaDB.drops.me = %q; STUB.fire("GUILD_ROSTER_UPDATE")]]):format(me))
end
-- Vulo holds two kills a day and instance, Fraktur one of them
local fill = [[local today, all = NS.DropsToday(), %s
    for day = 0, 27 do for inst = 1, 4 do for k = 1, all and 2 or 1 do
        assert(NS.DropsMerge({ h = ("%%08x"):format(day * 1000 + inst * 10 + k), npc = 500 + inst, inst = 100 + inst, diff = 1,
            day = today - day, o = "a0000001", src = "G", it = { [700 + k] = 1 } }) == "new")
    end end end]]
C(VULO, fill:format("true")); C(FRAK, fill:format("false"))
local function stat(name, f) return C(name, ("NS.DropSyncStats().%s"):format(f)) end
local function pulls(max)
    local from, last
    for t = 5, max, 5 do
        BUS.tick(5)
        if C(VULO, "NS.DropSyncState().pulling ~= nil") then from = from or t; last = t end
    end
    return from and last - from + 5 or 0
end

C(FRAK, "STUB.fire('PLAYER_LOGIN')")
local took = pulls(900)
assert(took > 0 and took <= 300, "the pull without use took " .. took .. " s")
assert(stat(VULO, "new") == 0 and stat(VULO, "bad") == 0 and stat(VULO, "blobs") == stat(VULO, "dr") and stat(VULO, "dr") > 0,
    ("%d answers to %d requests"):format(stat(VULO, "blobs"), stat(VULO, "dr")))
assert(C(VULO, "AmisiaDB.drops.heard") == nil, "nothing received")

-- the same announcement again: nothing is asked
local dq, dr, seen = stat(VULO, "dq"), stat(VULO, "dr"), stat(FRAK, "dv")
C(FRAK, "assert(NS.DropSyncNow())")
assert(pulls(300) == 0 and stat(FRAK, "dv") == seen + 1 and stat(VULO, "dq") == dq and stat(VULO, "dr") == dr, "asked again")

-- one new kill of Fraktur's: asked and got, without the settled days
C(FRAK, [[NS.DropsMerge({ h = "deadbeef", npc = 501, inst = 101, diff = 1, day = NS.DropsToday(), o = "b0000002", src = "G", it = { [900] = 1 } })
    assert(NS.DropSyncNow())]])
pulls(300)
assert(C(VULO, "AmisiaDB.drops.k.deadbeef ~= nil") and stat(VULO, "dq") == dq + 1 and stat(VULO, "dr") == dr + 1,
    ("dq %d dr %d"):format(stat(VULO, "dq") - dq, stat(VULO, "dr") - dr))
assert(C(VULO, "AmisiaDB.drops.heard") ~= nil)

-- a request that waits too long is dropped before the asker stops taking its answer
assert(C(FRAK, "NS.DROPSYNC_LIMITS.serveKeep < NS.DROPSYNC_LIMITS.askKeep"))
