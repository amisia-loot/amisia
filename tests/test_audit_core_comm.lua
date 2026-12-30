-- The message layer after the audit of 2026-12-30: a whisper dropped because its target went offline tells its sender (opts.lost); the
-- lockdown mark goes with the last waiting message; what a sender's own allowance lets out in a minute is within the receiver's limit.
STUB.guild = { { name = "Vuloo", rank = 1 }, { name = "Fraktur", rank = 1 }, { name = "Kim Eisherz", rank = 4 } }
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Kim Eisherz", class = "WARRIOR" } }
_G.ERR_FRIEND_OFFLINE_S = "%s ist jetzt offline."
STUB.fire("PLAYER_ENTERING_WORLD")
STUB.tick(200)

-- the target goes offline: every whisper either went or says it was lost, once; one sent from lost is taken
local sent, lost, again = 0, 0, 0
for i = 1, 20 do
    NS.CommSend("SI", { "1", "a", i .. "=Kim" }, "WHISPER", "Kim Eisherz", { ttl = 120, sent = function() sent = sent + 1 end, lost = function()
        lost = lost + 1
        if NS.CommSend("SI", { "1", "a", "99=Kim" }, "RAID", nil, { ttl = 120, sent = function() again = again + 1 end }) == nil then error("raid") end
    end })
end
STUB.fire("CHAT_MSG_SYSTEM", "Kim Eisherz ist jetzt offline.")
assert(sent > 0 and lost > 0 and sent + lost == 20, ("sent %d, lost %d"):format(sent, lost))
STUB.tick(60)
assert(sent + lost == 20 and again == lost, ("later: sent %d, lost %d, again %d"):format(sent, lost, again))

-- a message that expired in a lockdown: the end of the lockdown counts, also without the client's event
STUB.tick(200)
STUB.chatLock = true
NS.CommSend("HI", { "2.1.0" }, "RAID", nil, { ttl = 5 })
STUB.tick(10)
assert(NS.CommQueueSize() == 0 and NS.CommHeld() == true, "locked")
STUB.chatLock = false
assert(NS.CommHeld() == false, "the lockdown is over")

-- both lanes full for a minute: the receiver takes all of it
STUB.tick(400)
STUB.addon = {}
for b = 1, 9 do
    local junk = {}
    for i = 1, 60 do junk[i] = tostring(100000000 + b * 1000 + i) end
    assert(NS.CommSendBlob("SP", ("2026-10-0%d:409"):format(b), junk, "RAID", nil, { ttl = 600 }))
end
for _ = 1, 80 do assert(NS.CommSend("SI", { "1", "a", ("x"):rep(232) }, "RAID", nil, { ttl = 600 })) end
local limited, fed, bytes = NS.CommStats().limited, 0, 0
for _ = 1, 60 do
    STUB.tick(1)
    while fed < #STUB.addon do
        fed = fed + 1
        local m = STUB.addon[fed]
        bytes = bytes + #m.text
        STUB.fire("CHAT_MSG_ADDON", m.prefix, m.text, "RAID", "Fraktur", "", 0, 0, "", 0)
    end
end
assert(bytes > 25000, "a heavy minute: " .. bytes)
assert(NS.CommStats().limited == limited, "nothing refused")
print("audit core comm ok")
