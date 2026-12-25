--[[without professions]]
-- F-370 (D-281): Amisia without the module "Berufe" (Amisia_Professions switched off or not installed): every page, page
-- state and side window of the core and the other modules opens without a Lua error; the names, symbols and own ranks of the
-- professions stay (Gear/ProfBase.lua); nothing is sent, asked or shown of the module, and what was saved stays.
local SAVED = { chars = { ["Vulo Sturmwind"] = { [171] = { rank = 300, max = 300, day = 1, known = { [17187] = true } } } } }
AmisiaDB.prof = SAVED
dofile(ADDON_DIR .. "/../tests/module_scene.lua")("professions")
for _, name in ipairs({ "Crafters", "GuildOrders", "ProfRoute", "ProfCooldowns", "ProfNeeds", "AhPrices", "MageScrolls", "ShowProfessions", "ShowRecipe" }) do
    assert(rawget(NS, name) == nil, "the module's code is not there: " .. name)
end
assert(not NS.HasData("PROFESSIONS") and not NS.HasData("MAGESCROLLS"), "nor its data")
for _, key in ipairs({ "prof", "crafters", "orders" }) do assert(NS.SettingsSection(key) == nil, "no settings section " .. key) end

-- what the core keeps
local Pr = NS.Prof
assert(Pr and Pr.Recipe == nil and Pr.Available == nil, "the base only")
assert(Pr.KeyOf(171) == "alchemy" and Pr.NameOf(171) == "Alchimie" and Pr.ICONS.alchemy and Pr.NameOf(999) == "Beruf 999")
assert(Pr.FromNote("BS 225, Mining")[1].skill == 164, "professions out of a guild note")
assert(type(NS.BankTabs) == "function" and type(NS.IsBanker) == "function" and NS.AgeText(time() - 7200) == "vor 2 Std.")
assert(type(Pr.Own()) == "table" and type(Pr.Count(6948)) == "number" and Pr.SpellName(1) == Pr.SpellName(1))

-- the tab, the search, the guild
for _, g in ipairs(NS.Search("schneiderei")) do assert(g.key ~= "professions" and g.key ~= "recipes", "no search group " .. g.key) end
for _, m in ipairs(STUB.sent or {}) do
    local kind = tostring(m.text or m[2] or ""):match("^(%u%u)")
    assert(not ({ PV = 1, PQ = 1, PH = 1, PC = 1, PB = 1 })[kind or ""], "nothing of the recipe exchange is sent")
end
assert(not NS.VersionModules():find("p", 1, true), NS.VersionModules())
assert(AmisiaDB.prof.chars["Vulo Sturmwind"][171].known[17187] == true, "what was saved stays")
print("without professions ok")
