--[[clients Vulo_Anker Vulo_Boje Kim_Eisherz]]
-- The review's findings on the exchange of two accounts (F-305, D-229, Gear/CharSync.lua): asked twice, both ask and both
-- accept at once, an answer that cannot go out, a name another player got (the GUID), the partner on another character,
-- a character gone while it was asked for, one too big for a message.
local A, B, X = "Vulo Anker", "Vulo Boje", "Kim Eisherz"
for i, name in ipairs(CLIENTS) do
    C(name, "UnitGUID = function() return 'Player-1-" .. 1000 + i .. "' end STUB.instance = { name = 'Durotar', type = 'none', id = 0 }")
end
local GUILD = { { name = A, rank = 2 }, { name = B, rank = 2 }, { name = X, rank = 4 } }
BUS.setGuild(GUILD)
for _, name in ipairs(CLIENTS) do C(name, "STUB.fire('PLAYER_ENTERING_WORLD', true, false)") end
BUS.tick(45)
local function ask(who, whom) return C(who, ("NS.CharSync.Ask(%q)"):format(whom)) end
local function accept(who) return C(who, "NS.CharSync.Accept(NS.CharSync.Requests()[1])") end
local function key(who) return C(who, "local _, a = next((AmisiaDB.charLinks or { list = {} }).list) return a and a.key or 'none'") end
local function clear()
    for _, name in ipairs(CLIENTS) do C(name, "for _, a in ipairs(NS.CharLinks.Accounts()) do NS.CharSync.Remove(a.id) end") end
    BUS.tick(40)
end

-- asked again at once: the same request, one number on both sides; after a no the wait is said
assert(ask(A, B) == true)
BUS.deliver()
assert(ask(A, B) == true)
BUS.tick(35)
assert(ask(A, B) == true)
BUS.deliver()
assert(C(B, "#NS.CharSync.Requests()") == 1 and C(B, "NS.CharSync.Requests()[1].code") == C(A, "NS.CharSync.Asking().code"))
C(B, "NS.CharSync.Decline(NS.CharSync.Requests()[1])")
BUS.deliver()
local ok, why = ask(A, B)
assert(ok == nil and why:find("Einen Moment: in %d+ Sekunden"), tostring(why))

-- both ask, both accept before an answer arrives: one key
BUS.tick(35)
assert(ask(A, B) == true and ask(B, A) == true)
BUS.deliver()
assert(accept(A) == true and accept(B) == true)
BUS.tick(45)
assert(#key(A) == 16 and key(A) == key(B), key(A) .. " " .. key(B))
assert(C(A, "NS.CharSync.Asking() == nil and #NS.CharSync.Requests() == 0") and C(B, "NS.CharSync.Asking() == nil and #NS.CharSync.Requests() == 0"))
assert(C(A, "NS.Chars.Find('Vulo Boje') ~= nil") and C(B, "NS.Chars.Find('Vulo Anker') ~= nil"))

-- paired again, but the answer cannot go out: the pairing that was there stays
local before = key(B)
BUS.tick(5)
assert(ask(A, B) == true)
BUS.deliver()
C(B, "OLDSEND = NS.CommSend NS.CommSend = function(k, ...) if k == 'JO' then return nil, 'weg' end return OLDSEND(k, ...) end")
assert(accept(B) == nil and key(B) == before, "as it was")
C(B, "NS.CommSend = OLDSEND")
clear()

-- one asks, the other accepts: a request of its own that is open there is settled
assert(ask(A, B) == true and ask(B, A) == true)
BUS.deliver()
assert(accept(B) == true)
BUS.tick(45)
assert(key(A) == key(B) and #key(A) == 16 and C(A, "#NS.CharSync.Requests()") == 0 and C(B, "NS.CharSync.Asking() == nil"))

-- another player got the name of a known character, or its GUID is not known: no list, no key to it
C(A, "local _, a = next(AmisiaDB.charLinks.list) a.list['Kim Eisherz'] = { at = 5, guid = 'Player-1-0000FFFF' } a.list['Vulo Boje'].guid = nil NS.Chars.Touch()")
GUILD[2].online = false
BUS.setGuild(GUILD)
BUS.tick(400)
assert(BUS.count(function(m) return m.sender == A and m.target == X end) == 0, "a freed name gets nothing")
GUILD[2].online = true
BUS.setGuild(GUILD)
BUS.tick(60)

-- the partner writes from another character: a change here goes there within minutes
local id = C(A, "(next(AmisiaDB.charLinks.list))")
local k = key(A)
BUS.reload(B)
C(X, ("AmisiaDB.charLinks = { v = 1, id = %q, list = { [%q] = { label = 'Account 2', key = %q, at = 5, list = {} } } } NS.Chars.Touch()"):format(id, C(A, "NS.CharLinks.Id()"), k))
C(X, ("AmisiaDB.charLinks.list[%q].list['Vulo Anker'] = { at = 5, guid = 'Player-1-1001' } NS.Chars.Touch()"):format(C(A, "NS.CharLinks.Id()")))
GUILD[2].online = false
BUS.setGuild(GUILD)
BUS.tick(60)
assert(C(X, "NS.Chars.Find('Vulo Anker').e.at") > 5, "the other character gets the state")
local n = BUS.count({ kind = "JL", sender = A, target = X })
BUS.tick(125)
C(A, "STUB.level = 47 STUB.fire('PLAYER_LEVEL_UP', 47) STUB.fire('PLAYER_MONEY')")
BUS.tick(200)
assert(BUS.count({ kind = "JL", sender = A, target = X }) > n and C(X, "NS.Chars.Find('Vulo Anker').e.level") == 47)

-- too big for a message: it comes without the mail or the bank, not never
C(A, [[local t = {} for i = 1, 1000 do t[i] = (100000 + i * 7919 % 800000) .. ":" .. i end
    local long = table.concat(t, ",")
    AmisiaDB.chars = AmisiaDB.chars or { v = 1, list = {} }
    AmisiaDB.chars.list["Vulo Riese"] = { at = math.floor(time()), class = "MAGE", level = 60, money = 5, bags = "2589:1", bank = long, bankAt = 5,
        mail = { { math.floor(time()) + 90000, 0, long } }, mailAt = 5 }
    NS.Chars.Touch()]])
BUS.tick(400)
assert(C(X, "NS.Chars.Find('Vulo Riese') and NS.Chars.Find('Vulo Riese').e.bags") == "2589:1")
-- forgotten before its answer came: it stays gone
C(A, "AmisiaDB.chars.list['Vulo Kurz'] = { at = math.floor(time()), class = 'MAGE', level = 2 } NS.Chars.Touch()")
BUS.drop(function(m) return m.kind == "BL" end)
BUS.tick(160)
C(A, "NS.Chars.Forget('Vulo Kurz')")
BUS.tick(160)
BUS.drop(nil)
BUS.tick(200)
assert(C(X, "NS.Chars.Find('Vulo Kurz') == nil"))
print("char sync review ok")
