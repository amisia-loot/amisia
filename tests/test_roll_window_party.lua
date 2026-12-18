--[[clients Vulo_Sturmwind Kim_Eisherz Anna]]
-- The roll window in a group of five (user 2026-12-16: "Ja, auch in Gruppe"): the group's leader (Vulo Sturmwind,
-- officer) starts a round, it goes to PARTY, the members' windows open and his own too (rollwin.self); Passen reaches
-- him; the end goes to PARTY as well. The group's leader, its master looter or an officer is enough (F-326, user
-- 2026-12-18); a round of anybody else opens only his own window.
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
assert(C(KIM, "NS.RollRoundChannel()") == "PARTY", "so does an officer who does not lead it")
assert(C(ANNA, "NS.RollRoundChannel()") == nil, "a raider does not")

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

BUS.tick(10)
-- what the group shows of a round of who: its windows, closed again afterwards
local function round(who, why)
    for _, n in ipairs(CLIENTS) do assert(not shown(n), why .. ": closed before for " .. n) end
    assert(C(who, ("return NS.StartRoll(%q, 20) == true"):format(LINK)), why)
    BUS.tick(3)
    local out = { [VULO] = shown(VULO), [KIM] = shown(KIM), [ANNA] = shown(ANNA) }
    C(who, "NS.StopRoll()")
    BUS.tick(12)
    return out
end
-- Kim (officer, not the group's leader)
local w = round(KIM, "an officer")
assert(w[VULO] and w[KIM] and w[ANNA], "an officer's round opens every window")

-- the leader has no officer rank and one member is not in the guild (a group with strangers)
BUS.setGuild({ { name = VULO, rank = 4 }, { name = KIM, rank = 1 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[if STUB.player == "Anna" then STUB.inGuild = false end
        STUB.officer = STUB.player == "Kim Eisherz"
        NS.MayOfficerView = function() return STUB.player ~= "Anna" or STUB.mayView == true end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_GUILD_UPDATE")]])
end
BUS.tick(15)
assert(C(VULO, "NS.SelfIsOfficer()") == false, "no officer rank")
w = round(VULO, "a leader without a rank")
assert(w[VULO] and w[KIM] and w[ANNA], "the leader's round opens every window, also outside the guild")
-- Anna (outside the guild) answers him
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(3)
C(ANNA, "AmisiaRollWindow.rows[1].pass:Click()")
BUS.tick(3)
assert(C(VULO, "NS.CurrentRoll().passed['Anna']") == true, "her Passen counts")
C(VULO, "NS.StopRoll()")
BUS.tick(12)

-- Anna neither leads, loots nor has a rank: her own window opens, the others' stay shut, one line says why
C(ANNA, "STUB.mayView = true; STUB.printed = {}")
local before = BUS.count({ kind = "WS", sender = ANNA })
w = round(ANNA, "neither of them")
assert(w[ANNA] and not w[VULO] and not w[KIM], "only her own window")
assert(BUS.count({ kind = "WS", sender = ANNA }) == before, "nothing sent")
-- a changed client that sends it all the same opens nothing
C(ANNA, [[NS.CommSend("WS", { "abcd", "item:32235", "20", "R", "-", "-", "-", "-", "-" }, "PARTY")]])
BUS.tick(3)
assert(not shown(VULO) and not shown(KIM), "a round of hers is not taken")

-- as the group's master looter she opens every window (the party unit of each client: 0 is the player)
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.lootMethod = 2
        STUB.mlPartyID = STUB.player == "Anna" and 0 or nil
        for i = 1, 4 do if UnitName("party" .. i) == "Anna" then STUB.mlPartyID = i end end]])
    assert(C(name, "NS.MasterLooterNow()") == ANNA, name .. " knows the group's master looter")
end
w = round(ANNA, "the master looter")
assert(w[VULO] and w[KIM] and w[ANNA], "the master looter's round opens every window")
for _, name in ipairs(CLIENTS) do C(name, "STUB.lootMethod, STUB.mlPartyID = nil, nil") end
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 }, { name = ANNA, rank = 4 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.inGuild = nil; STUB.officer = STUB.player ~= "Anna"
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_GUILD_UPDATE")]])
end
BUS.tick(15)

-- the group becomes a raid while a round runs: its end reaches the members in the raid
assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
BUS.tick(3)
for _, name in ipairs(CLIENTS) do C(name, [[STUB.party = false; STUB.fire("GROUP_ROSTER_UPDATE")]]) end
C(VULO, "NS.StopRoll()")
BUS.tick(2)
local we2 = last("WE", VULO)
assert(we2 and we2.chan == "RAID", "the end goes to the raid now")

