-- Awards in the session model, the A export line and the announcement channel.
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = NS.Active()
local link = STUB.item(32235, "Cursed Vision of Sargeras", 4)
assert(NS.ItemID(link) == 32235)
assert(NS.ItemID("item:32235") == 32235 and NS.ItemID(nil) == nil)
local a = NS.AddAward("Fraktur", 32235, "MS", "Illidan Stormrage")
assert(a and s.awards[1] == a and a.kind == "MS" and a.src == "Illidan Stormrage")
assert(s.members.Fraktur, "award recipient counted as present")
assert(NS.RemoveLastAward() == a and #s.awards == 0)
assert(NS.AddAward("Fraktur", 32235, "MS", "?") and s.awards[1].src == "?")
assert(NS.AddAward("Fraktur", "32235", "bogus") and s.awards[2].kind == "-" and s.awards[2].item == 32235)
assert(#s.awards == 2)
-- a name outside the group gets the award but no attendance
assert(NS.AddAward("Frakturr", 32235, "MS", "?"))
assert(not s.members.Frakturr, "typo does not invent a raider")
assert(STUB.messages[#STUB.messages]:find("nicht in der Gruppe", 1, true))
NS.RemoveLastAward()
-- no session: refused
NS.SetEnabled(false)
local ok, why = NS.AddAward("Fraktur", 32235, "-", "?")
assert(ok == nil and why, "refused without session")
NS.SetEnabled(true)
-- announce channel
NS.Announce("hi"); assert(STUB.chat[1].chan == "RAID_WARNING")
STUB.leader = false; NS.Announce("hi"); assert(STUB.chat[2].chan == "RAID")
-- Forever: C_ChatInfo.SendChatMessage wins over the deprecated global
local viaInfo = {}
C_ChatInfo = { SendChatMessage = function(text, chan) viaInfo[#viaInfo + 1] = { text = text, chan = chan } end }
NS.Announce("forever"); C_ChatInfo = nil
assert(#viaInfo == 1 and viaInfo[1].text == "forever" and viaInfo[1].chan == "RAID")
assert(#STUB.chat == 2, "global not used when C_ChatInfo has it")
STUB.roster = {}; NS.Announce("hi"); assert(#STUB.chat == 2, "no announce when alone")
-- extra event handlers registered by modules
local got
NS.OnEvent("CHAT_MSG_SYSTEM", function(text) got = text end)
STUB.fire("CHAT_MSG_SYSTEM", "hello")
assert(got == "hello", "module handler called")
-- exported matcher builder handles %d
local m = NS.BuildMatcher("%s rolls %d (%d-%d)")
local r = m("Fraktur rolls 57 (1-100)")
assert(r and r[1] == "Fraktur" and r[2] == "57" and r[4] == "100")
