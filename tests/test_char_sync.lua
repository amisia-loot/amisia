--[[clients Vulo_Anker Vulo_Boje Kim_Eisherz]]
-- Two accounts of one player (F-305, D-229, Gear/CharSync.lua) on the bus: the pairing with the same number on both sides,
-- the characters of each on the other after it, a change that follows, a character that is gone, another character of the
-- account, a stranger who gets nothing, the fight, the end of the pairing and an account that lost its key.
local A, B, X = "Vulo Anker", "Vulo Boje", "Kim Eisherz"
for i, name in ipairs(CLIENTS) do
    C(name, "math.randomseed(" .. i * 7919 .. ")")
    -- the GUID the stub's guild roster gives the i-th member
    C(name, "UnitGUID = function() return 'Player-1-" .. 1000 + i .. "' end")
    C(name, [[STUB.instance = { name = "Durotar", type = "none", id = 0 }]])
    C(name, [[MSG = {}
        local old = DEFAULT_CHAT_FRAME.AddMessage
        DEFAULT_CHAT_FRAME.AddMessage = function(self, t, ...) MSG[#MSG + 1] = tostring(t) return old(self, t, ...) end]])
end
local function guild(extra)
    local g = { { name = A, rank = 2 }, { name = B, rank = 2 }, { name = X, rank = 4 } }
    for _, m in ipairs(extra or {}) do g[#g + 1] = m end
    BUS.setGuild(g)
end
guild()
local function char(name, who, fields)
    C(name, ([[AmisiaDB.chars = AmisiaDB.chars or { v = 1, list = {} }
        AmisiaDB.chars.list["%s"] = { at = math.floor(time()) - 4000, %s }
        NS.Chars.Touch()]]):format(who, fields))
end
char(A, "Vulo Lager", [[class = "ROGUE", level = 1, money = 500000, bags = "2589:40", bank = "4306:12", bankAt = 5, realm = "R", faction = "A",
    mail = { { math.floor(time()) + 90000, 7, "2589:3" } }, mailAt = 6]])
char(A, "Vulo Geheim", [[class = "MAGE", level = 2, money = 1, hidden = true]])
char(B, "Vulo Kraut", [[class = "DRUID", level = 9, money = 222, bags = "765:20"]])
char(X, "Kim Reich", [[class = "PRIEST", level = 60, money = 99999999]])
for _, name in ipairs(CLIENTS) do C(name, "STUB.fire('PLAYER_ENTERING_WORLD', true, false)") end
BUS.tick(45)
local J = function(m) return m.kind and m.kind:sub(1, 1) == "J" end
assert(BUS.count(J) == 0, "nobody is paired: nothing is said")

-- who cannot be asked
local function why(name) local ok, err = C(A, ("NS.CharSync.Ask(%q)"):format(name)) assert(ok == nil, name) return err end
assert(why("Wer Anders"):find("nicht in deiner Gilde", 1, true) and why(A):find("Das bist du selbst", 1, true) and why("   "):find("Gib den Namen", 1, true))

-- the question waits on the other account, no window; both show the same number
assert(C(A, ("NS.CharSync.Ask(%q)"):format(B)) == true)
BUS.deliver()
assert(C(B, "#NS.CharSync.Requests()") == 1 and C(B, "NS.CharSync.Requests()[1].code") == C(A, "NS.CharSync.Asking().code"))
assert(C(B, "MSG[#MSG]"):find("Vulo Anker möchte seinen Account mit deinem koppeln (Zahl ", 1, true), C(B, "MSG[#MSG]"))
assert(C(B, "AmisiaConfirmFrame == nil or not AmisiaConfirmFrame:IsShown()"), "never a window by itself")
BUS.tick(20)
assert(BUS.count(J) == 1 and C(B, "#NS.CharLinks.Accounts()") == 0, "nothing before the click")
-- declined
C(B, "NS.CharSync.Decline(NS.CharSync.Requests()[1])")
BUS.deliver()
assert(C(A, "NS.CharSync.Asking() == nil") and C(A, "MSG[#MSG]"):find("abgelehnt", 1, true) and C(A, "#NS.CharLinks.Accounts()") == 0)

-- accepted: each has the other's characters, hidden ones stay home
BUS.tick(31)
assert(C(A, ("NS.CharSync.Ask(%q)"):format(B)) == true)
BUS.deliver()
assert(C(B, "NS.CharSync.Accept(NS.CharSync.Requests()[1])") == true)
BUS.tick(40)
local function names(who)
    return C(who, [[local t = {} for _, r in ipairs(NS.Chars.All(true)) do t[#t + 1] = r.name .. (r.label and "=" .. r.label or "") end return table.concat(t, ",")]])
end
assert(names(A) == "Vulo Anker,Vulo Boje=Account 2,Vulo Geheim,Vulo Kraut=Account 2,Vulo Lager", names(A))
assert(names(B) == "Vulo Anker=Account 2,Vulo Boje,Vulo Kraut,Vulo Lager=Account 2", names(B))
assert(C(B, "NS.Chars.Find('Vulo Lager').e.bank") == "4306:12" and C(B, "NS.Chars.Find('Vulo Lager').e.mail[1][3]") == "2589:3")
assert(C(A, "MSG[#MSG]") and C(A, [[local n = 0 for _, m in ipairs(MSG) do if m:find("Account 2: 2 Charaktere übernommen.", 1, true) then n = n + 1 end end return n]]) == 1, "one line after the first state")
local ownKey = C(A, "local _, a = next(AmisiaDB.charLinks.list) return a.key")
assert(#ownKey == 16 and ownKey == C(B, "local _, a = next(AmisiaDB.charLinks.list) return a.key"))
assert(C(B, "(NS.Chars.Money())") == C(A, "(NS.Chars.Money())") and C(B, "(NS.Chars.Money())") >= 500222, "the sums hold both accounts, the hidden one counts nowhere")

-- nothing changed: silence
local n = BUS.count(J)
BUS.tick(300)
assert(BUS.count(J) <= n + 2, "quiet while nothing changes: " .. BUS.count(J) - n)

-- a change follows on its own; only the changed character goes
n = BUS.count({ kind = "JW", sender = B })
C(A, "AmisiaDB.chars.list['Vulo Lager'].money = 777000 AmisiaDB.chars.list['Vulo Lager'].at = math.floor(time()) NS.Chars.Touch()")
BUS.tick(170)
assert(C(B, "NS.Chars.Find('Vulo Lager').e.money") == 777000)
assert(BUS.count(function(m) return m.kind == "JW" and m.sender == B and m.text:find("Vulo Lager", 1, true) ~= nil end) == 2, "asked once at first and once for the change")

-- not in a fight; afterwards it comes
C(A, "STUB.combat = true AmisiaDB.chars.list['Vulo Lager'].money = 1000 NS.Chars.Touch()")
BUS.tick(200)
assert(C(B, "NS.Chars.Find('Vulo Lager').e.money") == 777000)
C(A, "STUB.combat = false")
BUS.tick(170)
assert(C(B, "NS.Chars.Find('Vulo Lager').e.money") == 1000)

-- forgotten there: gone here
C(A, "NS.Chars.Forget('Vulo Lager')")
BUS.tick(170)
assert(C(B, "NS.Chars.Find('Vulo Lager') == nil"))

-- a stranger of the guild: no key, no character; a wrong key is told that the pairing is over, nothing else
n = BUS.count({ prefix = "AmisiaD" })
C(X, ("NS.CommSend('JW', { '0123456789abcdef', '00ff', 'Vulo Anker' }, 'WHISPER', %q)"):format(A))
C(X, ("NS.CommSend('JL', { '0123456789abcdef', 'Q', '00ff', '1', '1', 'Kim Reich:01234567' }, 'WHISPER', %q)"):format(A))
BUS.tick(20)
assert(BUS.count({ prefix = "AmisiaD" }) == n and BUS.count({ kind = "JX", sender = A }) == 1)
assert(BUS.count({ kind = "JL", sender = A, target = X }) == 0 and not names(A):find("Kim", 1, true))
-- an answer nobody asked for, and an unasked blob
C(X, ("NS.CommSend('JO', { '01234567', 'Y', '89abcdef', '01234567' }, 'WHISPER', %q)"):format(A))
C(X, ("NS.CommSendBlob('JC', '0000-00-03:255', { v = 1, n = 'Kim Reich', c = { at = 5, money = 5 }, h = '01234567' }, 'WHISPER', %q)"):format(A))
BUS.tick(20)
assert(C(A, "#NS.CharLinks.Accounts()") == 1 and not names(A):find("Kim", 1, true))

-- a /reload: the key is saved, the exchange goes on
BUS.reload(B)
C(B, "STUB.instance = { name = 'Durotar', type = 'none', id = 0 } UnitGUID = function() return 'Player-1-1002' end STUB.fire('PLAYER_ENTERING_WORLD', false, true)")
C(A, "STUB.level = 44 STUB.fire('PLAYER_LEVEL_UP', 44) STUB.fire('PLAYER_MONEY')")
BUS.tick(200)
assert(C(B, "NS.Chars.Find('Vulo Anker').e.level") == 44, tostring(C(B, "NS.Chars.Find('Vulo Anker').e.level")))

-- the setting off: no word
C(A, "NS.Set('chars.sync', false)")
n = BUS.count(function(m) return J(m) and m.sender == A end)
C(A, "STUB.level = 45 STUB.fire('PLAYER_MONEY')")
BUS.tick(200)
assert(BUS.count(function(m) return J(m) and m.sender == A end) == n, "switched off")
C(A, "NS.Set('chars.sync', true)")

-- B loses its data: the next greeting ends the pairing on A, what A knows stays
C(B, "AmisiaDB.charLinks = nil NS.Chars.Touch()")
BUS.tick(400)
assert(C(A, "NS.CharLinks.Accounts()[1].paired") == false and names(A):find("Vulo Kraut=Account 2", 1, true), names(A))
assert(C(A, [[local n = 0 for _, m in ipairs(MSG) do if m:find("Account 2 ist nicht mehr gekoppelt", 1, true) then n = n + 1 end end return n]]) == 1)

-- paired again under the new mark, then removed here: the other side hears it
assert(C(B, ("NS.CharSync.Ask(%q)"):format(A)) == true)
BUS.deliver()
assert(C(A, "NS.CharSync.Accept(NS.CharSync.Requests()[1])") == true)
BUS.tick(40)
assert(C(B, "NS.Chars.Find('Vulo Anker').label") == "Account 2")
assert(names(A):find("Vulo Kraut=Account 3", 1, true), "the newer mark holds the character once: " .. names(A))
C(A, "for _, a in ipairs(NS.CharLinks.Accounts()) do NS.CharSync.Remove(a.id) end")
BUS.tick(5)
assert(C(B, "NS.CharLinks.Accounts()[1].paired") == false and C(A, "#NS.CharLinks.Accounts()") == 0)

-- a copied SavedVariables folder: the same mark on both, the pairing gives the accepting one another
C(B, "NS.CharSync.Remove(NS.CharLinks.Accounts()[1].id) AmisiaDB.charLinks.id = '" .. C(A, "NS.CharLinks.Id()") .. "'")
BUS.tick(31)
assert(C(A, ("NS.CharSync.Ask(%q)"):format(B)) == true)
BUS.deliver()
assert(C(B, "NS.CharSync.Accept(NS.CharSync.Requests()[1])") == true)
BUS.tick(40)
assert(C(A, "NS.CharLinks.Id()") ~= C(B, "NS.CharLinks.Id()") and names(A):find("Vulo Kraut=", 1, true))

-- what the guild hears stays the own account's
local ac = C(A, "table.concat(NS.GuildCharsFields() or {}, ' ')")
assert(not ac:find("Vulo Boje", 1, true) and not ac:find("Vulo Kraut", 1, true), ac)
assert(BUS.count(function(m) return J(m) and m.chan ~= "WHISPER" end) == 0, "only whispers")
assert(BUS.count(function(m) return J(m) and m.sender ~= X and m.target == X and m.kind ~= "JX" end) == 0, "nothing to a stranger")
print("char sync ok")
