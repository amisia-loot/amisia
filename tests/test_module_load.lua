-- The core and its modules load as addons of their own (F-202, D-128, D-130; F-228, D-158): one namespace
-- through the modules' Module.lua, the bodies after the ADDON_LOADED of the core and of every module that
-- will load (core, then the modules), PLAYER_LOGIN when something still waits, a module the client loads late, a module
-- without the core. tests/run.py loaded the real addon as the client does (a namespace per folder, one
-- ADDON_LOADED per addon); the small worlds below load Locales/Locale.lua and the Module.lua files again,
-- each with a core namespace of its own.
local function same(a, b) return table.concat(a, ",") == table.concat(b, ",") end

---------------------------------------------------------------------------
-- the real load: one namespace, every module there
---------------------------------------------------------------------------
assert(_G.AmisiaCore == NS, "the core offers its namespace")
assert(NS.ADDON == "Amisia" and NS.HasModule("gear") and NS.HasModule("dungeons") and NS.HasModule("talents")
    and NS.HasModule("quests") and NS.HasModule("characters") and NS.HasModule("professions")
    and NS.HasModule("auras"), "the modules loaded")
assert(type(NS.AddAward) == "function" and type(NS.Gear) == "table" and type(NS.Sessions) == "function",
    "what the core's and the modules' files define stands in the core's namespace")
assert(NS.OwnAddon("Amisia") and NS.OwnAddon("Amisia_Gear") and NS.OwnAddon("Amisia_Dungeons") and NS.OwnAddon("Amisia_Talents")
    and NS.OwnAddon("Amisia_Quests") and NS.OwnAddon("Amisia_Characters") and NS.OwnAddon("Amisia_Professions")
    and NS.OwnAddon("Amisia_Auras"), "Amisia's addons")
assert(not NS.OwnAddon("Amisia_Raid"), "the raid part is the core's (F-228)")
assert(not NS.OwnAddon("Blizzard_Calendar") and not NS.OwnAddon(nil), "not Amisia's")
assert(same(NS.OwnAddons(), { "Amisia", "Amisia_Gear", "Amisia_Dungeons", "Amisia_Talents", "Amisia_Quests", "Amisia_Characters", "Amisia_Professions", "Amisia_Auras" }), table.concat(NS.OwnAddons(), ","))
assert(NS.HasData("GEAR") and NS.HasData("QUEST_DATA"), "the gear module's Data/* registered in the core")

-- a module's ADDON_LOADED handler added after the core started gets the core's event once (ns.LateLoaded)
local late = {}
NS.OnEvent("ADDON_LOADED", function(name) late[#late + 1] = name end)
NS.LateLoaded()
NS.LateLoaded()
assert(same(late, { "Amisia" }), table.concat(late, ","))
-- the bodies ran at PLAYER_LOGIN: the handlers get it once, the client's delivery after it is dropped
local logins = 0
NS.OnEvent("PLAYER_LOGIN", function() logins = logins + 1 end)
NS.LoginLoaded()
STUB.fire("PLAYER_LOGIN")
assert(logins == 1, "PLAYER_LOGIN once: " .. logins)
STUB.tick(0.2)
STUB.fire("PLAYER_LOGIN")
assert(logins == 2, "a later PLAYER_LOGIN comes through: " .. logins)

---------------------------------------------------------------------------
-- small worlds: a core of their own (Locales/Locale.lua again) with module files
---------------------------------------------------------------------------
local real = _G.AmisiaCore
-- the small worlds start without the modules Quests (case 9 has it) and Charaktere (case 10)
STUB.addons.Amisia_Quests, STUB.addons.Amisia_Characters, STUB.addons.Amisia_Professions, STUB.addons.Amisia_Auras = nil, nil, nil, nil
local function world()
    local C, log = {}, {}
    assert(loadfile(ADDON_FILE("Locales/Locale.lua")))("Amisia", C)
    assert(_G.AmisiaCore == C)
    C.CoreLoaded = function() log[#log + 1] = "loaded" end
    C.LoginLoaded = function() log[#log + 1] = "login" end
    C.LateLoaded = function() log[#log + 1] = "late" end
    return C, log
end
local function module(file, addon)
    local ns = {}
    assert(loadfile(ADDON_FILE(file)))(addon, ns)
    return ns
end

-- 0. all three modules on: the core waits for each; the bodies run core, gear, dungeons, talents (in
-- whatever order the modules came)
STUB.addons.Amisia_Gear, STUB.addons.Amisia_Dungeons, STUB.addons.Amisia_Talents =
    { loadable = true }, { loadable = true }, { loadable = true }
local C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
local T = module("Talents/Module.lua", "Amisia_Talents")
local Dg = module("Dungeons/Module.lua", "Amisia_Dungeons")
local G = module("Gear/Module.lua", "Amisia_Gear")
T.Load(function() log[#log + 1] = "talents" end)
Dg.Load(function() log[#log + 1] = "dungeons" end)
G.Load(function() log[#log + 1] = "gear" end)
STUB.fire("ADDON_LOADED", "Amisia_Talents")
STUB.fire("ADDON_LOADED", "Amisia_Dungeons")
assert(#log == 0, "the gear module still comes")
STUB.fire("ADDON_LOADED", "Amisia_Gear")
assert(same(log, { "core", "gear", "dungeons", "talents", "loaded" }), table.concat(log, ","))
assert(C.MODULES.gear and C.MODULES.dungeons and C.MODULES.talents, "the marks")
STUB.addons.Amisia_Dungeons, STUB.addons.Amisia_Talents = nil, nil

-- 1. the module on: the core waits for it; the bodies run core, then the module
STUB.addons.Amisia_Gear = { loadable = true }
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
G = module("Gear/Module.lua", "Amisia_Gear")
G.Load(function() log[#log + 1] = "gear" end)
assert(#log == 0, "nothing runs before the module came")
STUB.fire("ADDON_LOADED", "Amisia_Gear")
assert(same(log, { "core", "gear", "loaded" }), table.concat(log, ","))
-- one namespace: a module writes and reads the core's table, its Load stays its own
G.Shared = 5
assert(C.Shared == 5 and rawget(G, "Shared") == nil, "writes reach the core")
C.FromCore = "x"
assert(G.FromCore == "x", "reads reach the core")
assert(C.MODULES.gear and C.HasModule == nil, "the mark (ns.HasModule comes with Registry.lua)")
assert(rawget(G, "Load") ~= C.Load, "a module queues its bodies as its part")
-- after the start a body runs at once
G.Load(function() log[#log + 1] = "now" end)
assert(log[#log] == "now")

-- 2. the module switched off for this character: the core starts at its own ADDON_LOADED
STUB.addons.Amisia_Gear = { loadable = true, enabled = false }
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
assert(same(log, { "core", "loaded" }), table.concat(log, ","))
assert(C.MODULES.gear == nil, "no gear module")

-- 3. no module installed: the core starts at its own ADDON_LOADED
STUB.addons.Amisia_Gear = nil
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
assert(same(log, { "core", "loaded" }), table.concat(log, ","))
-- 4. ... and one loads after all: its bodies run at once, its handlers get the core's event late
G = module("Gear/Module.lua", "Amisia_Gear")
G.Load(function() log[#log + 1] = "gear" end)
STUB.fire("ADDON_LOADED", "Amisia_Gear")
assert(same(log, { "core", "loaded", "gear", "late" }), table.concat(log, ","))

-- 5. a module the client named never comes: PLAYER_LOGIN runs the bodies and hands the login on
STUB.addons.Amisia_Gear = { loadable = true }
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
assert(#log == 0, "waits for the gear module")
STUB.fire("PLAYER_LOGIN")
assert(same(log, { "core", "loaded", "login" }), table.concat(log, ","))

-- 5b. a folder Amisia_Raid left over from before F-228 (D-158): its Module.lua points it at the core, but
-- its bodies never run (the raid part is the core's now), and the core knows to ask for its removal
STUB.addons.Amisia_Gear = nil
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
local old = {}
setmetatable(old, { __index = C, __newindex = C })
rawset(old, "Load", function(fn) C.LoadPart("raid", fn) end)
old.Load(function() log[#log + 1] = "old raid" end)
STUB.fire("ADDON_LOADED", "Amisia")
STUB.fire("ADDON_LOADED", "Amisia_Raid")
assert(same(log, { "core", "loaded" }), table.concat(log, ","))
assert(C.OLD_MODULES_LOADED.Amisia_Raid, "the old folder is noted")

-- 6. the gear module off Forever: not waited for, even when the client calls it loadable (D-57)
STUB.addons.Amisia_Gear = { loadable = true }
local keepCamelot = WOW_PROJECT_CAMELOT
WOW_PROJECT_CAMELOT = nil
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
WOW_PROJECT_CAMELOT = keepCamelot
assert(same(log, { "core", "loaded" }), table.concat(log, ","))

-- 7. a client without C_AddOns and without the old globals: no module is waited for
local keep = C_AddOns
C_AddOns = nil
C, log = world()
STUB.fire("ADDON_LOADED", "Amisia")
C_AddOns = keep
assert(same(log, { "loaded" }), table.concat(log, ","))

-- 8. a module without the core (the client loads none, but a broken install): nothing runs, no error
_G.AmisiaCore = nil
local lone = module("Gear/Module.lua", "Amisia_Gear")
local ran = false
lone.Load(function() ran = true end)
lone.LazyData("X", "return {}", 0)
assert(not ran and getmetatable(lone) == nil, "nothing of the module runs")

-- 9. Quests needs Dungeons & Raids (F-253, D-187): with it the core waits for both, the bodies run
-- dungeons before quests; with Dungeons & Raids off the client does not load Quests and nothing waits for it,
-- even when the client's answer for Quests alone says loadable
_G.AmisiaCore = nil
STUB.addons.Amisia_Gear = nil
STUB.addons.Amisia_Dungeons, STUB.addons.Amisia_Quests = { loadable = true }, { loadable = true }
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
local Q = module("Quests/Module.lua", "Amisia_Quests")
Dg = module("Dungeons/Module.lua", "Amisia_Dungeons")
Q.Load(function() log[#log + 1] = "quests" end)
Dg.Load(function() log[#log + 1] = "dungeons" end)
STUB.fire("ADDON_LOADED", "Amisia_Quests")
assert(#log == 0, "Dungeons & Raids still comes")
STUB.fire("ADDON_LOADED", "Amisia_Dungeons")
assert(same(log, { "core", "dungeons", "quests", "loaded" }), table.concat(log, ","))
assert(C.MODULES.quests and C.MODULES.dungeons, "the marks")
STUB.addons.Amisia_Dungeons = { loadable = true, enabled = false }
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
assert(same(log, { "core", "loaded" }), "Quests is not waited for without Dungeons & Raids: " .. table.concat(log, ","))
STUB.addons.Amisia_Dungeons, STUB.addons.Amisia_Quests = nil, nil

-- 10. Charaktere needs the core only (F-292, D-219): it is waited for and runs after the core
_G.AmisiaCore = nil
STUB.addons.Amisia_Characters = { loadable = true }
C, log = world()
C.Load(function() log[#log + 1] = "core" end)
STUB.fire("ADDON_LOADED", "Amisia")
assert(#log == 0, "Charaktere still comes")
module("Characters/Module.lua", "Amisia_Characters").Load(function() log[#log + 1] = "characters" end)
STUB.fire("ADDON_LOADED", "Amisia_Characters")
assert(same(log, { "core", "characters", "loaded" }) and C.MODULES.characters, table.concat(log, ","))
STUB.addons.Amisia_Characters = nil

_G.AmisiaCore = real
print("module load ok")
