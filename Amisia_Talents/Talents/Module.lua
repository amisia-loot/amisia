-- The talent module "Talente" (F-228, D-158): the addon Amisia_Talents (WoW Forever only), first file. Runs at once, not in
-- ns.Load (test_load_order.py): points this addon's namespace at the core's (_G.AmisiaCore), queues the module's bodies after
-- the core's (D-128) and marks the module loaded (ns.HasModule("talents")). Without the core its bodies never run.
local ADDON, ns = ...
local core = _G.AmisiaCore
if type(core) ~= "table" or type(core.LoadPart) ~= "function" then
    ns.Load = function() end
    ns.LazyData = function() end
    return
end
if core ~= ns then
    setmetatable(ns, { __index = core, __newindex = core })
    rawset(ns, "Load", function(fn) core.LoadPart("talents", fn) end)
end
core.MODULES.talents = true
