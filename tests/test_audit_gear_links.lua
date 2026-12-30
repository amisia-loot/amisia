-- Audit 2026-12-30: Forever names the colour of an item link (|cnIQ4:): announcements still toast, /amisia wunsch still reads the priority,
-- worn items keep their quality colour. A wish changes no score, yet every page hears of it.
local Gear = NS.Gear
STUB.class, STUB.level = "WARRIOR", 60
STUB.instance = { name = "Geschmolzener Kern", type = "raid", id = 409 }

-- a small Forever data set; the client describes every item
local LINKS = {}
local function gear(id, name, loc, strength, sources, sub)
    LINKS[id] = STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID = "INVTYPE_" .. loc, 4, sub or 4
    it.stats, it.minLevel = { ITEM_MOD_STRENGTH_SHORT = strength }, 60
    if sources then
        NS.GEAR.I[id] = { loc, 4, sub or 4, 60, 4, 1, 70, 0, 0, 0 }
        for _, n in ipairs(sources) do NS.GEAR.I[id][#NS.GEAR.I[id] + 1] = n end
    end
    return LINKS[id]
end
NS.GEAR = { game = "forever", cap = 60, built = "test-wish", I = {}, Z = {},
    S = { { "X", "Geschmolzener Kern", "Ragnaros", 409, 2717, 0, 0 }, { "X", "Pechschwingenhort", "Nefarian", 469, 2677, 0, 0 } } }
Gear._reset()
gear(201, "Krone", "HEAD", 40, { 1 })
gear(202, "Gürtel der Hoffnung", "WAIST", 30, { 2 })
gear(203, "Brust", "CHEST", 50, { 1 })
gear(204, "Upgrade", "LEGS", 45, { 2 })
gear(205, "Stoffhose", "LEGS", 0, { 2 }, 1)
STUB.items[206] = { name = "Erz", quality = 1, link = STUB.link(206, "Erz", 1), equipLoc = "", classID = 7 }
LINKS[206] = STUB.items[206].link
local me = NS.BisChar()

---------------------------------------------------------------------------
local function named(link) return (link:gsub("^|c%x%x%x%x%x%x%x%x", "|cnIQ4:")) end
assert(named(LINKS[201]):find("^|cnIQ4:|Hitem:"))
NS.WishAdd(201)
local toasts = {}
local real = NS.BisToast
NS.BisToast = function(id, why, link, src) toasts[#toasts + 1] = link; return real(id, why, link, src) end
STUB.fire("CHAT_MSG_RAID_LEADER", "1. " .. named(LINKS[201]) .. " SR: Fraktur", "Vulo")
assert(#toasts == 1 and toasts[1] == named(LINKS[201]), "the announcement")
STUB.tick(200)
STUB.fire("CHAT_MSG_RAID_WARNING", "Roll auf " .. named(LINKS[201]) .. " und " .. LINKS[202], "Vulo")
assert(#toasts >= 2 and toasts[2] == named(LINKS[201]), "the raid warning")
NS.BisToast = real
NS.WishRemove(201)
NS.Dispatch("wunsch " .. named(LINKS[201]) .. " hoch Tank Set")
assert(me.wish[201].prio == 3 and me.wish[201].note == "Tank Set", "priority and note: " .. tostring(me.wish[201].note))
assert(NS.ItemKit.linkText(named(LINKS[201])) == NS.ItemKit.linkText(LINKS[201]), "the worn item's colour")
NS.WishRemove(201)

-- a wish keeps the scores
NS.BisTargets()
local best, calls = Gear.Best, 0
Gear.Best = function(o) calls = calls + 1; return best(o) end
local heard = 0
NS.Listen("BIS_CHANGED", function() heard = heard + 1 end)
local stamp, score = NS.BisStamp(), NS.BisScoreStamp()
local function wished(id)
    for _, e in ipairs(NS.BisTargets()[id == 201 and "HEAD" or "WAIST"]) do if e.id == id then return e.wished end end
end
NS.WishAdd(201)
assert(wished(201) == true, "the targets show it")
NS.WishSetPrio(201, 1)
NS.WishRemove(201)
assert(wished(201) == false)
assert(heard == 3 and NS.BisStamp() > stamp, "every change is told: " .. heard)
assert(calls == 0 and NS.BisScoreStamp() == score, "nothing scored again: " .. calls)
-- the open pages follow
for _, page in ipairs({ "planner", "gear" }) do
    NS.ShowPage(page)
    local refresh, n = NS.Refresh, 0
    NS.Refresh = function(...) n = n + 1; return refresh(...) end
    NS.WishAdd(201)
    NS.WishRemove(201)
    NS.Refresh = refresh
    assert(n >= 2, page .. " refreshes on a wish: " .. n)
end
NS.BisExclude("item", 201)
assert(NS.BisScoreStamp() > score, "an exclusion does score again")
Gear.Best = best
