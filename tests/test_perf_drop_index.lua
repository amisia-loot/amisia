--[[clients Vulo_Sturmwind Fraktur]]
-- The index of the drop records (DropSync.lua, D-246): worked out a few records per frame after the login, the same as
-- the one built at once; after a change only the checksums of the buckets that differ are worked out again; a change
-- while it is being worked out is not lost; the oldest records go in the order of day, then id.
local VULO, FRAK = "Vulo Sturmwind", "Fraktur"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 2 } })
BUS.guild = { VULO, FRAK }
for _, name in ipairs({ VULO, FRAK }) do
    C(name, [[STUB.instance = { name = "Sturmwind", type = "none", id = 0 }
        STUB.combat = false
        AmisiaDB.drops.me = "a0000001"
        STUB.fire("GUILD_ROSTER_UPDATE")
        local today, list = NS.DropsToday(), {}
        for i = 1, 600 do
            list[i] = { h = ("%08x"):format(i * 7919), npc = 7795 + i % 5, inst = 200 + i % 7, diff = 1, day = today - i % 27, o = "a0000001",
                src = "G", it = { [2000 + i] = 1, [3000 + i % 9] = 2 } }
        end
        local _, n = NS.DropsMergeAll(list)
        assert(n.new == 600)
        -- the checksums worked out, in all and since the last frame
        SUMS, MOST, FRAME = 0, 0, 0
        local sum = NS.Checksum
        NS.Checksum = function(s) SUMS, FRAME = SUMS + 1, FRAME + 1 return sum(s) end
        -- the test clock runs timers of 0 s within one tick: every one of them is a frame
        local after = C_Timer.After
        C_Timer.After = function(s, fn)
            after(s, s > 0 and fn or function() FRAME = 0 fn() MOST = math.max(MOST, FRAME) end)
        end]])
end
local function checks(name) return C(name, "SUMS") end

-- Vulo's index is prepared by its login, a few per frame; Fraktur's is built at once when it is needed
C(VULO, "STUB.fire('PLAYER_LOGIN')")
C(VULO, "SUMS = 0")
BUS.tick(24)
assert(checks(VULO) >= 600, "prepared long before the first announcement: " .. checks(VULO))
local most = C(VULO, "MOST")
assert(most > 0 and most <= 45, "a few per frame: " .. most)
local before = checks(VULO)
C(VULO, "NS.DropSyncMembers()")
assert(checks(VULO) == before, "nothing left to work out")
assert(checks(FRAK) == 0)

local function announced(name)
    for _, m in ipairs(BUS.sent) do if m.sender == name and m.kind == "DV" then return m.text end end
end
C(FRAK, "STUB.fire('PLAYER_LOGIN'); NS.DropSyncMembers()")
assert(checks(FRAK) >= 600, "built at once")
BUS.tick(200)
assert(announced(VULO) and announced(VULO) == announced(FRAK), "the same checksums either way")
assert(C(VULO, "NS.DropSyncStats().dq") == 0 and C(FRAK, "NS.DropSyncStats().dq") == 0, "the same records: nobody asks")

-- one changed record: its own checksum, its bucket's and its week's
C(VULO, [[local id, r = next(AmisiaDB.drops.k)
    ID = id
    SUMS = 0
    assert(NS.DropsMerge({ h = id, npc = r.npc, inst = r.inst, diff = 1, day = r.day, o = r.o, src = "G", it = { [9999] = 1 } }) == "merged")
    NS.DropSyncMembers()]])
assert(checks(VULO) == 3, "only what differs: " .. checks(VULO))
-- and what the others are told has changed: Fraktur asks for it and gets it
local id = C(VULO, "ID")
C(VULO, "STUB.fire('PLAYER_LOGIN')")
assert(not C(FRAK, ("AmisiaDB.drops.k[%q].it[9999]"):format(id)))
C(VULO, "assert(NS.DropsMerge({ h = 'ffffffff', npc = 7795, inst = 209, diff = 1, day = NS.DropsToday(), o = 'a0000001', src = 'G', it = {} }) == 'new')")
C(VULO, "NS.DropSyncNow()")
BUS.tick(400)
assert(C(FRAK, ("AmisiaDB.drops.k[%q].it[9999]"):format(id)) == 1, "the change arrived")
assert(C(FRAK, "AmisiaDB.drops.k.ffffffff ~= nil"), "and the new kill")
print("drop index ok")
