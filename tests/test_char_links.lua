-- The other accounts of the player (F-305, D-229, Gear/CharLinks.lua): the code out and in, what it refuses (broken, cut,
-- its own, another version, rubbish in the fields), an older code, a character that is gone, the rows beside the own ones,
-- hiding, the same character known from both sides, the caps, the saved table's check.
local C, K = NS.Chars, NS.CharLinks
local T0 = math.floor(time())
local function put(list) AmisiaDB.chars = { v = 1, list = list } C.Touch() end
local function swap(id) AmisiaDB.charLinks = { v = 1, id = id, list = {} } C.Touch() end
local function names()
    local t = {}
    for _, r in ipairs(C.All()) do t[#t + 1] = r.name .. (r.label and "=" .. r.label or "") end
    return table.concat(t, ",")
end

-- the other account's code
put({ ["Vulo Lager"] = { at = T0 - 900, guid = "Player-1-0000AAAA", class = "ROGUE", level = 12, money = 4200, realm = "Immerwacht", faction = "H",
        zone = "Orgrimmar", resting = true, xp = 10, xpMax = 100, rested = 5, dur = 40, durAvg = 60, free = 3, slots = 16, bags = "2589:40,4306:2",
        bank = "14047:5", bankAt = T0 - 999, worn = "1001:1", mail = { { T0 + 86400, 70, "765:3" }, { T0 - 5, 1, "1:1" } }, mailAt = T0 - 900 },
    ["Vulo Geheim"] = { at = T0, class = "MAGE", level = 5, hidden = true }, ["Vulo Kraut"] = { at = T0 - 50, class = "DRUID", level = 3, money = 8 } })
AmisiaDB.account.chars["Vulo Lager"] = { at = T0 - 900, class = "ROGUE", level = 12, il = 17, guild = "Gilde", profs = "171:100:150" }
AmisiaDB.raidcheck.own["Vulo Lager"] = { at = T0 - 900, c = "ROGUE", l = 12, ids = { { m = 409, d = 9, r = T0 + 5000, k = 3, t = 10 } } }
NS.Fire("RAIDIDS")
swap("aaaaaaaa")
local code, n = K.Export()
assert(code and code:find("^AmisiaChars1;") and not code:find("[%s|]") and n == 3, "the hidden one stays home (with the played one): " .. tostring(n))
local older = code

-- here: nothing known yet
local function here(id)
    put({})
    AmisiaDB.account.chars["Vulo Lager"], AmisiaDB.raidcheck.own["Vulo Lager"] = nil, nil
    NS.Fire("RAIDIDS")
    swap(id)
end
local own, whyOwn = K.Read(code)
assert(own == nil and whyOwn:find("von diesem Account", 1, true))
here("bbbbbbbb")
-- pasted with line breaks in it
local info = assert(K.Read("  " .. code:sub(1, 90) .. "\n" .. code:sub(91) .. "\n"))
assert(info.id == "aaaaaaaa" and info.n == 3 and info.list["Vulo Geheim"] == nil)
local label, got, old = K.Apply(info)
assert(label == "Account 2" and got == 3 and not old, tostring(got))
local r = assert(C.Find("Vulo Lager"))
assert(r.account == "aaaaaaaa" and r.label == "Account 2" and r.e.money == 4200 and r.e.bank == "14047:5" and r.il == 17 and r.guild == "Gilde")
assert(r.profs[1].skill == 171 and r.profs[1].rank == 100 and #r.ids == 1 and r.ids[1].m == 409 and r.ids[1].k == 3 and #r.e.mail == 1)
assert(r.e.resting == true and r.e.faction == "H" and r.e.xpMax == 100)
-- it counts where the own ones count, and nowhere the guild hears of
local owners, sum = NS.CharItems.Owners(2589)
assert(#owners == 1 and sum == 40 and owners[1].row.name == "Vulo Lager" and NS.CharItems.TipShows(2589))
assert((C.Money()) >= 4208 and C.NameText(r):find("Account 2", 1, true) and not C.NameText(r, true):find("Account 2", 1, true))
assert(C.MailLine():find("Vulo Lager, Account 2 (1 Brief", 1, true), C.MailLine())
assert(AmisiaDB.account.chars["Vulo Lager"] == nil and AmisiaDB.raidcheck.own["Vulo Lager"] == nil)
for _, x in ipairs(K.Own()) do assert(x.name ~= "Vulo Lager", "another account's characters are never passed on") end

-- hidden here, shown again; not forgotten (it would come back)
assert(C.Forget("Vulo Lager") == false and C.SetHidden("Vulo Lager", true))
assert(not names():find("Vulo Lager", 1, true) and C.Find("Vulo Lager").hidden and #(NS.CharItems.Owners(2589)) == 0)
K.Apply(assert(K.Read(code)))
assert(C.Find("Vulo Lager").hidden, "a new code keeps it hidden")
C.SetHidden("Vulo Lager", false)
assert(names():find("Vulo Lager=Account 2", 1, true))

-- what is no code, cut, or of a later version
for _, t in ipairs({ "", "hallo", "AmisiaChars1;", "AmisiaChars1;;;", "AmisiaChars1;!!!;x", code:sub(1, #code - 30), code .. ";" .. "AAAA",
    code:gsub(";[^;]+$", ""), "AmisiaChars2;" .. code:sub(14), ("x"):rep(700000) }) do
    local ok, why = K.Read(t)
    assert(ok == nil and type(why) == "string", "refused: " .. t:sub(1, 30))
end
assert(select(2, K.Read("AmisiaChars2;abc")):find("neueren Amisia", 1, true))

-- fields out of their bounds go, the character stays
local bad = K.CleanRec({ at = T0 + 1e6, money = -5, level = 900, class = "HACKER", zone = "a|cffb", bags = { 1 }, bank = "x:1,5:2", guild = "a|b", il = 1.5,
    profs = "1:2", ids = "1:2:3:4:5,bad", cds = { 4 }, mail = { { "x" }, 7 }, hidden = true, boese = "x", realm = { }, h = "zz" })
assert(bad.at <= math.floor(time()) and bad.money == nil and bad.level == nil and bad.class == nil and bad.zone == nil and bad.bags == nil and bad.bank == "5:2")
assert(bad.guild == nil and bad.il == nil and bad.ids == "1:2:3:4:5" and bad.cds == nil and #bad.mail == 0 and bad.hidden == nil and bad.boese == nil and bad.h == nil)
assert(K.CleanRec({}) == nil and K.CleanRec({ at = "x" }) == nil and K.CleanRec(5) == nil)

-- a newer code: a change comes, the character that is gone goes; the older one afterwards changes nothing
STUB.tick(60)
local later = math.floor(time())
put({ ["Vulo Lager"] = { at = later, class = "ROGUE", level = 13, money = 9999 } })
local mine = AmisiaDB.charLinks
swap("aaaaaaaa")
local newer = K.Export()
put({})
AmisiaDB.charLinks = mine
C.Touch()
label, got, old = K.Apply(assert(K.Read(newer)))
assert(label == "Account 2" and not old and C.Find("Vulo Lager").level == 13 and C.Find("Vulo Kraut") == nil)
label, got, old = K.Apply(assert(K.Read(older)))
assert(old and C.Find("Vulo Lager").e.money == 9999, "an older code overwrites nothing")
assert(C.Find("Vulo Kraut") == nil, "and brings nobody back")
assert(K.Accounts()[1].n >= 1 and K.Accounts()[1].via == "code" and not K.Accounts()[1].paired)

-- one character on both sides (an account on two computers): once, the newer state; the played one is always the own
AmisiaDB.chars.list["Vulo Lager"] = { at = later - 500, class = "ROGUE", level = 12, money = 1 }
C.Touch()
assert(C.Find("Vulo Lager").account and C.Find("Vulo Lager").e.money == 9999)
AmisiaDB.chars.list["Vulo Lager"].at = later + 10
C.Touch()
assert(not C.Find("Vulo Lager").account and C.Find("Vulo Lager").e.money == 1)
K.Put("aaaaaaaa", C.Me(), { at = later, money = 5, class = "MAGE" }, false, true)
assert(C.Find(C.Me()) == nil, "the played character is never another account's")
AmisiaDB.chars.list[C.Me()] = { at = later - 999, money = 2 }
C.Touch()
assert(C.Find(C.Me()).me and C.Find(C.Me()).e.money == 2)

-- names and caps
assert(K.Rename("aaaaaaaa", "  Zweit|caccount \n") and K.Label("aaaaaaaa") == "Zweitcaccount", K.Label("aaaaaaaa"))
assert(not K.Rename("aaaaaaaa", " | ") and K.CleanLabel(("ä"):rep(20)) == ("ä"):rep(12) and K.CleanLabel("a" .. ("ä"):rep(20)) == "a" .. ("ä"):rep(11))
for i = 1, K.LIM.accounts - 1 do assert(K.Pair(("%08x"):format(i), ("%016x"):format(i))) end
local none, why = K.Pair("99999999", ("%016x"):format(99))
assert(none == nil and why:find("Mehr als 10 Accounts", 1, true))
for i = 1, 60 do K.Put("00000001", "Vulo " .. ("a"):rep(i), { at = later }, true) end
local count = 0
for _ in pairs(K.Get("00000001").list) do count = count + 1 end
assert(count <= K.LIM.chars)
assert(K.ByKey(("%016x"):format(3)) == "00000003" and K.ByKey("x") == nil)
assert(K.Unpair("00000003") and not K.Get("00000003").key and not K.Unpair("00000003"))

-- the saved table: what is broken goes
AmisiaDB.charLinks = { v = 9, id = "nix", list = { ["cccccccc"] = { label = "Gut", key = "kurz", at = later + 1e6, via = "x", hidden = { ["Vulo Eins"] = true, Weg = true },
    list = { ["Vulo Eins"] = { at = later, money = 3 }, ["bad|x"] = { at = 1 }, ["Vulo Zwei"] = "x" } }, nothex = { list = {} }, ["dddddddd"] = 5 } }
NS.CharLinksLoaded(AmisiaDB)
local d = AmisiaDB.charLinks
assert(d.v == 3 and d.id == nil and d.list.nothex == nil and d.list.dddddddd == nil)
local g = d.list.cccccccc
assert(g.label == "Gut" and g.key == nil and g.via == nil and g.at <= math.floor(time()) and g.list["Vulo Eins"].money == 3 and g.list["Vulo Zwei"] == nil)
assert(g.hidden["Vulo Eins"] and g.hidden.Weg == nil and #K.Id() == 8)
-- a file from before v 2 (D-306): 0 gold is unknown; before v 3 (D-308) the sender's checksum goes once; today's stay
local function saved(v) AmisiaDB.charLinks = { v = v, list = { ["cccccccc"] = { label = "Gut", list = { ["Vulo Eins"] = { at = 5, money = 0, h = "0a0b0c0d" } } } } }
    NS.CharLinksLoaded(AmisiaDB)
    return AmisiaDB.charLinks.list.cccccccc.list["Vulo Eins"] end
assert(saved(1).money == nil and saved(1).h == nil)
assert(saved(2).money == 0 and saved(2).h == nil)
assert(saved(3).money == 0 and saved(3).h == "0a0b0c0d")
AmisiaDB.charLinks = "kaputt"
NS.CharLinksLoaded(AmisiaDB)
assert(AmisiaDB.charLinks == nil and #K.Accounts() == 0)
print("char links ok")
