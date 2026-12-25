--[[clients Vulo_Zweit Lia_Weide]]
-- F-355, D-258: the data of a guild stay in it. Vulo's account has its main (Vulo Sturmwind, 60) in the guild "Amisia"; the alt Vulo Zweit
-- is an officer of the guild "Andere", where Lia plays. The alt finds none of the main guild's bank, needs, rules, prio, points or call, tells
-- "Andere" none of them and only its own raid IDs; "Andere" cannot overwrite them; back on the main everything is there again.
local ALT, LIA = "Vulo Zweit", "Lia Weide"
BUS.setGuild({ { name = ALT, rank = 1 }, { name = LIA, rank = 2 } })
for _, n in ipairs(CLIENTS) do C(n, [[STUB.guildName = "Andere"; _G.GetGuildInfo = function() return STUB.guildName end
    STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }
    STUB.item(61001, "Feuerkern", 3); AmisiaDB.mats[61001] = { name = "Feuerkern", q = 3, first = 1 }; NS.RebuildMats()
    return true]]) end
-- a file from before F-355, as the main left it
C(ALT, [[local t = STUB.now
    AmisiaDB.guildData = nil
    AmisiaDB.account = { v = 1, chars = { ["Vulo Sturmwind"] = { class = "MAGE", level = 60, guild = "Amisia", at = t } } }
    AmisiaDB.raidcheck.own["Vulo Sturmwind"] = { at = t - 100, c = "MAGE", l = 60, ids = { { m = 409, d = 9, r = t + 90000, k = 4, t = 10 } } }
    AmisiaDB.raidcheck.own["Vulo Zweit"] = { at = t - 50, c = "PRIEST", l = 20, ids = {} }
    AmisiaDB.bankNeeds = { rev = t - 500, by = "Vulo Sturmwind", list = { [61001] = { min = 40, target = 80 } } }
    NS.BankNeedsLoaded(AmisiaDB)
    AmisiaDB.bank = { at = t - 600, counts = { [61001] = 12 }, tabs = 1, filled = 1, total = 1, by = "Vulo Sturmwind", guild = "Amisia" }
    AmisiaDB.bankLog.list[1] = { k = 1, y = "deposit", n = "Bob Eisherz", i = 61001, c = 5, a = 0, b = 0, lo = t - 4000, hi = t - 3000, s = t - 2900 }
    assert(NS.AddLootRule({ k = "q", q = 3, to = "de" })); local lr = NS.LootRules(); lr.sent = lr.rev
    AmisiaDB.prio = { edits = { [61001] = { at = t, note = "geheim", prio = {} } } }
    AmisiaDB.points = { adj = {}, base = { dkp = { asOf = 1, list = {} } } }
    AmisiaDB.sessions = { { id = "a", start = t - 10, guild = "Amisia" }, { id = "b", start = t - 10, guild = "Andere" }, { id = "c", start = t - 10 } }
    return true]])

-- the client does not name the guild yet: nothing of a guild goes out or is taken
C(ALT, "STUB.guildName = nil; STUB.fire('GUILD_ROSTER_UPDATE')")
assert(C(ALT, "NS.GuildDataReady()") == false and C(ALT, "AmisiaDB.bank.guild") == "Amisia")
assert(not C(ALT, "return (NS.CommSend('GN', { '5', '1', '1', 'X', '61001:9:0' }, 'GUILD'))"), "held until the guild is known")
C(ALT, "STUB.guildName = 'Andere'")
for _, n in ipairs(CLIENTS) do C(n, "STUB.fire('GUILD_ROSTER_UPDATE'); STUB.fire('PLAYER_LOGIN')") end

-- the alt has an empty table of its own; the main guild's is parked whole
assert(C(ALT, "AmisiaDB.guildData.cur") == "Andere")
assert(C(ALT, "AmisiaDB.bank == nil and next(NS.BankNeeds().list) == nil and #NS.BankLog().list == 0 and #NS.LootRules().list == 0"))
assert(C(ALT, "AmisiaDB.prio == nil and AmisiaDB.points == nil"))
assert(C(ALT, "local d = AmisiaDB.guildData.parked.Amisia.data; return d.bank.counts[61001] == 12 and d.bankNeeds.list[61001].min == 40 and #d.lootRules.list == 1 and d.prio.edits[61001].note == 'geheim' and d.points.base.dkp.asOf == 1"))
-- raids of the other guild do not count here, those from before F-355 do
assert(C(ALT, "NS.OtherGuildRaid(AmisiaDB.sessions[1]) and not NS.OtherGuildRaid(AmisiaDB.sessions[2]) and not NS.OtherGuildRaid(AmisiaDB.sessions[3])"))

-- the login's questions and answers of seven minutes: Lia hears nothing of the guild "Amisia"
BUS.tick(420)
for _, m in ipairs(BUS.sent) do
    if m.sender == ALT then
        assert(not m.text:find("Vulo Sturmwind", 1, true) and not m.text:find("Vulo_Sturmwind", 1, true), "the main is not told: " .. m.text)
        assert(m.kind ~= "GN" and m.kind ~= "MR" and m.kind ~= "BE" and m.kind ~= "BC", "no data of the main guild: " .. m.text)
    end
end
assert(BUS.count({ kind = "IV", sender = ALT }) >= 1, "its own raid IDs still go")
assert(C(LIA, "next(NS.BankNeeds().list) == nil"))

-- "Andere" sets needs: they reach the alt, not the parked ones
C(LIA, "assert(NS.SetBankNeed(61001, 7, 9))")
BUS.tick(10)
assert(C(ALT, "NS.BankNeeds().list[61001].min") == 7, "the alt's guild works as before")
assert(C(ALT, "AmisiaDB.guildData.parked.Amisia.data.bankNeeds.list[61001].min") == 40, "the main guild's needs stay")

-- a character without a guild changes nothing; the main gets its guild's data back, the alt's are parked
C(ALT, "STUB.inGuild = false; STUB.fire('PLAYER_GUILD_UPDATE')")
assert(C(ALT, "NS.GuildDataReady()") == false and C(ALT, "NS.BankNeeds().list[61001].min") == 7)
C(ALT, "STUB.inGuild = nil; STUB.guildName = 'Amisia'; STUB.fire('PLAYER_GUILD_UPDATE')")
assert(C(ALT, "NS.BankNeeds().list[61001].min == 40 and AmisiaDB.bank.counts[61001] == 12 and NS.BankLog().list[1].n == 'Bob Eisherz' and #NS.LootRules().list == 1"))
assert(C(ALT, "AmisiaDB.prio.edits[61001].note == 'geheim' and AmisiaDB.points.base.dkp.asOf == 1 and AmisiaDB.guildData.parked.Amisia == nil"))
assert(C(ALT, "AmisiaDB.guildData.parked.Andere.data.bankNeeds.list[61001].min") == 7)
-- five other guilds at most, none for longer than 180 days
C(ALT, [[local p = AmisiaDB.guildData.parked
    for i = 1, 8 do p["G" .. string.char(64 + i)] = { at = time() - i, data = { bank = {} } } end
    p.Alt = { at = time() - 200 * 86400, data = { bank = {} } }
    STUB.guildName = "Neu"; STUB.fire("PLAYER_GUILD_UPDATE")]])
assert(C(ALT, "NS.Count(AmisiaDB.guildData.parked)") == 5 and C(ALT, "AmisiaDB.guildData.parked.Alt == nil and AmisiaDB.guildData.parked.Amisia ~= nil"))
