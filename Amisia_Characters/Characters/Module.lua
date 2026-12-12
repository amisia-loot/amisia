-- The character module "Charaktere" (F-292, D-219): the addon Amisia_Characters (WoW Forever only), its first
-- file. It runs at once, not in ns.Load (tools/tests/test_load_order.py): it points this addon's namespace at
-- the core's (_G.AmisiaCore, made by the core's Locales/Locale.lua), so ns.X reads and writes the core's table
-- in every file of the module, queues the module's bodies after the core's and the other modules' (they run
-- once the core has AmisiaDB, D-128) and marks the module loaded (ns.HasModule("characters")). Unlike the other
-- modules it is on from the start and needs the core only. Without the core the module's bodies never run.
local ADDON, ns = ...
local core = _G.AmisiaCore
if type(core) ~= "table" or type(core.LoadPart) ~= "function" then
    ns.Load = function() end
    ns.LazyData = function() end
    return
end
if core ~= ns then
    setmetatable(ns, { __index = core, __newindex = core })
    rawset(ns, "Load", function(fn) core.LoadPart("characters", fn) end)
end
core.MODULES.characters = true
