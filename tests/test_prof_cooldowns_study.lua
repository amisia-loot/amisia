-- F-258 (D-191): Dedicated Study, a cooldown spell that is no recipe ("category:hours:s"), is a line of the own
-- characters that know it (IsPlayerSpell), named by the client, never sent to the guild and dropped when heard;
-- the own lines name what their recipe lacks (PROF_CD_REAGENTS against the bags and bank, an alt's as it saved
-- them) in the login line, the alert and on the tab, nothing when all is there or the counts are unknown.
local PC = NS.ProfCooldowns
-- the chat lines as they read, without symbols and colours (the symbols: below the login line in test_prof_cooldowns.lua)
local function plain(text) return type(text) == "string" and text:gsub("|T.-|t ?", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or text end
local function has(text, part) return type(text) == "string" and plain(text):find(part, 1, true) ~= nil end
local function said(part)
    local n = 0
    for _, m in ipairs(STUB.messages) do if has(m, part) then n = n + 1 end end
    return n
end
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
STUB.player = "Vulo Sturmwind"
STUB.guild = { { name = "Vulo Sturmwind", rank = 1, online = true }, { name = "Anna Amboss", rank = 3, online = true } }
STUB.fire("GUILD_ROSTER_UPDATE")
_G.GetRealmName = function() return "Kargath" end
STUB.instance = { name = "Durotar", type = "none", id = 0 }
local getName = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) if id == 1225469 then return "Hingebungsvolles Studium" end return getName(id) end

NS.PROF_COOLDOWNS = { [3321] = "310:47", [2330] = "0:95", [1225469] = "2615:23:s" }
NS.PROF_CD_REAGENTS = { [3321] = "2840:4,2880:1", [2330] = "2447:1" }
STUB.item(2840, "Kupferbarren", 1)
STUB.item(2880, "Schwaches Flussmittel", 1)
local playerSpells = { [1225469] = true }
_G.IsPlayerSpell = function(id) return playerSpells[id] == true end
local CD = {}
C_Spell.GetSpellCooldown = function(id)
    local c = CD[id]
    if not c then return { startTime = 0, duration = 0, isEnabled = true, modRate = 1 } end
    return { startTime = c[1], duration = c[2], isEnabled = true, modRate = 1 }
end

---------------------------------------------------------------------------
-- the data: a line of its own, the client's name, self only
---------------------------------------------------------------------------
local c, h, own = PC.Info(1225469)
assert(c == 2615 and h == 23 and own == true, "category, hours, self only")
assert(select(3, PC.Info(3321)) == false and not PC.SelfOnly(3321), "a recipe is shared")
assert(PC.SelfOnly(1225469) and PC.Group(1225469) == "c2615", "its own line")
assert(PC.Label(1225469) == "Hingebungsvolles Studium", "named by the client")
NS.PROF_COOLDOWNS[4711] = "2615:23:x"
assert(PC.Info(4711) == nil, "a bad mark: no cooldown")
NS.PROF_COOLDOWNS[4711] = nil

---------------------------------------------------------------------------
-- reading: known by IsPlayerSpell, the client's time
---------------------------------------------------------------------------
STUB.tick(5000)
AmisiaDB.prof = { chars = {} }
CD[1225469] = { STUB.clock - 3600, 23 * 3600 }
local t0 = time()
assert(PC.ReadOwn() == true)
local e = AmisiaDB.prof.cd["Vulo Sturmwind"]
assert(e[1225469] == t0 + 22 * 3600, "22 hours left: " .. tostring(e[1225469] and e[1225469] - t0))
local own1 = PC.Own()
assert(#own1 == 1 and own1[1].lines[1].label == "Hingebungsvolles Studium", "the line on the tab")

-- never sent: no field for it; a message naming it is dropped whole
assert(PC._sendSpell("c2615", 1225469) == nil, "not sent")
local f = PC.Fields()
assert(f == nil or not has(table.concat(f, " "), "1225469"), "no field: " .. tostring(f and table.concat(f, " ")))
assert(PC.Take("Anna Amboss", { "1", "Anna Amboss:1225469=100" }) == 0, "heard: dropped")
assert(PC.Take("Anna Amboss", { "1", "Anna Amboss:2330=100,1225469=100" }) == 0, "the whole message")
assert(PC.Take("Anna Amboss", { "1", "Anna Amboss:2330=100" }) == 1, "a recipe still taken")

---------------------------------------------------------------------------
-- the missing materials
---------------------------------------------------------------------------
-- the played character: 1 bar in the bank, no flux -> 3 bars and 1 flux missing
STUB.bank[2840] = 1
e[3321], e[1225469] = t0 - 10, t0 - 10
local m = PC.Missing("Vulo Sturmwind", 3321)
assert(#m == 2 and m[1].item == 2840 and m[1].have == 1 and m[1].need == 4, "have / need")
local miss = PC.MissingText("Vulo Sturmwind", 3321)
assert(miss == "Es fehlt: 3× Kupferbarren, 1× Schwaches Flussmittel", miss)
assert(PC.MissingText("Vulo Sturmwind", 1225469) == nil, "no reagents: nothing")
-- the login line names it beside the line
local line = PC.LoginLine()
assert(has(line, "Transmutation (Vulo Sturmwind; Es fehlt: 3× Kupferbarren, 1× Schwaches Flussmittel)"), line)
assert(has(line, "Hingebungsvolles Studium (Vulo Sturmwind)"), line)
-- all there: nothing
STUB.bank[2840], STUB.bank[2880] = 4, 1
assert(#PC.Missing("Vulo Sturmwind", 3321) == 0 and PC.MissingText("Vulo Sturmwind", 3321) == nil, "all there")
STUB.bank[2840], STUB.bank[2880] = nil, nil

-- an alt: from what it saved; an item it counts but has none of is 0, an item it never counted unknown
AmisiaDB.prof.cd["Kim Zweit"] = { realm = "Kargath", faction = "A", [2330] = t0 - 10 }
AmisiaDB.prof.bags = { ["Kim Zweit"] = { realm = "Kargath", faction = "A", items = {}, track = { 2447 } } }
assert(PC.MissingText("Kim Zweit", 2330) == "Es fehlt: 1× Item 2447", PC.MissingText("Kim Zweit", 2330))
assert(NS.ItemNameMissed[2447], "asked for: the page is filled again when the name comes")
AmisiaDB.prof.bags["Kim Zweit"].items[2447] = 3
assert(PC.MissingText("Kim Zweit", 2330) == nil, "the alt has it")
AmisiaDB.prof.bags["Kim Zweit"] = { items = {}, track = {} }
assert(PC.Missing("Kim Zweit", 2330) == nil, "never counted: unknown, no claim")
AmisiaDB.prof.bags = nil
assert(PC.Missing("Kim Zweit", 2330) == nil, "no bags saved: unknown")

-- the alert names it
e[3321] = time() + 5
STUB.tick(10)
assert(said("Transmutation ist bereit (Vulo Sturmwind). Es fehlt: 4× Kupferbarren, 1× Schwaches Flussmittel.") == 1,
    "the alert names what is missing (nothing in the bank now)")
assert(said("Hingebungsvolles Studium ist bereit (Vulo Sturmwind).") == 1, "the study alerts like the others")
print("prof cooldowns study ok")

---------------------------------------------------------------------------
-- a passing "ready" of the client never moves a stored ready-from hours ahead (user 2026-12-05: "Engagiertes
-- Studium ist bereit" with 7 hours left)
---------------------------------------------------------------------------
STUB.tick(10)
local t1 = time()
AmisiaDB.prof.cd["Vulo Sturmwind"][1225469] = t1 + 7 * 3600
CD[1225469] = nil   -- the client answers start 0, duration 0
PC.ReadOwn()
assert(AmisiaDB.prof.cd["Vulo Sturmwind"][1225469] == t1 + 7 * 3600, "7 hours stay")
assert(PC.CheckAlerts() == 0, "no alert")
-- isEnabled false: the client says nothing (an active spell's cooldown has not begun)
local keepCD = C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown = function() return { startTime = 0, duration = 0, isEnabled = false, modRate = 1 } end
assert(PC.Remaining(1225469) == nil, "isEnabled false: no answer")
C_Spell.GetSpellCooldown = keepCD
-- close to the stored time the client's "ready" counts
AmisiaDB.prof.cd["Vulo Sturmwind"][1225469] = t1 + 120
PC.ReadOwn()
assert(AmisiaDB.prof.cd["Vulo Sturmwind"][1225469] == t1, "2 minutes early: ready now")
-- a longer answer of the client still wins
CD[1225469] = { STUB.clock, 23 * 3600 }
PC.ReadOwn()
assert(AmisiaDB.prof.cd["Vulo Sturmwind"][1225469] == time() + 23 * 3600, "cast again: 23 hours")
print("prof cooldowns study: early ready ok")
