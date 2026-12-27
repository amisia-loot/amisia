-- What the own character still needs for a recipe (Gear/ProfStatus.lua, F-367): each way to it, what is missing on the easiest one,
-- the recipes that are not in the game yet, the filter "Lernbar", the progress, and the reputation's name one step up (I counts from 0).
local Pr, S = NS.Prof, NS.ProfStatus
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
NS.HasData = function() return true end
local D = {
    P = { { 164, "blacksmithing" }, { 165, "leatherworking" } },
    R = { [164] = {
        "1:101:1:50:60:70:T1", "2:102:1:200:210:220:T3", "3:103:1:1:60:70:I903", "4:104:1:1:60:70:I904", "5:105:1:1:60:70:I905",
        "6:106:1:1:60:70:", "7:107:1:1:60:70:I907", "8:108:1:1:60:70:I908", "9:109:1:1:60:70:I909", "10:110:1:1:60:70:Q77",
        "11:111:1:1:60:70:I911", "12:112:1:1:60:70:A", "13:113:1:1:60:70:I913", "14:114:1:1:60:70:I914",
        "15:115:1:1:60:70:I915", "16:116:1:1:60:70:I916", "17:117:1:1:60:70:", "18:118:1:1:60:70:" },
        [165] = { "20:120:1:1:60:70:T1" } },
    I = { [903] = "3:90:59:5:V800", [904] = "4:90:0:0:D801", [905] = "5:90:0:0:V802", [907] = "7:300:59:7:", [908] = "8:90:0:0:V800",
          [909] = "9:180:59:5:V800", [911] = "11:90:0:0:F45@4A,F50@4H",
          [913] = "13:90:0:0:F60@5A,F60@5H", [914] = "14:90:0:0:Q77", [915] = "15:90:0:0:V803", [916] = "16:90:0:0:V804" },
    G = {}, V = {}, S = {}, L = {}, TR = {}, TD = {}, CAMP = {},
    N = { [800] = "Neutral|1429:1:1|", [801] = "Mob|1429:1:1|", [802] = "Horde Vendor|1429:1:1|H", [803] = "Trader|1429:1:1|", [804] = "Feast Vendor|1429:1:1|" },
    TFAC = { A = 2586, H = 2587 }, VC = { [915] = "803=i5000:8+c515:40" }, EV = { [804] = "W" },
    Q = { [77] = "A Horde Quest|10|H|802|" }, FAVOR = { currency = 1, vendor = {}, cert = {}, writ = {} },
    FN = { [59] = "Thorium Brotherhood|Thoriumbruderschaft", [2586] = "Trade Camp|Handelslager" }, LATER = { [7] = 1, [17] = 2, [18] = 3 },
    SPEC = { [9788] = "164:smith:0:200:40::8", [9787] = "164:smith:0:200:40::99" },
}
NS.Data = function(k) return k == "PROFESSIONS" and D or nil end
Pr._reset()
local side, rank, known, bags, rep, path = "A", 100, {}, {}, nil, false
NS.OwnFaction = function() return side end
Pr.Own = function() return { { skill = 164, rank = rank, max = 300 } } end
Pr.HasSnapshot = function(skill) return skill == 164 end
Pr.Known = function(spell, skill) if skill == 164 then return known[spell] == true end end
Pr.Count = function(item) return bags[item] or 0 end
Pr.SpellName = function(id) return id == 9788 and "Rüstungsschmied" or nil end
NS.ProfFavor.Known = function() return path end
local trade = 4
C_Reputation = { GetFactionDataByID = function(id)
    local st = id == 59 and rep or id == 2586 and trade
    return st and { reaction = st, name = "x" } or nil
end }
local function r(i) return Pr.Recipe(i) end
local function text(i) return (S.Text(r(i))) end

assert(S.Of(r(1)).state == "ready" and text(1) == "Jetzt lernbar: beim Lehrer.", text(1))
assert(S.Of(r(12)).way == "A" and has(text(12), "kommt mit dem Beruf"))
assert(S.Of(r(2)).state == "missing" and text(2) == "Dir fehlt noch: Rang 200 (du: 100)", text(2))
-- reputation: 5 in the data is honored (Wohlwollend), the client says 1-8; never met says so
assert(Pr.RecipeItem(903).standing == 6 and Pr.RecipeItem(904).standing == 0)
assert(text(3) == "Dir fehlt noch: Ruf Thoriumbruderschaft: Wohlwollend", text(3))
rep = 5
assert(text(3) == "Dir fehlt noch: Ruf Thoriumbruderschaft: Wohlwollend (du: Freundlich)", text(3))
assert(has(text(9), "Rang 180 (du: 100), Ruf Thoriumbruderschaft"), text(9))
rep = 6
assert(S.Of(r(3)).state == "ready" and has(text(3), "beim Händler"))
-- a drop has to be found, unless the recipe is in the bags
assert(S.Of(r(4)).state == "find" and has(text(4), "Drop"))
bags[904] = 1
assert(S.Of(r(4)).state == "ready" and has(text(4), "das Rezept liegt bei dir"), text(4))
bags[904] = nil
-- a vendor and a quest of the other side; Merchant's Favor sells it on both
assert(has(text(5), "auf der anderen Seite (Horde)") and has(text(10), "(Horde)"), text(10))
side = "H"
assert(S.Of(r(5)).state == "ready" and S.Of(r(10)).state == "ready" and has(text(10), "Quest"))
side = "A"
assert(S.Of(r(11)).state == "ready")
-- a specialisation's recipe
assert(has(text(8), "Spezialisierung Rüstungsschmied"), text(8))
path = true
assert(S.Of(r(8)).state == "ready")
path = false
-- nobody knows where from; not in the game yet, whatever else is missing; not the own profession; known
assert(S.Of(r(6)).state == "ready" or S.Of(r(6)).state == "source", S.Of(r(6)).state)
assert(S.Of(r(7)).state == "later" and has(text(7), "Noch nicht im Spiel") and not S.Learnable(r(7)))
assert(S.Of(r(20)).state == "none" and has(text(20), "nicht"))
-- what the player holds, saw or hears from the guild proves more than the data
bags[907], rep, rank = 1, 8, 300
assert(S.Of(r(7)).state == "ready" and S.Later(r(7)) == nil, "the recipe in the bags")
bags[907] = nil
local realHas = NS.Crafters.Has
NS.Crafters.Has = function(spell) return spell == 7 end
assert(S.Later(r(7)) == nil and S.Of(r(7)).state == "ready", "somebody of the guild makes it")
NS.Crafters.Has = realHas
local realSeen = Pr.Observed
Pr.Observed = function(id) return id == 907 and { vendors = { {} }, drops = {} } or realSeen(id) end
assert(S.Later(r(7)) == nil, "a vendor seen selling it")
Pr.Observed, rep, rank = realSeen, 6, 100
known[7] = true
assert(S.Of(r(7)).state == "known" and text(7) == nil, "somebody who knows it proves the list wrong")
known[7] = nil

-- Merchant's Favor has its own standing; the price is named
assert(S.Of(r(13)).state == "missing" and has(text(13), "Ruf Handelslager: Freundlich (du: Neutral)"), text(13))
trade = 5
assert(S.Of(r(13)).state == "ready" and has(text(13), "für 60 Händlergunst") and has(text(11), "für 45 Händlergunst"), text(13))
-- the own collector has seen the vendor: standing, price and season stay as the data says
Pr.Observed = function() return { vendors = { {} }, drops = {} } end
trade = 4
assert(S.Of(r(13)).state == "missing" and S.Of(r(16)).state == "find" and has(text(15), "für 8x "), text(13))
Pr.Observed, trade = realSeen, 5
-- two vendors, two prices: the lower one
D.I[915], D.VC[915] = "15:90:0:0:V804,V800,V803", "800=i5000:60,803=i5000:15"
Pr._reset()
assert(has(text(15), "für 15x "), text(15))
D.I[915], D.VC[915] = "15:90:0:0:V803", "803=i5000:8+c515:40"
Pr._reset()
-- a recipe item from a quest of the other side; a price in items; a vendor only a festival brings; nobody has ever seen it
assert(has(text(14), "auf der anderen Seite (Horde)"), text(14))
assert(S.Of(r(15)).state == "ready" and has(text(15), "für 8x ") and has(text(15), " + 40x "), text(15))
assert(S.Of(r(16)).state == "find" and has(text(16), "Winterhauchfest"), text(16))
assert(has(S.VendorNote(916, 804), "nur Winterhauchfest") and S.VendorNote(903, 800) == "" and has(S.VendorNote(915, 803), "8x "))
assert(S.Of(r(18)).state == "unsure" and has(text(18), "Mondfest"), text(18))
assert(S.Of(r(17)).state == "unsure" and has(text(17), "Unbestätigt") and not S.Learnable(r(17)))

-- the filter: everything known is met; rank alone is not enough
local got = {}
for _, e in ipairs(Pr.List(164, { learnable = true })) do got[e.recipe.spell] = true end
assert(got[1] and got[3] and got[4] and got[6] and got[11] and not (got[2] or got[5] or got[7] or got[8] or got[9] or got[10]))
-- the progress counts what is in the game
known[1] = true
local p = S.Progress(164)
assert(p.known == 1 and p.later == 1 and p.unsure == 2 and p.all == 15 and p.known + p.ready + p.find + p.source + p.missing == p.all, p.all)
assert(S.Progress(165) == nil)
print("prof status ok")

-- F-383: a recipe of a raid's trash (token K<raid key>) names the raid, counts as a drop and is no longer "no source"
D.I[904], D.LATER[4] = "4:90:0:0:Kbarrow,Khyjal", nil
Pr._reset()
local lines = {}
for _, s in ipairs(Pr.Sources(r(4))) do lines[#lines + 1] = s.text end
assert(table.concat(lines, "; ") == "Drop: Barrow Deeps (Trash); Drop: Hyjal Summit (Trash)", table.concat(lines, "; "))
assert(Pr.SourceKinds(r(4)).D and not Pr.SourceKinds(r(4)).K, "the filter Drop")
assert(S.Of(r(4)).state == "find" and has(text(4), "Drop"), text(4))
