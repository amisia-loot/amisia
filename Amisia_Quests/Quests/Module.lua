-- Module "Quests" (F-253, D-187), Forever only. Runs at once, not in ns.Load (test_load_order.py): points this addon's ns at the
-- core's (_G.AmisiaCore), queues its bodies after the core's (D-128) and marks ns.HasModule("quests"). Needs the module "Dungeons &
-- Raids" (its TOC Dependencies). Without the core its bodies never run.
local ADDON, ns = ...
local core = _G.AmisiaCore
if type(core) ~= "table" or type(core.LoadPart) ~= "function" then
    ns.Load = function() end
    ns.LazyData = function() end
    return
end
if core ~= ns then
    setmetatable(ns, { __index = core, __newindex = core })
    rawset(ns, "Load", function(fn) core.LoadPart("quests", fn) end)
end
core.MODULES.quests = true
