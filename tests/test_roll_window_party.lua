--[[clients Vulo_Sturmwind Kim_Eisherz Anna]]
-- The roll window in a group of five (user 2026-12-16: "Ja, auch in Gruppe"): the group's leader (Vulo Sturmwind,
-- officer) starts a round, it goes to PARTY, the members' windows open and his own too (rollwin.self); Passen reaches
-- him; the end goes to PARTY as well. A member who does not lead the group starts no window for the others.
local VULO, KIM, ANNA = "Vulo Sturmwind", "Kim Eisherz", "Anna"
local LINK = "|cffa335ee|Hitem:32235::::::::70:::::|h[Cursed Vision of Sargeras]|h|r"

local function last(kind, sender)
    local out
    for _, m in ipairs(BUS.sent) do
        if m.kind == kind and (not sender or m.sender == sender) then out = m end
    end
    return out
end
local function shown(name) return C(name, "AmisiaRollWindow ~= nil and AmisiaRollWindow:IsShown()") == true end

BUS.setRaid({ VULO, KIM, ANNA })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 }, { name = ANNA, rank = 4 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.item(32235, "Cursed Vision of Sargeras", 4)
        STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Anna"
        STUB.party = true
        STUB.leader = STUB.player == "Vulo Sturmwind"
        for _, m in ipairs(STUB.roster) do m.leader = m.name == "Vulo Sturmwind" end
        STUB.instance = { name = "Stratholme", type = "party", id = 329 }
        RandomRoll = function() end
        STUB.fire("GUILD_ROSTER_UPDATE")
        STUB.fire("PLAYER_LOGIN")
        STUB.fire("PLAYER_ENTERING_WORLD")
        STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(30)
assert(C(VULO, "IsInRaid()") == false and C(VULO, "NS.HomeGroup()") == true, "a group of five")
assert(C(VULO, "NS.RollRoundChannel()") == "PARTY", "the leader sends to the group")
assert(C(KIM, "NS.RollRoundChannel()") == nil, "an officer who does not lead the group does not")

-- the leader starts a round: the group's windows open, his own too
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(3)
local ws = last("WS", VULO)
assert(ws and ws.chan == "PARTY", "the round goes to the group")
assert(shown(KIM) and shown(ANNA), "the members see the window")
assert(shown(VULO), "the leader sees it too (rollwin.self), to roll himself")

-- Passen from a member reaches the leader
C(ANNA, "AmisiaRollWindow.rows[1].pass:Click()")
BUS.tick(2)
assert(last("WA", ANNA) ~= nil, "Anna's answer went to the leader")

-- the end goes to the group as well
C(VULO, "NS.StopRoll()")
BUS.tick(2)
local we = last("WE", VULO)
assert(we and we.chan == "PARTY", "the end goes to the group")

-- Kim (officer, not the group's leader) starts a round: no window for the others
local before = BUS.count({ kind = "WS", sender = KIM })
C(KIM, ("NS.StartRoll(%q, 20)"):format(LINK))
BUS.tick(2)
assert(BUS.count({ kind = "WS", sender = KIM }) == before, "no round to the group from one who does not lead it")

-- the group becomes a raid while a round runs: its end reaches the members in the raid
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(3)
for _, name in ipairs(CLIENTS) do C(name, [[STUB.party = false; STUB.fire("GROUP_ROSTER_UPDATE")]]) end
C(VULO, "NS.StopRoll()")
BUS.tick(2)
local we2 = last("WE", VULO)
assert(we2 and we2.chan == "RAID", "the end goes to the raid now")

