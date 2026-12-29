--[[preload
-- the client of a played character, as Forever has it (STUB.me, changed by the test)
STUB.me = { money = 12345, rested = 15000, resting = true, zone = "Sturmwind", home = "Goldhain", guid = "Player-1-00000001", dur = {}, inbox = {}, total = nil }
GetMoney = function() return STUB.me.money end
GetXPExhaustion = function() return STUB.me.rested end
GetBindLocation = function() return STUB.me.home end
IsResting = function() return STUB.me.resting end
GetRealZoneText = function() return STUB.me.zone end
UnitGUID = function() return STUB.me.guid end
GetRealmName = function() return "Immerwacht" end
UnitRace = function() return "Mensch", "Human" end
GetInventoryItemDurability = function(slot) local d = STUB.me.dur[slot]; if d then return d[1], d[2] end end
ATTACHMENTS_MAX_RECEIVE = 16
GetInboxNumItems = function() return #STUB.me.inbox, STUB.me.total or #STUB.me.inbox end
GetInboxHeaderInfo = function(i)
    local m = STUB.me.inbox[i]
    return nil, nil, "Wer", "Betreff", m.money or 0, m.cod or 0, m.days, #(m.items or {}) > 0
end
GetInboxItem = function(i, a)
    local x = (STUB.me.inbox[i].items or {})[a]
    if x then return "Item", x[1], 134, x[2], 1, true end
end
STUB.level, STUB.xp = 43, { 2500, 10000 }
STUB.bags = { [0] = { 2589, 2589, 6948 }, [1] = { 4306 } }
STUB.bagInfo = { [0] = { { count = 20 }, { count = 5 } } }
STUB.worn = { [1] = "|cffffffff|Hitem:1001::::|h[Helm]|h|r", [16] = "|cffffffff|Hitem:1002::::|h[Schwert]|h|r" }
AmisiaDB = { chars = { v = 7, list = {
    ["Vulo Lager"] = { at = 1000, class = "ROGUE", level = 1, money = 500000, bank = "2589:40,bad,0:3", free = -4,
        mail = { { 1, 5, "2589:1" }, "x" }, zone = "Orgri|cmmar", resting = 1, faction = "X", guid = "nix" },
    ["bad|name"] = { at = 1 }, ["Ohne Zeit"] = {} }, gone = { ["x|y"] = 1, ["Alt Weg"] = 900 } } }
]]
-- The collector of the own characters (F-292, D-219, Gear/Chars.lua): what it reads and when, secret values, combat,
-- bags that are not loaded, another character under the same name, the bank, the mail (expiry, cash on delivery), caps,
-- the saved table's check, the rest's estimate, hide and forget, the login's line.
local C = NS.Chars
local ME = STUB.player
local function e() return AmisiaDB.chars.list[ME] end
local function settle() STUB.tick(6) end

-- the saved table is checked at the load
local lager = AmisiaDB.chars.list["Vulo Lager"]
assert(AmisiaDB.chars.v == 2 and lager.bank == "2589:40" and lager.free == nil and lager.money == 500000, tostring(lager.bank))
assert(#lager.mail == 0 and lager.zone == nil and lager.resting == nil and lager.faction == nil and lager.guid == nil)
assert(AmisiaDB.chars.list["bad|name"] == nil and AmisiaDB.chars.list["Ohne Zeit"] == nil, "broken entries go")
assert(AmisiaDB.chars.gone["x|y"] == nil and AmisiaDB.chars.gone["Alt Weg"] == 900)

-- the login: everything after the delay, not at once
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(2)
assert(e() == nil, "gathered, not read at once")
settle()
assert(e().money == 12345 and e().level == 43 and e().xp == 2500 and e().xpMax == 10000 and e().rested == 15000, "gold, level, XP, rest")
assert(e().resting == true and e().zone == "Sturmwind" and e().home == "Goldhain" and e().realm == "Immerwacht" and e().faction == "A" and e().race == "Human")
assert(e().guid == "Player-1-00000001" and e().class == STUB.class)
assert(e().bags == "2589:25,6948:1,4306:1", "counts per item added up: " .. tostring(e().bags))
assert(e().slots == 4 and e().free == 2, "places: " .. e().slots .. ", free " .. e().free)
assert(e().worn == "1001:1,1002:1" and e().dur == nil, "worn gear, no durability known")

-- durability: the lowest and the average
STUB.me.dur = { [1] = { 10, 40 }, [16] = { 60, 60 } }
STUB.fire("UPDATE_INVENTORY_DURABILITY"); settle()
assert(e().dur == 25 and e().durAvg == 70, e().dur .. " " .. e().durAvg)

-- several changes: one reading after the first one's delay
local reads = 0
local real = GetXPExhaustion
GetXPExhaustion = function() reads = reads + 1; return real() end
for i = 1, 20 do STUB.me.money = 20000 + i; STUB.fire("PLAYER_MONEY") end
settle()
assert(reads == 1 and e().money == 20020, "gathered: " .. reads)
GetXPExhaustion = real

-- in combat nothing is read; after it once
STUB.combat = true
STUB.me.money = 30000
STUB.fire("PLAYER_MONEY"); settle()
assert(e().money == 20020, "not in combat")
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED"); settle()
assert(e().money == 30000, "after the fight")

-- a secret value leaves the old one, the rest is read
STUB.me.money, STUB.me.zone = 31337.5, "Geheim"
STUB.secret[31337.5], STUB.secret["Geheim"] = true, true
STUB.xp = { 2600, 10000 }
STUB.fire("PLAYER_MONEY"); settle()
assert(e().money == 30000 and e().zone == "Sturmwind" and e().xp == 2600, "secret values are skipped")
STUB.me.money, STUB.me.zone = 30000, "Sturmwind"
-- a function that fails, or is not there
local keep = GetXPExhaustion
GetXPExhaustion = function() error("kaputt") end
STUB.fire("UPDATE_EXHAUSTION"); settle()
assert(e().rested == 15000, "an error leaves the old rest")
GetXPExhaustion = function() return nil end
STUB.fire("UPDATE_EXHAUSTION"); settle()
assert(e().rested == 0, "nothing: not rested")
GetXPExhaustion = keep

-- bags that are not loaded yet (no places, or fewer items named than the client counts) overwrite nothing
local bags = STUB.bags
STUB.bags = {}
STUB.fire("BAG_UPDATE_DELAYED"); STUB.tick(30)
assert(e().bags == "2589:25,6948:1,4306:1" and e().free == 2, "empty bags at the login keep the old ones")
STUB.bags = { [0] = { 2589, false, false, false } }
STUB.freeSlots = { [0] = 0 }
STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().bags == "2589:25,6948:1,4306:1", "half loaded bags too")
STUB.bags = { [0] = { 2589, 2589, 2589, 2589 } }
STUB.bagInfo[0] = {}
STUB.tick(6)
assert(e().bags == "2589:4" and e().free == 0, "asked again on its own once they are there: " .. e().bags)
STUB.bags, STUB.freeSlots, STUB.bagInfo[0] = bags, nil, { { count = 20 }, { count = 5 } }
STUB.fire("BAG_UPDATE_DELAYED"); settle()

-- the bank: only while it is open, by both families of events; closed and empty says nothing
STUB.bankTabs = { 6, 7 }
STUB.bags[6], STUB.bags[7] = { 2589, 14047 }, { 14047 }
STUB.bagInfo[6] = { [1] = { count = 15 } }
STUB.fire("BAG_UPDATE_DELAYED"); settle()
assert(e().bank == nil and C.ReadBank() == false, "closed: not read")
STUB.fire("BANKFRAME_OPENED"); STUB.tick(1)
assert(e().bank == "2589:15,14047:2" and e().bankAt ~= nil and e().bankSlots == 3 and e().bankFree == 2, tostring(e().bank) .. " " .. tostring(e().bankFree) .. "/" .. tostring(e().bankSlots))
STUB.bags[7] = {}
STUB.bags[6] = {}
STUB.fire("BANKFRAME_CLOSED"); settle()
assert(e().bank == "2589:15,14047:2", "a bank already gone at the close keeps the last reading")
Enum.PlayerInteractionType = Enum.PlayerInteractionType or {}
Enum.PlayerInteractionType.Banker = Enum.PlayerInteractionType.Banker or 8
STUB.bags[6] = { 14047 }
STUB.bagInfo[6] = {}
STUB.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.Banker); STUB.tick(1)
assert(e().bank == "14047:1", "the interaction manager's banker: " .. e().bank)
STUB.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", Enum.PlayerInteractionType.Banker)
STUB.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 99)
assert(C.ReadBank() == false, "another window is no bank")

-- the mail: content only, cash on delivery is not owned, days left as an epoch, the first to expire first
STUB.me.inbox = {
    { days = 29.5, money = 700 },
    { days = 2, items = { { 2589, 20 }, { 2589, 5 }, { 4306, 1 } } },
    { days = 10, cod = 5000, items = { { 12345, 1 } } },
    { days = 5 },
    { days = -1, money = 3 },
}
STUB.fire("MAIL_SHOW"); STUB.tick(2)
assert(e().mail == nil, "nothing before the mailbox answers")
STUB.fire("MAIL_INBOX_UPDATE"); STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
local now = math.floor(time())
local m = e().mail
assert(#m == 2 and m[1][3] == "2589:25,4306:1" and m[1][2] == 0 and m[2][2] == 700, "two letters with content")
assert(math.abs(m[1][1] - (now + 2 * 86400)) <= 2 and not e().mailMore, "the day it expires")
-- taken out and closed at once: the last answer is read
STUB.me.inbox, STUB.me.total = { { days = 3, money = 1 } }, 80
STUB.fire("MAIL_INBOX_UPDATE"); STUB.fire("MAIL_CLOSED")
assert(#e().mail == 1 and e().mailMore == true, "the last answer at the close, more than the mailbox shows")
STUB.me.inbox = {}
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
assert(#e().mail == 1, "a closed mailbox is not read")
-- a secret header: the old letters stay
STUB.me.inbox = { { days = 4.25, money = 9 } }
STUB.secret[4.25] = true
STUB.fire("MAIL_SHOW"); STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
assert(#e().mail == 1 and e().mail[1][2] == 1, "secret: kept")
STUB.secret[4.25] = nil
-- at most 50 letters
STUB.me.inbox, STUB.me.total = {}, nil
for i = 1, 70 do STUB.me.inbox[i] = { days = 20, money = i } end
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1)
assert(#e().mail == 50 and e().mailMore, "the cap")
STUB.me.inbox = { { days = 2, items = { { 2589, 3 } } } }
STUB.fire("MAIL_INBOX_UPDATE"); STUB.tick(1); STUB.fire("MAIL_CLOSED")
-- expired letters count no more
local t = time()
assert(#C.Mail(e(), t) == 1 and #C.Mail(e(), t + 3 * 86400) == 0 and C.MailSoon(e(), t) == 1)

-- the logout: the client answers for a character that is gone (0 gold, the login's level, not resting): the last state stays (D-306)
STUB.me.money = 777
STUB.fire("PLAYER_MONEY")
assert(e().money == 777, "gold at once")
local was = { level = STUB.level, xp = STUB.xp, max = e().level }
STUB.me.money, STUB.me.resting, STUB.level, STUB.xp = 0, false, 40, { 0, 0 }
STUB.bags[1] = { 4306, 4306 }
STUB.fire("PLAYER_LOGOUT")
assert(e().money == 777 and e().resting == true and e().level == was.max and e().xp == 2600, "gold, level, inn as before")
assert(e().bags:find("4306:2", 1, true), "the bags once more")
STUB.me.money, STUB.me.resting, STUB.level, STUB.xp = 777, true, was.level, was.xp

-- a new home
STUB.me.home = "Dunkelhain"
STUB.fire("HEARTHSTONE_BOUND")
assert(e().home == "Dunkelhain")

-- the highest level has no experience and no rest
STUB.level = 60
STUB.fire("PLAYER_LEVEL_UP", 60); settle()
assert(e().level == 60 and e().xp == nil and e().rested == nil and C.Rested(ME, e()) == nil)

-- the rest of another character, estimated: 5 % per 8 hours in an inn, a quarter outside, 150 % at most
local at = math.floor(time())
local alt = { at = at - 16 * 3600, level = 20, xp = 0, xpMax = 1000, rested = 200, resting = true }
local part, guess = C.Rested("Vulo Lager", alt)
assert(math.abs(part - 0.30) < 0.001 and guess, tostring(part))
alt.resting = nil
assert(math.abs(C.Rested("Vulo Lager", alt) - 0.225) < 0.001, "outside")
alt.resting, alt.at = true, at - 90 * 86400
assert(C.Rested("Vulo Lager", alt) == 1.5, "the maximum")
part, guess = C.Rested(ME, alt)
assert(part == 0.2 and not guess, "the played one as the client says")
assert(C.Rested("Vulo Lager", { at = at }) == nil, "never read")
-- when it is fully rested: 150 % at 5 % per 8 hours, four times as long outside
local full = { at = at, level = 20, xp = 0, xpMax = 1000, rested = 1000, resting = true }
assert(math.abs(C.FullIn("Vulo Lager", full) - 80 * 3600) < 5, C.FullIn("Vulo Lager", full))
full.resting = nil
assert(math.abs(C.FullIn("Vulo Lager", full) - 320 * 3600) < 20 and C.FullIn("Vulo Lager", { at = at }) == nil)
full.rested = 1500
assert(C.FullIn("Vulo Lager", full) == 0)

-- another GUID under the same name: the entry begins afresh
STUB.me.guid = "Player-1-00000002"
STUB.level, STUB.xp = 1, { 0, 400 }
STUB.fire("PLAYER_ENTERING_WORLD", true, false); settle()
assert(e().guid == "Player-1-00000002" and e().bank == nil and e().mail == nil and e().level == 1, "a new character")

-- the list: the collected ones and those only the core knows
AmisiaDB.account.chars["Nur Kern"] = { at = 5, class = "MAGE", level = 33, il = 30, profs = "197:120:150" }
AmisiaDB.raidcheck.own["Kim Eis"] = { at = time(), c = "PRIEST", l = 60, ids = { { m = 249, d = 9, r = time() + 5000, k = 1, t = 1 } } }
NS.Fire("RAIDIDS"); NS.GuildCharsReadOwn()
local by = {}
for _, r in ipairs(C.All()) do by[r.name] = r end
assert(by[ME].me and by["Vulo Lager"].e.money == 500000 and by["Nur Kern"].e == nil and by["Nur Kern"].il == 30)
assert(by["Nur Kern"].profs[1].skill == 197 and by["Nur Kern"].profs[1].rank == 120 and #by["Kim Eis"].ids == 1)
assert(C.Money() == 500777, "the sum: " .. C.Money())

-- the core keeps the ranks of the professions (the spell book)
GetProfessions = function() return 1 end
GetProfessionInfo = function() return "Bergbau", 1, 88, 150, 0, 0, 186 end
STUB.fire("SKILL_LINES_CHANGED"); settle()
assert(AmisiaDB.account.chars[ME].profs == "186:88:150", tostring(AmisiaDB.account.chars[ME].profs))

-- hidden: in no list and no sum; forgotten: gone until it is played again, also when the core still knows it
assert(C.SetHidden("Vulo Lager", true) and C.Money() == 777)
local rows, left = C.All()
for _, r in ipairs(rows) do assert(r.name ~= "Vulo Lager") end
assert(left == 1 and C.Find("Vulo Lager").hidden, "still known")
C.SetHidden("Vulo Lager", false)
assert(C.SetHidden("Nur Kern", true) and C.Find("Nur Kern").hidden, "one only the core knows")
assert(C.Forget("Nur Kern") and C.Find("Nur Kern") == nil and AmisiaDB.account.chars["Nur Kern"], "the core's data stays")
assert(C.Forget(ME) == false, "not the played one")
AmisiaDB.chars.gone[ME] = 5
STUB.fire("PLAYER_MONEY"); settle()
assert(AmisiaDB.chars.gone[ME] == nil and C.Find(ME), "its next login brings it back")

-- the caps: 50 characters, the latest read stay, the played one always
for i = 1, 70 do
    AmisiaDB.chars.list["Twink " .. string.char(65 + i % 26) .. string.rep("x", 1 + math.floor(i / 26))] = { at = 2000 + i }
end
e().at = 1
NS.CharsLoaded(AmisiaDB)
assert(NS.Count(AmisiaDB.chars.list) == 50 and e(), NS.Count(AmisiaDB.chars.list))
-- loading twice changes nothing
local dump = STUB.dump(AmisiaDB.chars)
NS.CharsLoaded(AmisiaDB)
assert(STUB.dump(AmisiaDB.chars) == dump, "the same the second time")

-- the login's line: mail with content that expires within three days, once, not after a /reload
AmisiaDB.chars.list = { ["Vulo Lager"] = { at = time(), level = 1, mail = { { time() + 30 * 3600, 0, "2589:1" }, { time() + 2.5 * 86400, 5, "" } } },
    ["Vulo Vultrox"] = { at = time(), level = 60, mail = { { time() + 20 * 86400, 5, "" } } } }
NS.CharsLoaded(AmisiaDB)
assert(C.MailLine() == "Post läuft bald ab: Vulo Lager (2 Briefe, der erste in 30 Std.)", C.MailLine())
NS.SelfTest.Show()
STUB.tick(1)
assert(C.ProbeText():find("GetMoney ok", 1, true) and C.ProbeText():find("GetXPExhaustion", 1, true), C.ProbeText())
-- nothing of it leaves the computer
for _, s in ipairs(STUB.sent or {}) do assert(not tostring(s.text or s[2] or ""):find("Vulo Lager", 1, true), "sent") end
-- 0 gold of a file from before v 2 (the old logout wrote it) is unknown; a real 0 of today stays
local old = { chars = { v = 1, list = { ["Vulo Alt"] = { at = 5, money = 0 }, ["Vulo Reich"] = { at = 5, money = 7 } } } }
NS.CharsLoaded(old)
assert(old.chars.v == 2 and old.chars.list["Vulo Alt"].money == nil and old.chars.list["Vulo Reich"].money == 7)
old.chars.list["Vulo Alt"].money = 0
NS.CharsLoaded(old)
assert(old.chars.list["Vulo Alt"].money == 0)
print("chars ok")
