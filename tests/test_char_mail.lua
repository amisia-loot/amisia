--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
ATTACHMENTS_MAX_SEND, ATTACHMENTS_MAX_RECEIVE = 12, 16
STUB.send = { items = {}, money = 0, cod = 0 }
SendMail = function() end
ReturnInboxItem = function() end
GetSendMailItem = function(i) local x = STUB.send.items[i]; if x then return "Item", x[1], 134, x[2], 1 end end
GetSendMailMoney = function() return STUB.send.money end
GetSendMailCOD = function() return STUB.send.cod end
STUB.inbox = {}
GetInboxNumItems = function() return #STUB.inbox, #STUB.inbox end
GetInboxHeaderInfo = function(i) local m = STUB.inbox[i]; return nil, nil, m.from, "Betreff", m.money or 0, m.cod or 0, m.days or 20, #(m.items or {}) end
GetInboxItem = function(i, a) local x = (STUB.inbox[i].items or {})[a]; if x then return "Item", x[1], 134, x[2], 1, true, x[3] end end
local now = math.floor(time())
AmisiaDB = { chars = { v = 2, list = {
    ["Vulo Lager"] = { at = now, class = "WARRIOR", realm = "Immerwacht", mailAt = now, mail = { { now + 3600, 5, "2589:1" } } },
    ["Vulo Fern"] = { at = now, class = "MAGE", realm = "Zephras Nord" },
} } }
]]
-- Mail to the own characters (F-399, D-306, Gear/CharMail.lua): a sent letter counts for its receiver once the client confirms it, not when it
-- fails, not with cash on delivery, not for anybody else; a returned one; a character only the core knows; the mailbox replaces all.
local C, I = NS.Chars, NS.CharItems
local list = AmisiaDB.chars.list
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(8)
local function send(to, items, money, cod)
    STUB.send = { items = items or {}, money = money or 0, cod = cod or 0 }
    SendMail(to, "Betreff", "")
    STUB.send = { items = {}, money = 0, cod = 0 }   -- the client empties the places
end

send("vulo  lager", { { 14047, 20 }, nil, { 14047, 5 }, { 4306, 1 } }, 700)
assert(#list["Vulo Lager"].mail == 1, "not before the client confirms it")
STUB.fire("MAIL_SEND_SUCCESS")
local m = list["Vulo Lager"].mail
assert(#m == 2 and m[1][3] == "2589:1" and m[2][3] == "14047:25,4306:1" and m[2][2] == 700, m[2] and m[2][3])
assert(math.abs(m[2][1] - (time() + 30 * 86400)) < 5, "thirty days")
local owners, sum = I.Owners(14047)
assert(sum == 25 and owners[1].row.name == "Vulo Lager" and owners[1].mail == 25, "the tooltip counts it at once")
STUB.fire("MAIL_SEND_SUCCESS")
assert(#list["Vulo Lager"].mail == 2, "once")

-- failed, cash on delivery, only words, somebody else, the own character
send("Vulo Lager", { { 4306, 9 } }); STUB.fire("MAIL_FAILED"); STUB.fire("MAIL_SEND_SUCCESS")
send("Vulo Lager", { { 4306, 9 } }, 0, 500); STUB.fire("MAIL_SEND_SUCCESS")
send("Vulo Lager"); STUB.fire("MAIL_SEND_SUCCESS")
send("Vulo", { { 4306, 9 } }); STUB.fire("MAIL_SEND_SUCCESS")
send("Anna Bergmann", { { 4306, 9 } }); STUB.fire("MAIL_SEND_SUCCESS")
send(STUB.player, { { 4306, 9 } }); STUB.fire("MAIL_SEND_SUCCESS")
assert(#list["Vulo Lager"].mail == 2 and list["Anna Bergmann"] == nil and list["Vulo"] == nil)
-- another realm only with its name
send("Vulo Fern", { { 4306, 9 } }); STUB.fire("MAIL_SEND_SUCCESS")
assert(list["Vulo Fern"].mail == nil, "another realm is out of reach")
send("Vulo Fern-ZephrasNord", { { 4306, 9 } }); STUB.fire("MAIL_SEND_SUCCESS")
assert(#list["Vulo Fern"].mail == 1)

-- typed small, with an umlaut
AmisiaDB.account.chars["Ödo Äsch"] = { at = 5, class = "MAGE", level = 3 }
NS.GuildCharsReadOwn()
send("ödo äsch", {}, 4); STUB.fire("MAIL_SEND_SUCCESS")
assert(list["Ödo Äsch"] and list["Ödo Äsch"].mail[1][2] == 4)

-- a character only the core knows gets an entry with the letter alone
AmisiaDB.account.chars["Nur Kern"] = { at = 5, class = "MAGE", level = 33 }
NS.GuildCharsReadOwn()
send("Nur Kern", {}, 9); STUB.fire("MAIL_SEND_SUCCESS")
assert(list["Nur Kern"].mail[1][2] == 9 and list["Nur Kern"].bags == nil and C.Find("Nur Kern").class == "MAGE")

-- returned to an own character: its items, a currency is none; to somebody else nothing
STUB.inbox = { { from = "Vulo Lager", money = 3, items = { { 12360, 2 }, { 0, 5, 1 } } }, { from = "Anna Bergmann", money = 3 }, {} }
ReturnInboxItem(1); STUB.fire("MAIL_FAILED"); STUB.fire("MAIL_SUCCESS")
assert(#list["Vulo Lager"].mail == 2, "failed")
for i = 1, 3 do ReturnInboxItem(i); STUB.fire("MAIL_SUCCESS"); STUB.fire("MAIL_SUCCESS") end
m = list["Vulo Lager"].mail
assert(#m == 3 and m[3][3] == "12360:2" and m[3][2] == 3, m[3] and m[3][3])

-- a secret answer enters nothing wrong
STUB.secret[4242] = true
send("Vulo Lager", { { 4242, 1 } }); STUB.fire("MAIL_SEND_SUCCESS")
assert(#list["Vulo Lager"].mail == 3)

-- at most fifty letters, the first to expire stay
for i = 1, 60 do C.AddMail("Vulo Lager", { time() + 86400 + i, i, "" }) end
send("Vulo Lager", { { 7076, 4 } }); STUB.fire("MAIL_SEND_SUCCESS")
assert(select(2, I.Owners(7076)) == 4, "the new letter counts also in a full list")
assert(#list["Vulo Lager"].mail == C.LIM.mails and list["Vulo Lager"].mailMore == true)
assert(C.AddMail("Gibtes Nicht", { 1, 1, "" }) == false and C.AddMail(STUB.player, { 1, 1, "" }) == false)
print("char mail ok")
