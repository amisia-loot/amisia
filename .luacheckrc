-- luacheck configuration of the Amisia addon (WoW Forever, Lua 5.1).
-- Run: luacheck Amisia Amisia_Gear Amisia_Dungeons Amisia_Talents Amisia_Quests Amisia_Characters Amisia_Professions Amisia_Auras   (python tools/build.py check runs it too; the core and its modules)
std = "lua51"
max_line_length = false          -- long lines are the house style; not reflowed
codes = true
-- only the addon is linted; the tests run against a stub with globals of their own
exclude_files = { "tests/**", "tools/**", "dist/**", ".claude/**" }
ignore = {
    "211/ADDON",   -- "local ADDON, ns = ..." heads every file; most never need the name
    "212",         -- unused arguments: client callbacks and handlers keep their full signature
    "542",         -- an empty if branch holding only a comment says "nothing to do here" on purpose
}

-- What the addon writes into the global table: the saved variables, the slash command, the addon
-- compartment callbacks of the TOC, and the client's registries it adds entries to.
globals = {
    "AmisiaDB", "SLASH_AMISIA1", "SlashCmdList", "StaticPopupDialogs",
    -- the core's namespace for its modules (Locales/Locale.lua, Raid/Module.lua, Gear/Module.lua; F-202)
    "AmisiaCore",
    -- the upgrade verdict a bag window reads (Amisia_Gear/Gear/BagJudge.lua, D-288)
    "VuloGear",
    "Amisia_OnAddonCompartmentClick", "Amisia_OnAddonCompartmentEnter", "Amisia_OnAddonCompartmentLeave",
}

-- The client's API and FrameXML globals the addon reads (from a scan of every addon file; add a new
-- one here when the addon starts to use it).
read_globals = {
    "GetNumTrainerServices", "GetTrainerServiceInfo", "GetTrainerServiceSkillReq", "GetTrainerServiceCost", "GetTrainerServiceLevelReq",
    "GetTrainerServiceItemLink", "GetTrainerServiceTypeFilter", "SetTrainerServiceTypeFilter",
    "BaseScrollBoxEvents", "bit", "C_AddOns", "C_AuctionHouse", "C_Calendar", "ToggleCalendar", "CanEditGuildEvent", "C_ChatInfo", "C_ClassColor", "C_Club",
    "C_Container", "C_CurrencyInfo", "C_DateAndTime", "C_EncodingUtil", "C_GuildInfo", "C_Item", "C_Map", "C_MerchantFrame",
    "C_PartyInfo", "C_QuestLog", "C_RestrictedActions", "C_Spell", "C_SuperTrack", "C_Texture", "C_Timer",
    "C_TooltipInfo", "C_TradeSkillUI", "ChatEdit_InsertLink", "ChatFontNormal", "ChatFrameUtil", "ChatFrame_OpenChat",
    "CreateColor", "CreateFrame", "CreateFromMixins", "CreateVector2D", "date", "debugprofilestop", "debugstack", "GetTimePreciseSec",
    "DEFAULT_CHAT_FRAME", "DressUpLink", "Enum", "GameFontNormal", "GameTooltip", "GetAddOnMetadata",
    "GetBuildInfo", "GetClassInfo", "GetCombatRatingBonus", "GetCurrentGuildBankTab", "GetCursorPosition", "GetFileIDFromPath", "SetPortraitTextureFromCreatureDisplayID", "INSTANCE_RESET_SUCCESS",
    "geterrorhandler", "GetGuildBankItemInfo", "GetGuildBankItemLink", "GetGuildBankTabInfo", "GetGuildInfo",
    "GetGuildRosterInfo", "GetHitModifier", "GetInstanceInfo", "GetLocale", "AMISIA_LOCALE", "GetInventoryItemLink", "GetLootSlotInfo",
    "GetLootSlotLink", "GetLootSourceInfo", "GetMasterLootCandidate", "GetMaxPlayerLevel", "GetMerchantItemInfo",
    "GetMerchantItemLink", "GetMerchantNumItems", "GetMerchantItemMaxStack", "GetMerchantItemID", "BuyMerchantItem", "MerchantFrame", "GetNormalizedRealmName", "GetNumGroupMembers",
    "GetNumGuildBankTabs", "GetNumGuildMembers", "GetNumLootItems", "GetNumQuestChoices",
    "GetNumQuestRewards", "GetPlayerFacing", "GetProfessionInfo", "GetProfessions", "GetQuestID",
    "GetQuestItemLink", "GetQuestLogIndexByID", "GetQuestLogTitle", "GetRaidRosterInfo", "GetRealZoneText",
    "GetServerTime", "GetSpellDescription", "GetSpellHitModifier", "GetSpellInfo", "GetTime", "GetTitleText", "GetObjectiveText",
    "GetZoneText", "GiveMasterLoot", "GuildControlGetNumRanks", "GuildControlGetRankName",
    "HandleModifiedItemClick", "hooksecurefunc", "InCombatLockdown", "ReloadUI", "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage", "IsAltKeyDown", "IsControlKeyDown",
    "IsInGroup", "IsInGuild", "IsInInstance", "IsInLFGDungeon", "IsInRaid", "IsLoggedIn", "IsModifiedClick", "IsMouseButtonDown", "IsShiftKeyDown",
    "ITEM_CLASSES_ALLOWED", "LE_PARTY_CATEGORY_HOME", "LootFrame",
    "Minimap", "NORMAL_FONT_COLOR", "OpenWorldMap", "PlaySound", "QueryGuildBankTab",
    "QueryGuildBankLog", "GetNumGuildBankTransactions", "GetGuildBankTransaction", "GetNumGuildBankMoneyTransactions",
    "GetGuildBankMoneyTransaction", "MAX_GUILDBANK_TABS",
    "RAID_CLASS_COLORS", "RandomRoll", "RANDOM_ROLL_RESULT", "ITEM_QUALITY_COLORS", "ScrollUtil", "SEARCH", "SOUNDKIT", "StaticPopup_Show",
    "time", "tinsert", "ToggleWorldMap", "TooltipDataProcessor", "TooltipUtil", "UiMapPoint", "UIParent",
    "UISpecialFrames", "UnitClass", "UnitClassification", "UnitExists", "UnitIsPlayer", "GetSubZoneText", "HideUIPanel", "UnitFactionGroup", "UnitFullName", "GetRealmName",
    "UnitGUID", "UnitIsDead", "UnitIsGroupAssistant", "UnitIsGroupLeader", "UnitIsUnit", "UnitLevel", "UnitXP", "UnitXPMax",
    "UnitCastingInfo", "UnitName", "UnitPosition", "UnitRace", "wipe", "WorldFrame",
    -- the trade helper (Handover.lua)
    "ClickTradeButton", "ClearCursor", "GetCursorInfo", "C_Cursor", "CursorHasItem", "GetMouseButtonClicked", "GetGameMessageInfo", "GetTradePlayerItemLink",
    -- the bottom tabs of the main window and the calendar page's first weekday (2.27.0)
    "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PanelTemplates_TabResize", "CALENDAR_FIRST_WEEKDAY",
    -- inviting and sorting the lineup (LineupInvite.lua, LineupSort.lua, 2.30.0)
    "LE_PARTY_CATEGORY_INSTANCE", "SetRaidSubgroup", "SwapRaidSubgroup",
    -- the character sheet of the upgrade model (Gear/Model.lua, 2.43) and the enchantment line
    "UnitStat", "UnitAttackPower", "UnitRangedAttackPower", "GetCritChance", "GetRangedCritChance", "GetSpellBonusDamage",
    "GetSpellCritChance", "GetSpellBonusHealing", "UnitPowerMax", "UnitHealthMax", "UnitArmor", "GetDodgeChance",
    "GetParryChance", "GetBlockChance", "GetShieldBlock", "UnitDefense", "GetShapeshiftFormID", "ENCHANTED_TOOLTIP_LINE",
    -- the duellists' specialisation by inspecting them (Duels.lua)
    "CanInspect", "ClearInspectPlayer", "UnitAffectingCombat",
    -- the module Auras (F-393)
    "C_DurationUtil", "C_Secrets", "C_SpellBook", "C_StringUtil", "C_UnitAuras", "UnitCanAssist", "UnitCanAttack",
    -- the departure times (Gear/TransportTimes.lua, F-267): standing on a moving transport
    "GetUnitSpeed", "UnitOnTaxi", "IsFalling", "UnitIsDeadOrGhost", "UnitIsGhost",
}
