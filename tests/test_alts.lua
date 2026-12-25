-- Alts (Alts.lua, D-282): the officers' list set with /amisia twinks <Twink> = <Main> (names, no chains, an alt of itself), ns.MainOf /
-- ns.AltMain / ns.AltsOf / ns.SameMain with spellings without surname, the plus-one of a player over all characters (count, list,
-- roll order, the keeper's number under every linked name, a raider looking up an alt), the roll window and raid details naming the
-- main.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function lastMsg() return STUB.messages[#STUB.messages] or "" end
local function roll(name, v, lo, hi) STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format(name, v, lo, hi)) end

---------------------------------------------------------------------------
-- storing and the lookups
---------------------------------------------------------------------------
assert(NS.AltsInfo() == nil and NS.MainOf("Bob") == "Bob" and NS.AltMain("Bob") == nil, "no list: everyone is their own main")
local fired = 0
NS.Listen("ALTS", function() fired = fired + 1 end)
for _, p in ipairs({ { "Bob", "Anna" }, { "Kim Eisherz", "Vulo Sturmwind" }, { "Zed", "|cffff0000Anna|r" } }) do assert(NS.SetAlt(p[1], p[2])) end
assert(fired == 3 and AmisiaDB.alts.n == 3 and AmisiaDB.alts.by == "Vuloo")
assert(NS.AltsInfo().n == 3)
assert(NS.MainOf("Bob") == "Anna" and NS.MainOf("bob") == "Anna", "any case")
assert(NS.MainOf("Anna") == "Anna" and NS.MainOf("Niemand") == "Niemand")
assert(NS.MainOf("Kim") == "Vulo Sturmwind", "a spelling without surname, one entry fits")
assert(NS.MainOf("Kim Feuerherz") == "Kim Feuerherz", "another surname is another character")
assert(NS.AltMain("Kim Eisherz") == "Vulo Sturmwind" and NS.AltMain("Anna") == nil)
assert(NS.MainOf(nil) == nil and NS.MainOf("") == nil)
local alts = NS.AltsOf("Anna")
assert(#alts == 2 and alts[1] == "Bob" and alts[2] == "Zed", "sorted")
assert(#NS.AltsOf("Vulo") == 1, "the main by first name")
assert(NS.SameMain("Bob", "Anna") and NS.SameMain("Bob", "Zed") and NS.SameMain("Kim Eisherz", "Vulo Sturmwind"))
assert(not NS.SameMain("Bob", "Vulo Sturmwind") and not NS.SameMain("Niemand", "Anna"))
assert(NS.SameMain("Niemand", "niemand"), "the same character")
-- refused, the list stays: the same player (also through the main), an alt with alts of its own, no name
local function refused(alt, main, part)
    local e, why = NS.SetAlt(alt, main)
    assert(e == nil and has(why, part), tostring(why))
end
refused("Selbst", "selbst", "derselbe Spieler")
refused("Anna", "Bob", "derselbe Spieler")
refused("Anna", "Chorf", "hat selbst Twinks")
refused("X1", "Anna", "Kein gültiger Name")
refused("Bob", "", "Kein gültiger Name")
refused("Neu", "Anna (Tank)", "Kein gültiger Name")   -- the shared points list takes no such name
refused("Neu", "Bob = Anna", "Kein gültiger Name")
assert(NS.AltsInfo().n == 3 and fired == 3)
-- the roster's and the raids' spelling: case and umlauts, a first name alone only when one has it
do
    local roster = NS.GuildRoster
    NS.GuildRoster = function() return { { name = "Ängus Fels" }, { name = "Mia Sturm" }, { name = "Mia Öl" }, { name = "Dora" }, { name = "Dora Stein" } } end
    local e = NS.SetAlt("dora stein", "ängus")
    assert(e and e.alt == "Dora Stein" and e.main == "Ängus Fels", e and (e.alt .. "/" .. e.main))
    NS.ClearAlt("Dora Stein")
    refused("Mia", "Anna", "heißen mehrere")
    refused("Neu", "mia", "heißen mehrere")
    assert(NS.SetAlt("Dora", "Anna").alt == "Dora", "the exact name first")
    NS.ClearAlt("Dora")
    NS.GuildRoster = roster
    fired = 3
end
-- a main that is an alt counts for its own main: no chains; another main replaces the first
assert(NS.SetAlt("Neu", "Bob").main == "Anna")
assert(NS.SetAlt("Neu", "Chorf").main == "Chorf" and NS.MainOf("Neu") == "Chorf" and NS.AltsInfo().n == 4)
-- off the list again, also by a first name
assert(NS.ClearAlt("Neu") and NS.MainOf("Neu") == "Neu" and not NS.ClearAlt("Neu"))
assert(NS.ClearAlt("Kim") and NS.AltsInfo().n == 2)
NS.ClearAlts()
assert(NS.AltsInfo() == nil and NS.MainOf("Bob") == "Bob" and NS.AltsOf("Anna")[1] == nil)

---------------------------------------------------------------------------
-- plus-one over all characters of a player
---------------------------------------------------------------------------
assert(STUB.alts("Bob Anna\nZed Anna"))
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Bob", class = "MAGE" }, { name = "Chorf", class = "WARRIOR" } }
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local s = NS.Active()
assert(s, "recording")
local link = STUB.item(32235, "Cursed Vision of Sargeras", 4)
STUB.item(32837, "Warglaive of Azzinoth", 5)
-- mainspec only here (off spec counts by default, test_plusone)
NS.Set("rolls.plusOS", false)
NS.AddAwardTo(s, { name = "Anna", item = 32235, kind = "MS", src = "?" })
NS.AddAwardTo(s, { name = "Bob", item = 32837, kind = "MS", src = "?" })
NS.AddAwardTo(s, { name = "Zed", item = 32837, kind = "OS", src = "?" })
NS.AddAwardTo(s, { name = "Chorf", item = 32837, kind = "MS", src = "?" })
assert(NS.PlusCount("Bob") == 2, "Bob plays an alt of Anna: both wins count " .. NS.PlusCount("Bob"))
assert(NS.PlusCount("Anna") == 2 and NS.PlusCount("Zed") == 2, "every character of the player")
assert(NS.PlusCount("Chorf") == 1 and NS.PlusCount("Vuloo") == 0)
local list = NS.PlusList()
assert(#list == 2 and list[1].name == "Anna" and list[1].n == 2, "one entry per player, under the main")
assert(list[1].names.Anna and list[1].names.Bob and list[1].names.Zed, "the main and its alts")
assert(list[2].name == "Chorf" and list[2].n == 1)
-- the main's name even when only the alt won
NS.ClearAlts()
assert(NS.PlusCount("Bob") == 1, "without the list Bob counts alone")
assert(STUB.alts("Bob Anna\nZed Anna"))

-- the roll order with the plus-one: Bob carries Anna's wins
NS.Set("rolls.plusOrder", true)
assert(NS.StartRoll(link, 10)); local r = NS.CurrentRoll()
roll("Bob", 90, 1, 100); roll("Vuloo", 50, 1, 100)
local rank = NS.RollRanking(r)
assert(rank[1].name == "Vuloo" and rank[2].name == "Bob", "fewer plus-one first")
assert(NS.PlusLabel(r, "Bob") == "+2", tostring(NS.PlusLabel(r, "Bob")))
assert(NS.ShowRollFrame and (NS.ShowRollFrame() or true))
local names = {}
for i = 1, 2 do names[i] = NS.RollFrame.rows[i].name:GetText() end
assert(has(names[2], "Bob") and has(names[2], "(Anna)"), "the alt names its main: " .. names[2])
assert(not has(names[1], "("), "a main names nobody: " .. names[1])
NS.StopRoll()
NS.Reset("rolls.plusOrder")

-- the award page's plus-one column and /amisia plus
NS.Dispatch("plus")
assert(has(lastMsg(), "Anna 2") and has(lastMsg(), "Chorf 1"), lastMsg())
NS.Dispatch("plus Bob")
assert(has(lastMsg(), "Bob") and has(lastMsg(), ": 2."), lastMsg())

---------------------------------------------------------------------------
-- the keeper's snapshot: the number under the main and every linked name
---------------------------------------------------------------------------
local sp = NS.SyncBuild(s)
assert(sp.p.n.Anna == 2 and sp.p.n.Bob == 2 and sp.p.n.Zed == 2, "every name of the player")
assert(sp.p.n.Chorf == 1 and sp.p.n.Vuloo == nil)
-- a raider (not the keeper, no officer) counts with the keeper's number, found by the alt's name
-- even without an own alt list
s.sync = s.sync or {}
s.sync.plus = { s = "raid", n = { Anna = 3, Chorf = 1 } }
local keeper, officer = NS.SyncIsKeeper, NS.IsOfficerView
NS.SyncIsKeeper = function() return false end
NS.IsOfficerView = function() return false end
assert(NS.PlusCount("Bob") == 3, "by the main: " .. NS.PlusCount("Bob"))
assert(NS.PlusCount("Chorf") == 1)
s.sync.plus = { s = "raid", n = { Anna = 3, Bob = 3 } }
NS.ClearAlts()
assert(NS.PlusCount("Bob") == 3, "a raider without the list finds the alt's own line")
NS.SyncIsKeeper, NS.IsOfficerView = keeper, officer
s.sync.plus = nil
assert(STUB.alts("Bob Anna\nZed Anna"))

---------------------------------------------------------------------------
-- the raid details name the main of an alt
---------------------------------------------------------------------------
local detail = NS.RaidDetailText(s)
assert(has(detail, "Bob (Twink von Anna)"), detail)
assert(not has(detail, "Vuloo (Twink"), detail)

---------------------------------------------------------------------------
-- /amisia twinks
---------------------------------------------------------------------------
NS.Dispatch("twinks")
assert(has(lastMsg(), "2 Twinks") and has(lastMsg(), "/amisia twinks"), lastMsg())
NS.Dispatch("twinks Bob")
assert(has(lastMsg(), "Bob ist ein Twink von Anna"), lastMsg())
NS.Dispatch("twinks Anna")
assert(has(lastMsg(), "Twinks von Anna: Bob, Zed"), lastMsg())
NS.Dispatch("twinks Chorf")
assert(has(lastMsg(), "Chorf hat keine Twinks"), lastMsg())
NS.Dispatch("twinks Kim Eisherz = Vulo Sturmwind")
assert(NS.MainOf("Kim Eisherz") == "Vulo Sturmwind" and has(lastMsg(), "Kim Eisherz ist ein Twink von Vulo Sturmwind"), lastMsg())
NS.Dispatch("twinks Kim =")
assert(has(lastMsg(), "Aufruf"), lastMsg())
NS.Dispatch("twinks löschen Kim Eisherz")
assert(NS.MainOf("Kim Eisherz") == "Kim Eisherz" and has(lastMsg(), "kein Twink mehr"), lastMsg())
NS.Dispatch("twinks löschen Niemand")
assert(has(lastMsg(), "steht nicht in der Twink-Liste"), lastMsg())
-- raiders look, only officers change
NS.Set("ui.view", "raider")
NS.Dispatch("twinks Chorf = Anna")
assert(NS.MainOf("Chorf") == "Chorf" and has(lastMsg(), "nur Offiziere"), lastMsg())
NS.Dispatch("twinks löschen")
assert(NS.AltsInfo().n == 2 and has(lastMsg(), "nur Offiziere"), lastMsg())
NS.Set("ui.view", "officer")
-- the whole list goes after a question
NS.Dispatch("alts clear")
assert(AmisiaConfirmFrame:IsShown() and NS.AltsInfo().n == 2, "asks first")
AmisiaConfirmFrame.ok:Click()
assert(NS.AltsInfo() == nil and has(lastMsg(), "gelöscht"), lastMsg())
NS.Dispatch("twinks")
assert(has(lastMsg(), "Keine Twinks eingetragen"), lastMsg())
