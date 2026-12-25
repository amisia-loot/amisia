-- What to do now to level a profession (Gear/LevelStep.lua, F-376): one thing out of the route, the rank and the bags. Every state of the spec's
-- table on the small hand-made tailoring, the bank kept apart from the bags; then every rank of every profession of the shipped data.
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
local LS, R, Pr = NS.LevelStep, NS.ProfRoute, NS.Prof
local SKILL = 197
local rank, max, known, bags, bank = 1, 75, {}, {}, {}
Pr.Rank = function(skill) if skill == SKILL then return rank, max end end
Pr.Known = function(spell, skill) if skill == SKILL then return known[spell] == true end end
C_Item.GetItemCount = function(item, withBank) return (bags[item] or 0) + (withBank and bank[item] or 0) end
Pr.Count = function(item) return (bags[item] or 0) + (bank[item] or 0) end
local vendor = false
local function now()
    R._reset()
    return LS.State(SKILL, (R.Get(SKILL, vendor)), vendor)
end

-- the shirt's bolt is crafted first, with its own materials; the bags decide, not the bank
known[2963], known[2393] = true, true
bags[2320] = 500
local s = now()
assert(s.kind == "missing" and s.pre and s.label == "Es fehlt Material" and has(s.name, "Leinenstoffballen"), s.kind .. " " .. tostring(s.name))
assert(#s.mats == 1 and s.mats[1].item == 2589 and s.mats[1].bags == 0 and s.action.kind == "tour", "linen is missing")
assert(has(s.sub, "dann etwa") and has(s.sub, "Leinenhemd"), s.sub)
bank[2589] = 400
s = now()
assert(s.kind == "bank" and s.mats[1].bank == 400 and s.mats[1].bags == 0 and s.action == nil, "only in the bank: " .. s.kind)
bank[2589], bags[2589] = nil, 5
s = now()
assert(s.kind == "part" and s.label == "Zuerst" and has(s.name, "2 von etwa"), s.name)
bags[2589] = 400
s = now()
assert(s.kind == "craft" and s.pre and s.label == "Zuerst" and has(s.name, "x Leinenstoffballen") and s.action.kind == "open" and s.action.spell == 2963, s.name)
-- with the bolts in the bags the shirt itself, its colour and how far it goes
bags[2996], bags[2589] = 400, nil
Pr.SetRouteSkip(2963, true)   -- (the bolt itself would give the points cheaper here)
s = now()
assert(s.kind == "craft" and not s.pre and s.label == "Jetzt" and has(s.name, "noch etwa") and has(s.name, "Leinenhemd") and s.action.spell == 2393, s.name)
assert(s.tone == "orange" and has(s.sub, "sicher ein Skillpunkt") and has(s.sub, "bis Rang"), s.sub)
assert(has(s.next, "Danach: "), s.next)
Pr.SetRouteSkip(2963, false)
-- a recipe a trainer still teaches: where, for how much
rank, bags[2589] = 47, 400
known[2393] = nil
s = now()
assert(s.kind == "learn" and s.label == "Beim Lehrer lernen" and s.recipe and has(s.sub, "1"), tostring(s.kind) .. " " .. tostring(s.name))
-- the limit of the trainer's tier
rank = 75
s = now()
assert(s.kind == "trainer" and has(s.name, "Geselle lernen (bis 150)"), s.name)
-- a vendor's recipe: to buy, then in the bags to use, then in the bank
rank, max, vendor = 130, 150, true
for spell in pairs({ [3914] = 1, [3915] = 1, [3916] = 1, [3917] = 1, [3918] = 1 }) do Pr.SetRouteSkip(spell, true) end
s = now()
assert(s.kind == "buy" and has(s.name, "Rotes Leinenhemd") and has(s.sub, "Suppla Smith") and s.action.kind == "way", tostring(s.kind) .. " " .. tostring(s.name))
bags[9001] = 1
s = now()
assert(s.kind == "use" and has(s.sub, "Rechtsklick"), s.kind)
bags[9001], bank[9001] = nil, 1
assert(has(now().sub, "Bank"))
bank[9001] = nil
-- no recipe gives a point: the vendor's are offered, once
vendor = false
s = now()
assert(s.kind == "gap" and has(s.name, "kein Lehrerrezept") and s.action.kind == "vendor" and s.recipe == nil, s.kind)
Pr.SetRouteSkip(3923, true)
vendor = true
s = now()
assert(s.kind == "gap" and has(s.name, "kein planbares Rezept") and s.action == nil, s.name)
for _, r in ipairs(Pr.RouteSkipped(SKILL)) do Pr.SetRouteSkip(r.spell, false) end
-- a gap where recipes seldom give a point, one that trainer recipes follow, one that ends the way; a price not known makes no sum
local function made(steps) return { steps = steps, top = 300, start = 1 } end
local rc = Pr.Recipe(3914)
local function gap(why) return { kind = "gap", from = 10, to = 20, why = why } end
local rec = { kind = "recipe", from = 1, to = 10, recipe = rc, entry = { r = rc, parts = { { item = 2589, n = 1 } } }, times = 9, preTimes = 0, known = true, luck = 0 }
assert(has(LS.State(SKILL, made({ gap("low") })).name, "kaum noch Punkte") and has(LS.State(SKILL, made({ gap("none") })).name, "kein Lehrerrezept"))
assert(has(LS.State(SKILL, made({ rec, gap("low"), rec })).next, "von 10 bis 20 Rezepte vom Händler"), LS.State(SKILL, made({ rec, gap("low"), rec })).next)
assert(has(LS.State(SKILL, made({ rec, gap("low") })).next, "ab 10 nur noch"))
local two = { kind = "recipe", from = 1, to = 10, recipe = rc, known = false, preKnown = false, preTimes = 3, times = 9,
    entry = { r = rc, parts = {} }, preEntry = { r = Pr.Recipe(3916), parts = {} } }
local both = LS.State(SKILL, made({ two }))
assert(both.kind == "learn" and has(both.name, " und ") and not has(both.sub, Pr.Money(100)), "3916 has no price: " .. both.sub)
-- the top, no way, nothing learned
rank, max, vendor = 300, 300, false
s = now()
assert(s.kind == "top" and has(s.name, "300"), s.kind)
assert(LS.State(171, nil).kind == "none")

---------------------------------------------------------------------------
-- only a way someone shows counts at the merchant (R.Opened)
---------------------------------------------------------------------------
rank, max = 1, 75
known[2963], known[2393] = true, true
R._reset()
R.Get(SKILL, false, true)
assert(#R.Opened() == 0, "looked at by the window alone")
R.Mark(SKILL, "window", true)
assert(#R.Opened() == 1, "shown")
R.Mark(SKILL, "window", false)
assert(#R.Opened() == 0, "closed by its x")
R.Get(SKILL, false)
R.Mark(SKILL, "window", false)
assert(#R.Opened() == 1, "the page shows it still")
print("level step ok")
