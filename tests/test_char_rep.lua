--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
-- [id] = { name, reaction, low, high, at }; listed: what the client's window shows
STUB.fac = { [72] = { "Sturmwind", 5, 3000, 9000, 3400 }, [529] = { "Argentumdämmerung", 4, 0, 3000, 120 }, [609] = { "Zirkel des Cenarius", 4, 0, 3000, 0 },
    [87] = { "Blutsegelbukaniere", 1, -42000, -6000, -41800 }, [76] = { "Orgrimmar", 1, -42000, -6000, -42000 }, [9001] = { "Neue Leute", 6, 9000, 21000, 9001 },
    [21] = { "Beutebucht", 4, 0, 3000, 500 }, [92] = { "Gelkis", 4, 0, 3000, 2150 }, [749] = { "Hydraxianer", 8, 42000, 42000, 42999 } }
STUB.listed = { { isHeader = true, factionID = 1118 }, { factionID = 72 }, { factionID = 87 }, { factionID = 9001 } }
C_Reputation = {
    GetNumFactions = function() return #STUB.listed end,
    GetFactionDataByIndex = function(i) return STUB.listed[i] end,
    GetFactionDataByID = function(id)
        local f = STUB.fac[id]
        return f and { factionID = id, name = f[1], reaction = f[2], currentReactionThreshold = f[3], nextReactionThreshold = f[4], currentStanding = f[5] } or nil
    end,
}
STUB.coin = { [1792] = { "Ehre", 7753 }, [3402] = { "Händlergunst", 90 }, [3485] = { "Marke", 0 }, [77] = { "Kontomünze", 5, true } }
STUB.coinList = { { isHeader = true, currencyID = 0 }, { currencyID = 1792 }, { currencyID = 3485 }, { currencyID = 77 } }
C_CurrencyInfo = {
    GetCurrencyListSize = function() return #STUB.coinList end,
    GetCurrencyListInfo = function(i) return STUB.coinList[i] end,
    GetCurrencyInfo = function(id) local c = STUB.coin[id]; return c and { name = c[1], quantity = c[2], iconFileID = 5, isAccountWide = c[3] or false } or nil end,
}
local now = math.floor(time())
AmisiaDB = { chars = { v = 2, list = {
    ["Vulo Lager"] = { at = now, class = "WARRIOR", level = 60, realm = "Immerwacht", coins = "3402:12,77:5,x", reps = "72:7:100:21000,529:9:1:2,21:5:10:6000" },
} } }
]]
-- Reputation and currencies of the own characters (F-402, D-308, Gear/CharRep.lua, the page charrep): what is read (listed, folded away, known from another
-- character, never met), when, secret values, the rows and sums, the page with its pictures.
local C = NS.Chars
local ME = STUB.player
local function e() return AmisiaDB.chars.list[ME] end
local function settle() STUB.tick(6) end
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
settle()
local reps = C.Reps(e())
assert(reps[72][1] == 5 and reps[72][2] == 400 and reps[72][3] == 6000, e().reps)
assert(reps[529][2] == 120 and reps[749][1] == 8, "folded away, asked for by number")
assert(reps[87][1] == 1 and reps[87][2] == 200 and reps[9001][1] == 6, "listed")
assert(not reps[609] and not reps[76] and not reps[21], "no progress, an enemy never listed, one never met at its start")
assert(reps[92][2] == 2150, "beyond its start")
local coins = C.Coins(e())
assert(coins[1792] == 7753 and coins[3402] == 90 and coins[77] == 5 and not coins[3485], "listed, known from another one, none: " .. e().coins)
-- the saved texts
assert(AmisiaDB.chars.list["Vulo Lager"].coins == "3402:12,77:5" and not C.Reps(AmisiaDB.chars.list["Vulo Lager"])[529], "a standing of 9 is none")

-- changes are gathered, never in combat; a listed one stays known when its head is folded
local asked, byID = 0, C_Reputation.GetFactionDataByID
C_Reputation.GetFactionDataByID = function(id) if id == 72 then asked = asked + 1 end return byID(id) end
STUB.listed = {}
STUB.fac[72][5] = 3500
STUB.combat = true
for _ = 1, 20 do STUB.fire("UPDATE_FACTION") end
settle()
assert(asked == 0 and C.Reps(e())[72][2] == 400)
STUB.combat = false
STUB.fire("PLAYER_REGEN_ENABLED"); settle()
assert(asked == 1 and C.Reps(e())[72][2] == 500 and C.Reps(e())[87], "after the fight, once: " .. asked)
STUB.fire("PLAYER_REGEN_ENABLED"); settle()
assert(asked == 1, "nothing changed: not read")
-- a secret value keeps the old one; no answer at all too
STUB.fac[72][5] = 3777.5
STUB.secret[3777.5] = true
STUB.coin[1792][2] = 8888.5
STUB.secret[8888.5] = true
STUB.fire("UPDATE_FACTION"); STUB.fire("CURRENCY_DISPLAY_UPDATE"); settle()
assert(C.Reps(e())[72][2] == 500 and C.Coins(e())[1792] == 7753)
STUB.fac[72][5], STUB.coin[1792][2] = 3500, 7753
local old = e().reps
C_Reputation.GetFactionDataByID = function() return nil end
STUB.fire("UPDATE_FACTION"); settle()
assert(e().reps == old)
-- no answer is asked again, not for ever
local calls = 0
C_Reputation.GetFactionDataByID = function(id) if id == 72 then calls = calls + 1 end end
STUB.fire("UPDATE_FACTION"); STUB.tick(60)
assert(calls >= 1 and calls <= 4, calls)
C_Reputation.GetFactionDataByID = byID
STUB.coin[3402][2] = 0
STUB.fire("CURRENCY_DISPLAY_UPDATE"); settle()
assert(not C.Coins(e())[3402], "spent")
STUB.coin[3402][2] = 90
STUB.fire("CURRENCY_DISPLAY_UPDATE"); settle()

-- the page: the furthest faction first, the standings in the columns, the numbers in the tooltip
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
NS.ShowPage("charrep")
local f = NS.PageFrame("charrep")
local function row(name) for _, r in ipairs(f.list.rows) do if r.item and r:IsShown() and r.item.name == name then return r end end end
assert(f.list.items[1].name == "Hydraxianer" and f.list.items[#f.list.items].name == "Blutsegelbukaniere", f.list.items[1].name)
local col = {}
for i = 1, 2 do col[plain(f.heads["c" .. i].label:GetText())] = i end
assert(col["Vulo Lager"] == 1 and col[ME] == 2 and not f.next:IsShown(), "the higher level first")
local r = row("Sturmwind")
assert(plain(r.cells[1].text:GetText()) == "Respektvoll" and plain(r.cells[2].text:GetText()) == "Freundlich" and plain(row("Neue Leute").cells[1].text:GetText()) == "-")
local lines = {}
local add = GameTooltip.AddLine
GameTooltip.AddLine = function(_, s) lines[#lines + 1] = plain(s) end
r.cells[2]:GetScript("OnEnter")(r.cells[2])
row("Neue Leute").cells[1]:GetScript("OnEnter")(row("Neue Leute").cells[1])
GameTooltip.AddLine = add
local text = table.concat(lines, "\n")
assert(text:find("Freundlich 500 / 6.000", 1, true) and text:find("Noch kein Ruf bei dieser Fraktion.", 1, true), text)
f.tabs.buttons.coins:Click()
assert(f.heads.first.label:GetText() == "Währung" and plain(row("Händlergunst").sum:GetText()) == "102" and plain(row("Ehre").sum:GetText()) == "7.753")
assert(plain(row("Kontomünze").sum:GetText()) == "5", "one amount for the whole account is not added up")
f.heads.c1:Click()
assert(NS.CurrentPage() == "characters" and C.Chosen() == "Vulo Lager")
-- the same in one character's details
local d = NS.PageFrame("characters").detail
d.tabs.buttons.rep:Click()
local seen = {}
for _, x in ipairs(d.lines.rows) do if x.item and x:IsShown() then seen[#seen + 1] = plain(x.text:GetText()) .. "=" .. plain(x.right:GetText()) end end
text = table.concat(seen, ",")
assert(text == "Währungen=,Händlergunst=12,Kontomünze=5,Ruf=,Sturmwind=Respektvoll,Beutebucht=Freundlich", text)
-- nothing known: an explanation
for _, x in pairs(AmisiaDB.chars.list) do x.reps, x.coins = nil, nil end
C.Touch()
NS.ShowPage("charrep")
assert(f.empty:IsShown() and #f.list.items == 0 and not f.heads.first:IsShown())
print("char rep ok")
