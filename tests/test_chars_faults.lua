--[[preload
-- the client of a played character, as Forever has it (STUB.me, changed by the test)
STUB.me = { money = 12345, rested = 15000, resting = true, zone = "Sturmwind", guid = "Player-1-00000001", dur = {}, inbox = {}, total = nil }
GetMoney = function() return STUB.me.money end
GetXPExhaustion = function() return STUB.me.rested end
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
]]
-- The own characters (Chars.lua), the faults found on 2026-12-13: a renamed character moves instead of counting twice;
-- a new one under a deleted one's name has none of its professions; a logout right after entering an inn keeps the
-- rest; gear that comes late is read again; the overview's card follows.
local C = NS.Chars
local function settle() STUB.tick(6) end
local function login() STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD", true, false) end
local P = { { 171, 300, 300 } }
GetProfessions = function() return P[1] and 1 or nil end
GetProfessionInfo = function(i) local p = P[i]; return "Alchemie", 1, p[2], p[3], 0, 0, p[1] end

-- gear the client has not loaded at the first reading
local worn = STUB.worn
STUB.worn = {}
STUB.player = "Vulo Alt"
login(); settle()
local function e() return AmisiaDB.chars.list[STUB.player] end
assert(e().worn == nil)
STUB.worn, STUB.me.dur = worn, { [1] = { 10, 40 } }
settle()
assert(e().worn == "1001:1,1002:1" and e().dur == 25, "read again by itself")

-- renamed
C.PageState().pin = "Vulo Alt"
C.SetHidden("Vulo Alt", true)
STUB.player = "Vulo Neu"
login(); settle()
assert(AmisiaDB.chars.list["Vulo Alt"] == nil and e().money == 12345 and e().hidden, "the entry moved")
assert(#C.All(true) == 1 and C.PageState().pin == "Vulo Neu", "one character, still pinned: " .. #C.All(true))
assert(AmisiaDB.account.chars["Vulo Alt"] == nil, "the core forgot the old name")
C.SetHidden("Vulo Neu", false)
assert(C.Find("Vulo Neu").profs[1].rank == 300)

-- deleted and made anew under the same name
P, STUB.me.guid, STUB.level, STUB.me.money = {}, "Player-1-00000099", 1, 0
login(); settle()
local r = C.Find("Vulo Neu")
assert(r.level == 1 and r.e.money == 0 and #r.profs == 0, "nothing of the old one")

-- an inn, and out of the game three seconds later
STUB.me.resting, STUB.me.zone = nil, "Elwynn"
STUB.fire("PLAYER_UPDATE_RESTING"); settle()
assert(not e().resting)
STUB.me.resting, STUB.me.zone = true, "Goldhain"
STUB.fire("PLAYER_UPDATE_RESTING"); STUB.tick(3)
STUB.me.resting = nil   -- the client says so at the logout
STUB.fire("PLAYER_LOGOUT")
assert(e().resting == true and e().zone == "Goldhain", "the rest and the place stay")

-- the card
NS.ShowPage("overview")
local n, refresh = 0, NS.Refresh
NS.Refresh = function(...) n = n + 1; return refresh(...) end
STUB.me.money = 99; STUB.fire("PLAYER_MONEY"); STUB.tick(15)
assert(n >= 1, "the overview draws the new gold")
NS.Refresh = refresh
