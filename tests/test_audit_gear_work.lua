-- Audit 2026-12-30: work only when it is needed: the play style "Jetzt holbar" follows standings, not every point of reputation; the
-- targets after a hover are made in slices and an error in them is said; the character sheet waits on one timer; the slot card takes late names.
local Gear = NS.Gear
STUB.class, STUB.level, STUB.faction = "WARRIOR", 60, "Alliance"
local W0 = NS.GEAR_WEIGHTS
NS.GEAR = { built = "audit", cap = 60, Z = {}, S = { { "V", "H", 1429, "" } }, I = {}, ST = {} }
local function weights(model, block, class)
    class = class or "WARRIOR"
    NS.GEAR_WEIGHTS = { brackets = { 60 }, order = { class }, ratings = W0.ratings, specs = { [class] = {
        { key = "fury", name = "Furor", role = "dps", unit = "AP", why = "T", p = { block = block },
          all = { AP = 1, STR = 2, HIT = 15, DPS = 10, OHDPS = 0.5 } } } } }
end
weights()
NS.BIS = {}
local LINKS = {}
local function item(id, loc, classID, sub, stats)
    LINKS[id] = STUB.item(id, "Item " .. id, 3)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.stats, it.minLevel = "INVTYPE_" .. loc, classID, sub, stats, 60
    NS.GEAR.I[id] = { loc, classID, sub, 60, 3, 1, 60, 0, classID == 2 and 2.6 or 0, 0, 1 }
end
local function wear(t)
    STUB.worn = {}
    for inv, id in pairs(t) do STUB.worn[inv] = LINKS[id] end
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
    STUB.tick(1)
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end
item(101, "HEAD", 4, 4, { ITEM_MOD_STRENGTH_SHORT = 20 })
item(102, "HEAD", 4, 4, { ITEM_MOD_STRENGTH_SHORT = 10 })
NS.GEAR.RP = { [101] = 725 }   -- faction 72, standing 5
Gear._reset()
NS.BisBump()
wear({})

-- reputation
local standing = 5
_G.C_Reputation = { GetFactionDataByID = function(id) return { reaction = standing, name = "Sturmwind" } end }
NS.PlayStyle.Set("now", true)
assert(NS.BisTargets().HEAD[1].id == 102, "101 asks for a standing not reached")
local heard = 0
NS.Listen("BIS_CHANGED", function(kind) if kind == "style" then heard = heard + 1 end end)
local function kill() STUB.fire("UPDATE_FACTION"); STUB.tick(1.5) end
kill()
heard = 0
kill()
kill()
assert(heard == 0, "points without a new standing change nothing: " .. heard)
standing = 6
kill()
assert(heard == 1 and NS.BisTargets().HEAD[1].id == 101, "a new standing does")
NS.PlayStyle.Clear()

-- the targets after a hover over an item that is no upgrade
wear({ [1] = 101 })
local function hover() NS.BisBump(); NS.BisTooltipLines(LINKS[102]); assert(not NS.BisTargetsCached()); STUB.tick(5) end
hover()
assert(NS.BisTargetsCached(), "made after the hover")
local pause, sliced = NS.Pause, false
NS.Pause = function() sliced = sliced or NS.Slices.Running("bisWarm") ~= nil; return pause() end
hover()
assert(sliced, "as a job in slices")
NS.Pause = pause
local best, report, said = Gear.Best, NS.ReportError, {}
Gear.Best = function() error("kaputt") end
NS.ReportError = function(e) said[#said + 1] = tostring(e) end
hover()
assert(#said == 1 and said[1]:find("kaputt", 1, true), "an error is reported once: " .. #said)
Gear.Best, NS.ReportError = best, report
hover()
assert(NS.BisTargetsCached(), "and the next hover works again")

-- the character sheet
NS.GEAR_WEIGHTS = W0
UnitStat = function() return 100, 120, 20, 0 end
NS.Model.MarkDirty()
NS.BisBump()
STUB.tick(3)
NS.UpgradeOf(101)
STUB.tick(3)
local reads = NS.Model.SheetCount()
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
STUB.tick(0.05)
local after, n = C_Timer.After, 0
C_Timer.After = function(...) n = n + 1; return after(...) end
for _ = 1, 50 do NS.UpgradeOf(101) end
C_Timer.After = after
assert(n <= 1, "timers: " .. n)
STUB.tick(1)
assert(NS.Model.SheetCount() == reads + 1, "read once: " .. NS.Model.SheetCount() - reads)

-- the slot card
local name = STUB.items[101].name
STUB.items[101].name = nil
local info = C_Item.GetItemInfo
C_Item.GetItemInfo = function(x) if tostring(x):find("101") and not STUB.items[101].name then return nil end return info(x) end
local ii = NS.ItemInfo
local card = NS.ShowSlotCard("HEAD")
local function shows() for _, r in ipairs(card.rows) do if r.e and r.e.id == 101 then return r.name:GetText() end end end
if not ii(101) then
    STUB.items[101].name = "Später Helm"
    STUB.fire("GET_ITEM_INFO_RECEIVED", 101, true)
    STUB.tick(1)
    assert(shows():find("Später Helm", 1, true), "the late name: " .. tostring(shows()))
else
    error("the stub still names the item")
end
card:Hide()
STUB.items[101].name = name
C_Item.GetItemInfo = info
_G.C_Reputation, UnitStat = nil, nil
