--[[without characters]]
-- F-292 (D-219): Amisia without the module "Charaktere" (Amisia_Characters switched off or not installed): every page,
-- page state and side window of the core and the other modules opens without a Lua error, nothing is collected and
-- what was saved stays.
dofile(ADDON_DIR .. "/../tests/module_scene.lua")("characters")
assert(NS.Chars == nil and NS.CharItems == nil, "the module's code is not there")
assert(AmisiaDB.chars == nil, "nothing is collected")
AmisiaDB.chars = { v = 1, list = { ["Vulo Lager"] = { at = 5, money = 10 } } }
STUB.fire("PLAYER_MONEY"); STUB.fire("BAG_UPDATE_DELAYED"); STUB.tick(10)
assert(AmisiaDB.chars.list["Vulo Lager"].money == 10, "what was saved stays")
for _, g in ipairs(NS.Search("vulo")) do assert(g.key ~= "characters", "no search group") end
assert(NS.SettingsSection("chars") == nil, "no settings section")
print("without characters ok")
