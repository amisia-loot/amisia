-- The enchant squares while the planner prepares in slices (Core/Slices.lua, D-247): the guild's crafter list is made in slices
-- too (Crafters.lua), and an enchantment one cannot have yet asks it (D-269). Lua 5.1 cannot end a slice inside a pcall, so the
-- list is made before it (E.Safe): a slot keeps its enchantments when that list takes longer than a slice, and an error is shown.
local Gear, E, S = NS.Gear, NS.Enchants, NS.Slices
STUB.class, STUB.level = "WARRIOR", 60
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.GEAR = { game = "forever", cap = 60, built = "test-ench-slices", I = {}, Z = {}, S = { { "D", "Stratholme", "Baron", nil, 329, 2017 } } }
Gear._reset()
local function gear(id, name, loc)
    STUB.item(id, name, 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_" .. loc, 4, 4, 60
    it.stats = { ITEM_MOD_STRENGTH_SHORT = 50 }
    NS.GEAR.I[id] = { loc, 4, 4, 60, 4, 1, 141, 0, 0, 0, 1 }
    return it.link
end
-- strength for the chest and the wrist, and one each that nobody can have yet (the ninth field): that one asks the crafters
NS.ENCHANT = { build = "test", built = "test", E = {
    [41] = "STRENGTH=5|0|0|Strength +5", [42] = "STAMINA=30|0|0|Stamina +30", [60] = "STRENGTH=9|0|0|Strength +9", [61] = "STRENGTH=12|0|0|Strength +12",
}, S = { "r:101:41:333:150:4:CHEST:", "r:102:42:333:300:4:CHEST::1", "r:103:60:333:150:4:WRIST:", "r:104:61:333:300:4:WRIST::1" } }
STUB.worn[5], STUB.worn[9] = gear(403, "Brust Kern", "CHEST"), gear(406, "Armschienen Kern", "WRIST")
STUB.fire("PLAYER_EQUIPMENT_CHANGED")

local now = 0
_G.debugprofilestop = function() return now end
local frames = {}
local after = C_Timer.After
C_Timer.After = function(s, fn) if s == 0 then frames[#frames + 1] = fn else after(s, fn) end end
local function run()
    local n = 0
    while #frames > 0 and n < 5000 do
        local list = frames
        frames = {}
        for _, fn in ipairs(list) do fn() end
        n = n + 1
    end
    return n
end

-- the crafter list takes two slices to make, then it stands; asked: how often
local built, asked = false, 0
NS.Crafters.Has = function()
    asked = asked + 1
    if not built then
        now = now + S.BUDGET * 2
        NS.Pause()
        now = now + S.BUDGET * 2
        NS.Pause()
        built = true
    end
    return false
end

-- in a job: the slot's data, although the list ended two slices
local got = {}
local ready = S.Run("t", "ench", function()
    for _, key in ipairs({ "CHEST", "WRIST" }) do
        local ok, res = E.Safe(key)
        got[key] = ok and res or false
    end
end, function() end)
assert(ready == false, "the list takes more than a slice")
assert(run() > 0 and built)
assert(got.CHEST and #got.CHEST.all == 1 and got.CHEST.all[1].id == 41, "the chest keeps its enchantments; the one nobody has is left out")
assert(got.WRIST and #got.WRIST.all == 1 and got.WRIST.all[1].id == 60, "the wrist too")
assert(asked >= 4, "the crafters were asked: " .. asked)

-- the page: its squares stand once it is prepared
built = false
NS.ShowPlanner()
run()
local f = NS.PageFrame("planner")
assert(built, "the page asked the crafters")
assert(f.doll.slots.CHEST.ench:IsShown() and f.doll.slots.WRIST.ench:IsShown(), "both squares are there")
assert(f.doll.slots.CHEST.ench.plus:IsShown(), "nothing on the chest: the plus")

-- an error inside is shown once and leaves the slot empty, nothing else
local shown = {}
local handler = geterrorhandler
_G.geterrorhandler = function() return function(e) shown[#shown + 1] = e end end
local real = E.ForSlot
E.ForSlot = function() error("kaputt", 0) end
local ok = E.Safe("CHEST")
assert(not ok and #shown == 1 and shown[1] == "kaputt", "shown")
E.Safe("WRIST")
assert(#shown == 1, "once")
E.ForSlot, _G.geterrorhandler = real, handler
assert(E.CardLine("CHEST"), "the slot card's line")
