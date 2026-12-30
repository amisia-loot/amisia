-- Audit 2026-12-30: a price seen again after "sold out" on the same day is on offer again, also when it is the same price.
local A, N, R, Pr = NS.AhPrices, NS.ProfNeeds, NS.ProfRoute, NS.Prof
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
STUB.faction = "Alliance"
local none = function() return false end
C_Spell = { GetSpellName = function(id) return "Rezept " .. id end, GetSpellDescription = function() return "" end }
NS.PROFESSIONS = { built = "2026-12-24", client = "1.60.1.1", source = "abc", P = { { 197, "tailoring" } },
    R = { [197] = { "5001:6001:1:1:300:310:A", "5002:6002:1:1:300:310:A" } }, I = {},
    G = { [5001] = "2589:10,2320:1", [5002] = "2592:1" }, N = { [90001] = "Händlerin|1429:4000:4000|A" }, Q = {}, TR = {},
    V = { [2320] = "10:90001" }, S = { [2589] = 5, [2592] = 5 }, SP = {}, CD = {}, ST = {}, STN = {} }
Pr._reset()
R._reset()
local day, bags = 20000, {}
assert(not A.Note(2589, 100) and AmisiaDB.prices == nil, "a realm nobody names keeps nothing")
GetRealmName = function() return "Forever" end
time = function() return day * 86400 + 100 end
R.Have = function(item) return bags[item] or 0 end
Pr.Count = function(item) return bags[item] or 0 end

R.Tradable = function() return true end
A.Note(2589, 100)
A.Note(2589, 0)
assert(select(3, A.Last(2589)) == true and A.RecipePrice(2589) == nil)
local st = A.Stamp()
A.Note(2589, 100)
local copper, _, gone = A.Last(2589)
assert(copper == 100 and not gone and A.RecipePrice(2589) == 100 and A.Stamp() == st + 1, "on offer again")
A.Note(2589, 100)
assert(A.Stamp() == st + 1, "the same again changes nothing")
print("audit profroute prices ok")
