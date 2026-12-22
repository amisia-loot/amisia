--[[clients Vulo_Sturmwind Kim_Eisherz]]
-- F-355: small doors closed. Once the client gives senders with their surname, one without is no member who has one; an SR round's names
-- carry no bars or control characters; packed data that unpack to too much silence their sender for ten minutes.
local VULO, KIM = "Vulo Sturmwind", "Kim Eisherz"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 2 } })
BUS.setRaid({ VULO, KIM })
for _, n in ipairs(CLIENTS) do C(n, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
    STUB.item(61002, "Runenstoff", 1); AmisiaDB.mats[61002] = { name = "Runenstoff", q = 1, first = 2 }
    STUB.instance = { name = "Durotar", type = "none", id = 0 }; STUB.fire("GUILD_ROSTER_UPDATE"); return true]]) end
BUS.tick(1)
local rev = 0
local function need(sender)
    rev = rev + 1
    C(VULO, ("STUB.fire('CHAT_MSG_ADDON', 'Amisia', '1GN\\t' .. (math.floor(STUB.now) + %d) .. '\\t1\\t1\\tX\\t61002:%d:0', 'WHISPER', %q)"):format(rev, rev, sender))
    BUS.tick(1)
    return C(VULO, "local e = NS.BankNeeds().list[61002]; return e and e.min or 0") == rev
end
assert(need("Kim Eisherz"), "the officer")
assert(not need("Kim"), "somebody called Kim is not Kim Eisherz")
assert(C(VULO, "NS.TrustName('Kim') == nil and NS.TrustName('Kim Eisherz') == 'Kim Eisherz'"))
-- packed parts of such a sender are dropped unread
C(VULO, "STUB.fire('CHAT_MSG_ADDON', 'AmisiaD', '1BL\\tSR\\t2026-10-05:1\\t1\\t1\\t2\\tAAAA', 'WHISPER', 'Kim')")
assert(C(VULO, "NS.CommIncoming('Kim', 'SR', '2026-10-05:1')") == false)

local id = math.floor(C(VULO, "STUB.now"))
local function raid(text) C(VULO, ("STUB.fire('CHAT_MSG_ADDON', 'Amisia', %q, 'RAID', 'Kim Eisherz')"):format(text)); BUS.tick(1) end
raid(("1SS\t%d\tbarrow\t2\t-\t-\to\t0123456789abcdef\t1"):format(id))
raid(("1SI\t%d\tr\t70001=|TInterface\\Bild|t"):format(id))
assert(C(VULO, "NS.SRRound.View().items[70001] == nil"), "no picture as a name")
raid(("1SI\t%d\tr\t70001=Kim Eisherz"):format(id))
assert(C(VULO, "NS.SRRound.View().items[70001][1]") == KIM, "a name is one")

-- a small text of 70000 bytes: nothing of it, and nothing packed of its sender for ten minutes
C(KIM, "NS.CommSendBlob('AG', '0000-00-02:7', { x = ('a'):rep(70000) }, 'WHISPER', 'Vulo Sturmwind')")
BUS.tick(10)
local bad = C(VULO, "NS.CommStats().bad")
C(KIM, "NS.CommSendBlob('AG', '0000-00-02:8', { x = ('ab'):rep(150) }, 'WHISPER', 'Vulo Sturmwind')")
BUS.tick(5)
assert(C(VULO, "NS.CommStats().bad") == bad and C(VULO, "NS.CommIncoming('Kim Eisherz', 'AG', '0000-00-02:8')") == false)
assert(C(VULO, "local t = NS.CommPack({ x = ('a'):rep(70000) }); local r, why = NS.CommUnpack(t); return r == nil and why") == "big")
