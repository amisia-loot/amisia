-- The run window and its bar through fights (F-324): neither the start nor the end of a fight, a boss fight with secret
-- values, a wipe or a death closes, opens or swaps them, and nothing raises an error.
local RT, TW = NS.RunTimes, NS.RunTimer
_G.INSTANCE_RESET_SUCCESS = "%s has been reset."
local DM = { name = "Die Todesminen", type = "party", id = 36 }
STUB.roster = {}
STUB.instance = DM
STUB.fire("PLAYER_LEAVING_WORLD"); STUB.fire("PLAYER_ENTERING_WORLD")
local function combat(on)
    STUB.combat = on
    STUB.fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
combat(true); combat(false)
local F = _G.AmisiaRunTimer
local bar = F.mini
assert(F:IsShown() and not bar:IsShown(), "the first fight opens the window")

local function tickBar()
    STUB.tick(2)
    if bar:IsShown() then bar.scripts.OnUpdate(bar, 1.1) end
end
local function same(folded, where)
    tickBar()
    assert(F:IsShown() == not folded, where .. ": the window")
    assert(bar:IsShown() == folded, where .. ": the bar")
end
local function fights(folded, boss)
    for i = 1, 3 do
        combat(true); same(folded, "in the fight " .. i)
        STUB.fire("PLAYER_TARGET_CHANGED"); STUB.fire("GROUP_ROSTER_UPDATE")
        STUB.fire("PLAYER_XP_UPDATE"); STUB.fire("PLAYER_MONEY")
        combat(false); same(folded, "after the fight " .. i)
    end
    -- a wipe: no kill, the window stays; then the kill
    STUB.fire("ENCOUNTER_START", boss, "Boss", 1, 5); combat(true); same(folded, "boss")
    STUB.fire("ENCOUNTER_END", boss, "Boss", 1, 5, 0); STUB.fire("PLAYER_DEAD"); combat(false); same(folded, "wipe")
    STUB.fire("PLAYER_ALIVE"); STUB.fire("PLAYER_UNGHOST"); same(folded, "back alive")
    STUB.fire("ENCOUNTER_START", boss, "Boss", 1, 5); combat(true)
    STUB.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 2); same(folded, "restricted")
    STUB.fire("ENCOUNTER_END", boss, "Boss", 1, 5, 1); STUB.fire("BOSS_KILL", boss, "Boss"); same(folded, "the kill in combat")
    combat(false); STUB.fire("ADDON_RESTRICTION_STATE_CHANGED", 1, 0); same(folded, "after the kill")
    STUB.fire("ZONE_CHANGED"); STUB.fire("ZONE_CHANGED_INDOORS"); STUB.fire("ZONE_CHANGED_NEW_AREA"); same(folded, "another floor")
end
local encs = NS.Runs.Encounters("deadmines")
fights(false, encs[1])

-- folded and opened in the middle of a fight
combat(true)
F._right, F._top = 1300, 700
F.minBtn:Click(); same(true, "folded in combat")
combat(false); same(true, "folded, the fight over")
fights(true, encs[2])
combat(true)
bar.scripts.OnMouseDown(bar, "LeftButton"); bar:Click(); same(false, "opened in combat")
combat(false); same(false, "opened, the fight over")

-- a /reload or a loading screen in the fight keeps the bar
F.minBtn:Click(); combat(true)
STUB.fire("PLAYER_ENTERING_WORLD", false, true); same(true, "a reload in combat")
combat(false); same(true, "after it")

-- closed by its x: the next fights and floors of this run leave it closed
bar.close:Click()
combat(true); combat(false)
assert(not F:IsShown() and not bar:IsShown(), "closed stays closed after a fight")
STUB.fire("ZONE_CHANGED_NEW_AREA"); STUB.fire("PLAYER_ENTERING_WORLD")
assert(not F:IsShown() and not bar:IsShown(), "and after a new area or a loading screen")
TW.Show("deadmines")
F.CloseButton:Click()
STUB.fire("PLAYER_ENTERING_WORLD")
assert(not F:IsShown() and not bar:IsShown(), "the window's x as well")

-- the last boss with the bar: the result stays on it after the fight
TW.Show("deadmines"); F.minBtn:Click()
combat(true); STUB.fire("ENCOUNTER_END", encs[#encs], "Boss", 1, 5, 1); same(true, "the last boss")
combat(false); same(true, "the run is done")
combat(true); combat(false); same(true, "trash after the end")

-- the dungeon reset by another member, noticed only within the next entry's first fight (no target before it): the
-- window stays, the new run's clock counts from that fight
local function enter()
    for _, i in ipairs({ { name = "", type = "none", id = 0 }, { name = "Zul'Farrak", type = "party", id = 209 } }) do
        STUB.instance = i
        STUB.fire("PLAYER_LEAVING_WORLD"); STUB.fire("PLAYER_ENTERING_WORLD")
    end
end
for _, folded in ipairs({ true, false }) do
    local zone = folded and 50 or 60
    local function see(n) NS.Runs._seeCopy(("Creature-0-3110-209-%d-7267-00002E7CF2"):format(zone + n), "target") end
    enter(); see(1)
    combat(true); combat(false); same(folded, "the old copy")
    local old = RT.Live().at
    enter(); STUB.tick(60)
    combat(true); STUB.tick(5); see(2); same(folded, "a new copy within the fight")
    local l, secs = RT.Live()
    assert(l and l.at > old and secs >= 5 and secs < 30, "the new run's clock from the fight's start: " .. tostring(secs))
    combat(false); same(folded, "after that fight")
    if folded then bar.scripts.OnMouseDown(bar, "LeftButton"); bar:Click() end
end
print("run window combat ok")
