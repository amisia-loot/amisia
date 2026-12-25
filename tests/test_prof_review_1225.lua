-- What the review of the module Berufe of 2026-12-25 found (F-375): a dropped main profession is no own one any more and its recipes are
-- forgotten; own crafters show once the client names the guild; a cooldown read for the first time raises no alarm; a vendor's recipe
-- that also costs tokens is no plain purchase; a specialisation's recipe is planned only for those on the path.
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
local Pr, PC, Cr = NS.Prof, NS.ProfCooldowns, NS.Crafters
STUB.player = "Vulo Sturmwind"
STUB.instance = { name = "Durotar", type = "none", id = 0 }
STUB.guild = { { name = "Vulo Sturmwind", rank = 1, online = true } }
local D = NS.DropsToday()

---------------------------------------------------------------------------
-- dropped and learned again
---------------------------------------------------------------------------
local book = { { "Alchimie", 120, 150, 171 } }
GetProfessions = function() return book[1] and 1, book[2] and 2 end
GetProfessionInfo = function(i) local p = book[i] return p[1], 1, p[2], p[3], 0, 0, p[4] end
local function saved(rank) return { rank = rank, max = 300, day = D, known = { [2663] = true } } end
AmisiaDB.prof = { chars = { ["Vulo Sturmwind"] = { [164] = saved(200), [171] = { rank = 120, max = 150, day = D, known = { [2330] = true } },
    [185] = { rank = 50, max = 75, day = D, known = {} } } } }
local c = AmisiaDB.prof.chars["Vulo Sturmwind"]
local function skills()
    local out = {}
    for _, p in ipairs(Pr.Own()) do out[#out + 1] = p.skill end
    return table.concat(out, ",")
end
assert(skills() == "171,185", "blacksmithing was dropped, cooking (no main profession) stays: " .. skills())
assert(Pr.Rank(164) == nil)
local kept = book
book = {}
assert(Pr.DropGone() == false and c[164], "an empty book says nothing (it is not loaded yet)")
book = kept
assert(Pr.DropGone() == true and c[164] == nil and c[171] and c[185], "forgotten, the others stay")
-- learned again: the old recipes do not count; a bonus of a few points is no fall
c[164] = saved(200)
book = { kept[1], { "Schmiedekunst", 190, 300, 164 } }
assert(Pr.DropGone() == false and c[164], "ten below: kept")
book[2][2] = 1
assert(Pr.DropGone() == true and c[164] == nil, "rank 1 again: forgotten")
c[185].rank, book[2] = 60, { "Kochkunst", 1, 75, 185 }
assert(Pr.DropGone() == true and c[185] == nil and c[171], "cooking begun again too (a new character of the same name)")

---------------------------------------------------------------------------
-- the own crafters once the guild has a name
---------------------------------------------------------------------------
local realInfo = GetGuildInfo
GetGuildInfo = function() return nil end
assert(#Cr.ForSpell(2330) == 0, "no guild name yet")
GetGuildInfo = realInfo
assert(#Cr.ForSpell(2330) == 1 and Cr.ForSpell(2330)[1].own, "shown as soon as the client names it")

---------------------------------------------------------------------------
-- a first reading that is ready is no news
---------------------------------------------------------------------------
NS.PROF_COOLDOWNS = { [2330] = "0:95" }
PC._reset = PC._reset or function() end
_G.IsPlayerSpell = function(id) return id == 2330 end
STUB.tick(100)
STUB.messages = {}
PC.ReadOwn()
STUB.tick(40)
for _, m in ipairs(STUB.messages) do assert(not tostring(m):find("ist bereit", 1, true), m) end

---------------------------------------------------------------------------
-- the specialisation
---------------------------------------------------------------------------
assert(NS.ProfStatus.PathKnown(2330) == nil, "no path teaches it")
print("prof review 2026-12-25 ok")
