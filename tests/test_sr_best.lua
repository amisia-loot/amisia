-- "Beste Upgrades" of the SR window (F-422, D-320): ns.RaidBest.Rank on hand-made items (the simulation's template and BiS sets of the
-- spec, worn items, bags and bank, rings, two-handers, a second item for one slot, hit over the cap, missing stats) and the window's
-- view: the best as many as there are SRs on top, the button, the kept view, hard reserves, without the module.
local Gear, RB = NS.Gear, NS.RaidBest
local function has(s, part) return type(s) == "string" and s:find(part, 1, true) ~= nil end
STUB.class, STUB.level = "WARRIOR", 60
STUB.instance = { name = "Dalaran", type = "none", id = 0 }
STUB.roster = { { name = "Vuloo", class = "WARRIOR", rank = 2 }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("GROUP_ROSTER_UPDATE")

local LINKS = {}
local function gear(id, name, loc, stats, sub, classID)
    LINKS[id] = STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID = "INVTYPE_" .. loc, classID or 4, sub or 4
    it.stats, it.minLevel, it.bind = stats, 60, 1
end
local function ap(n, hit) return { ITEM_MOD_ATTACK_POWER_SHORT = n, ITEM_MOD_HIT_RATING_SHORT = hit } end
local function dps(n) return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = n } end
NS.GEAR = { game = "forever", cap = 60, built = "test-best", I = {}, Z = {}, S = {} }
Gear._reset()
gear(901, "Alter Helm", "HEAD", ap(10)) gear(902, "Taschenhelm", "HEAD", ap(30)) gear(903, "Bankbrust", "CHEST", ap(50))
gear(911, "Raidhelm", "HEAD", ap(60)) gear(912, "Raidhelm Zwei", "HEAD", ap(58)) gear(913, "Raidbrust", "CHEST", ap(55))
gear(914, "Raidhose", "LEGS", ap(20)) gear(915, "BiS-Hose", "LEGS", ap(18)) gear(916, "Stoffhut", "HEAD", { ITEM_MOD_SPELL_POWER_SHORT = 90 }, 1)
gear(921, "Ring Stark", "FINGER", ap(40), 0) gear(922, "Ring Schwach", "FINGER", ap(10), 0) gear(923, "Raidring", "FINGER", ap(35), 0)
gear(931, "Zweihand", "2HWEAPON", dps(60), 1, 2) gear(932, "Axt", "WEAPON", dps(50), 0, 2) gear(933, "Taschenaxt", "WEAPON", dps(48), 0, 2)
gear(941, "Trefferumhang", "CLOAK", ap(0, 100), 1)
local W = NS.GEAR_WEIGHTS
W.SIM = { WARRIOR = { { name = "Furor Pre-BiS", spec = "fury", w = { AP = 5 } }, { name = "Furor BiS", spec = "fury", w = { AP = 1, HIT = 2, DPS = 10 } },
    { name = "Furor Zweihand BiS", spec = "fury", w = { AP = 1, HIT = 2, DPS = 14 } } } }
W.SETS = { WARRIOR = { { name = "Furor Pre-BiS", spec = "fury", items = { HEAD = 912 } }, { name = "Waffen BiS", spec = "dps", items = { HEAD = 912 } },
    { name = "Furor BiS", spec = "fury", items = { LEGS = 915 } } } }
NS.BisSetSpec("fury")

local function wear(slots)
    for k in pairs(STUB.worn) do STUB.worn[k] = nil end
    for slot, id in pairs(slots) do STUB.worn[slot] = LINKS[id] end
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
end
local function rank(ids, n)
    local rows = {}
    for i, id in ipairs(ids) do rows[i] = { id = id, boss = "Boss" } end
    local res = assert(RB.Rank(rows, n), "an answer")
    local out, by = {}, {}
    for i, x in ipairs(res.list) do
        out[i] = (x.rank and x.rank .. ":" or "") .. x.id
        by[x.id] = x
    end
    return table.concat(out, " "), by, res
end

---------------------------------------------------------------------------
-- against what is worn; the template with raid gear, not the pre-raid one; a cloth hat brings a warrior nothing
---------------------------------------------------------------------------
wear({ [1] = 901, [11] = 921, [12] = 922 })
local text, by, res = rank({ 911, 913, 916 }, 1)
assert(text == "1:913 911", text)
assert(by[911].gain == 50 and by[911].old == 901 and by[913].gain == 55 and by[913].old == nil, "gains " .. by[911].gain)
assert(res.sim and res.sets and res.unit == "AP" and RB.GainText(res, 50) == "+50 Angriffskraft", RB.GainText(res, 50))

-- bags and bank count as owned: the helm of the bag is what the raid's has to beat, the bank's chest leaves 5
STUB.bags = { [0] = { LINKS[902] } }
NS.BisChar().bank[903] = 1
RB.Changed()
text, by = rank({ 911, 912, 913, 923 }, 2)
assert(by[911].gain == 30 and by[911].old == 902, "against the bag's helm: " .. tostring(by[911].gain))
assert(by[913].gain == 5, "against the bank's chest")
-- a ring takes the place of the weaker one
assert(by[923].gain == 25 and by[923].old == 922, "the weaker ring")
-- the second helm (28 alone) counts less once the first is chosen: the ring comes before it
assert(text == "1:911 2:923 912 913", text)
-- what one owns already is no candidate
text = rank({ 902, 903, 911 }, 2)
assert(text == "1:911", text)

-- within a slot the BiS set decides: its trousers before the ones with more points, and once owned nothing else
text, by = rank({ 914, 915 }, 1)
assert(text == "1:915 914" and by[915].bis and not by[914].bis, text)
wear({ [1] = 901, [7] = 915 })
text = rank({ 914 }, 1)
assert(text == "", "the BiS trousers are worn: " .. text)

-- a one-hander against a two-hander: with the best partner of the bags
wear({ [16] = 931 })
text, by = rank({ 932 }, 1)
assert(text == "", "alone it loses against the two-hander: " .. text)
STUB.bags = { [0] = { LINKS[933] } }
wear({ [16] = 932 })
text, by = rank({ 931 }, 1)
local both = 10 * 50 + 10 * 48 * 0.25
assert(by[931] == nil or math.abs(by[931].gain - (600 - both)) < 0.01, "a two-hander against both hands")
-- an off-hand for which the worn two-hander goes: that one is what it replaces, the slot is not empty
wear({ [16] = 931 })
gear(934, "Nebenhand", "WEAPONOFFHAND", dps(200), 0, 2)
text, by = rank({ 934 }, 1)
assert(by[934] and by[934].slot == "OFFHAND" and by[934].old == 931, "the two-hander goes: " .. tostring(by[934] and by[934].old))

-- hit over the cap counts nothing: 1 % left of the sheet's 8 %
STUB.bags = {}
wear({})
local hitNow, hitCap = NS.BisHitNow, NS.BisHitCap
NS.BisHitNow, NS.BisHitCap = function() return 7, 0 end, function() return 8, 16 end
RB.Changed()
text, by = rank({ 941 }, 1)
local one = 2 / Gear.RatingPerPoint("HIT", 60)
assert(math.abs(by[941].gain - one) < 0.01, "one percent counts: " .. by[941].gain .. " / " .. one)
NS.BisHitNow, NS.BisHitCap = hitNow, hitCap

-- a worn item whose stats are missing is no empty slot
wear({ [1] = 901 })
local readStats, stats = Gear.ReadStats, Gear.Stats
Gear.ReadStats = function(x) if NS.ItemID(x) == 901 then return nil end return readStats(x) end
Gear.Stats = function(id) if id == 901 then return nil end return stats(id) end
RB.Changed()
text, by, res = rank({ 911, 913 }, 2)
assert(res.loading and by[911] == nil and by[913], "the helm waits: " .. text)
Gear.ReadStats, Gear.Stats = readStats, stats

-- a set token counts as the piece of the own spec
local TT = NS.TierTokens
local pieces, piece = TT.Pieces, TT.Piece
TT.Pieces = function(id) if id == 990 then return { { id = 911, class = "WARRIOR", list = {} } } end return pieces(id) end
TT.Piece = function(id, class, spec) if id == 990 then return class == "WARRIOR" and { id = 911 } or nil end return piece(id, class, spec) end
RB.Changed()
text, by = rank({ 990 }, 1)
assert(text == "1:990" and by[990].item == 911, text)
TT.Pieces, TT.Piece = pieces, piece

---------------------------------------------------------------------------
-- the window
---------------------------------------------------------------------------
local R = NS.SRRound
wear({ [1] = 901, [11] = 921, [12] = 922 })
NS.BisChar().bank[903] = nil
RB.Changed()
local loot = { bosses = { { name = "Erster", items = { 911, 912 } }, { name = "Zweiter", items = { 914, 915, 923 } } }, trash = { 913 }, recipes = {}, all = {}, piece = {} }
for _, id in ipairs({ 911, 912, 913, 914, 915, 923 }) do loot.all[id] = true end
R.Loot = function() return loot end
R.Window.ShowStart()
local s = _G.AmisiaSRRoundStart
s.raid:SetValue("barrow")
s.go:Click()
local F = _G.AmisiaSRRoundFrame
assert(F.best:IsShown() and not F.filter:IsShown(), "the button also over the own SRs")
F.best:Click()
assert(F.best.lit and AmisiaDB.settings.srBest == true and F.filter:IsShown(), "the view, kept")
local function shown()
    local out = {}
    for i, e in ipairs(F.items.items) do out[i] = (e.best.rank and e.best.rank .. ":" or "") .. e.id end
    return table.concat(out, " ")
end
assert(shown() == "1:913 2:911 912 923 914 915" or shown() == "1:913 2:911 912 923 915 914", shown())
local r = F.items.rows[1]
assert(has(r.name:GetText(), "1.") and has(r.who:GetText(), "+55 Angriffskraft") and has(r.who:GetText(), "Trash"), r.who:GetText())
assert(F.items.rows[1].dim == 1 and F.items.rows[3].dim < 1, "the best two bright, the others dimmed")
-- reserved from here: the row stays, the suggestion too
r.act:Click()
assert(NS.ReservedBy(913)[1] == "Vuloo" and F.items.items[1].id == 913 and F.items.rows[1].act.label:GetText() == "Zurücknehmen", "reserved")
-- the tooltips
F.items.rows[2]:GetScript("OnEnter")(F.items.rows[2])
F.best:GetScript("OnEnter")(F.best)
F.best:GetScript("OnLeave")(F.best)
-- a hard reserve is no suggestion
AmisiaDB.softres.hard = { [911] = true }
R.Window.Refresh()
assert(not has(shown(), "911"), "the hard reserve is out: " .. shown())
AmisiaDB.softres.hard = {}
-- another view forgets it; the button goes back to the list before
F.best:Click()
assert(not F.best.lit and AmisiaDB.settings.srBest == nil and #F.items.items == 1, "back to the own SRs")
F.best:Click()
F.cats.rows[5]:Click()
assert(AmisiaDB.settings.srBest == nil and F.items.items[1].best == nil, "a boss")
-- the class filter leaves the view
F.best:Click()
F.own:Click()
assert(not F.best.lit and F.items.items[1].best == nil, "the class filter works on the boss's list")
F.cats.rows[1]:Click()
F.best:Click()
F.own:Click()
assert(F.items.items[1].best == nil and #F.items.items > 1 and F.own:IsShown(), "from the own SRs: the first boss")
-- without the module Ausrüstung: no button, no entry
F.best:Click()
NS.RaidBest = nil
R.Window.Refresh()
assert(not F.best:IsShown() and F.cats.items[3].kind == "head" and #F.items.items == 1, "without the module")
print("sr best ok")
