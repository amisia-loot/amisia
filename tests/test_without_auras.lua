--[[without auras]]
-- F-393 (D-300): Amisia without the module "Auras" (Amisia_Auras, off from the start): every page, page state and side window of the
-- core and the other modules opens without a Lua error, there is no tab, and the saved auras stay.
AmisiaDB.auras = { v = 1, next = 2, list = { { id = 1, kind = "buff", spell = 139, who = "all" } } }
dofile(ADDON_DIR .. "/../tests/module_scene.lua")("auras")
assert(NS.Auras == nil and NS.AuraShow == nil, "the module's code is not there")
assert(AmisiaDB.auras.list[1].spell == 139, "what was saved stays")
print("without auras ok")
