-- The recipe tooltip's own characters (F-400, D-306, Gear/RecipeOwners.lua): who knows it, can learn it, later, not read yet; no profession, a hidden
-- and a forgotten one; only recipes, only out of combat while the data is not loaded, the switch.
local parts = {}
do
    local keep = NS.OnItemTooltip
    NS.OnItemTooltip = function(key, fn) if key == "recipeowners" then parts[#parts + 1] = fn end end
    assert(loadfile(ADDON_DIR .. "/../Amisia_Professions/Gear/RecipeOwners.lua"))("Amisia_Professions", NS)
    NS.OnItemTooltip = keep
end
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
local O = NS.RecipeOwners
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function tip(id)
    local out = {}
    local said = parts[1]({ AddLine = function(_, s) out[#out + 1] = plain(s) end }, nil, id)
    assert(said == (#out > 0))
    return table.concat(out, "\n")
end
STUB.items[3609] = { name = "Pläne", link = "x", quality = 1, classID = 9, equipLoc = "" }
STUB.items[2840] = { name = "Kupferbarren", link = "x", quality = 1, classID = 7, equipLoc = "" }
local t = math.floor(time())
local function acc(profs, class) return { at = t, class = class or "MAGE", level = 20, profs = profs } end
AmisiaDB.account = { v = 1, chars = { ["Anna Kann"] = acc("164:120:150"), ["Bert Kennt"] = acc("164:90:150"), ["Cora Wenig"] = acc("164:5:75"),
    ["Dora Ungelesen"] = acc("164:60:75"), ["Emil Anders"] = acc("171:300:300"), ["Fritz Versteckt"] = acc("164:200:225"), ["Gerd Verlernt"] = acc("171:1:75") } }
AmisiaDB.prof = { chars = { ["Anna Kann"] = { [164] = { rank = 120, known = {} } }, ["Bert Kennt"] = { [164] = { rank = 90, known = { [3321] = true } } },
    ["Cora Wenig"] = { [164] = { rank = 5, known = {} } }, ["Fritz Versteckt"] = { [164] = { rank = 200, known = {} } },
    ["Gerd Verlernt"] = { [164] = { rank = 200, known = { [3321] = true } } } } }
NS.GuildCharsReadOwn()
NS.Chars.SetHidden("Fritz Versteckt", true)
local got = tip(3609)
assert(got == "Kennt schon: Bert Kennt\nKann es lernen: Anna Kann (120)\nSpäter, ab 10: Cora Wenig (5)\nSkill reicht, Rezepte noch nicht gelesen: Dora Ungelesen", got)
-- more names than fit
for i = 1, 9 do
    local n = "Zusatz " .. string.char(64 + i)
    AmisiaDB.account.chars[n] = acc("164:50:75")
    AmisiaDB.prof.chars[n] = { [164] = { rank = 50, known = {} } }
end
NS.GuildCharsReadOwn()
assert(tip(3609):find("Anna Kann (120), Zusatz A (50), Zusatz B (50), Zusatz C (50), Zusatz D (50), Zusatz E (50), +4", 1, true), tip(3609))
-- no recipe, an unknown one, the switch, a fight before the data is there
assert(tip(2840) == "" and #O.Lines(999999) == 0)
NS.Set("prof.recipeOwners", false)
assert(tip(3609) == "")
NS.Set("prof.recipeOwners", true)
local loaded = NS.DataLoaded
NS.DataLoaded = function() return false end
STUB.combat = true
assert(tip(3609) == "", "the data is not loaded in a fight")
STUB.combat = false
assert(tip(3609) ~= "")
NS.DataLoaded = loaded
print("recipe owners ok")
