--[[preload
-- the saved data of a WoW Forever character from 1.9 with settings that only the TBC data used,
-- and a guild list of another game
AmisiaDB = {
    settings = { bis = { phase = 2, sources = { H = true, F = true, X = true, D = false }, view = "goals" } },
    bis = { v = 1, chars = { ["Vuloo"] = { class = "WARRIOR", wish = { [301] = { t = 5, prio = 3, note = "bitte" } },
                                          ex = { item = {}, boss = {}, place = { ["I:532"] = true } }, bag = {}, bank = {} } },
            guild = { game = "tbc", date = "2026-10-01", at = 1, by = "Vuloo", n = 1, list = { [28830] = { { name = "Anna", prio = 3 } } } } },
    sessions = { { id = "20261001200000-409", date = "2026-10-01", zone = "Geschmolzener Kern", instanceID = 409, start = 1, last = 2,
                   members = { Vuloo = { class = "WARRIOR", first = 1, last = 2 } }, loot = {}, items = {}, drops = {}, awards = {} } },
}
-- a guild bank with two tabs: an item 12345 x 7 in tab 1, x 5 in tab 2
STUB.gbank = { { [1] = { 12345, 7 }, [2] = { 999, 1 } }, { [3] = { 12345, 5 } } }
GetNumGuildBankTabs = function() return #STUB.gbank end
GetGuildBankTabInfo = function(tab) return "Tab " .. tab, 0, true end
QueryGuildBankTab = function() end
GetCurrentGuildBankTab = function() return 1 end
GetGuildBankItemLink = function(tab, slot)
    local e = STUB.gbank[tab] and STUB.gbank[tab][slot]
    return e and ("|cffffffff|Hitem:%d::::::::60:::::|h[x]|h|r"):format(e[1])
end
GetGuildBankItemInfo = function(tab, slot)
    local e = STUB.gbank[tab] and STUB.gbank[tab][slot]
    return 134, e and e[2] or 0
end
]]
-- Amisia is WoW Forever with every part, TBC Anniversary and Classic Era with the raid part only
-- (D-01, D-57, D-130): the TOCs (the interface lists, the gear module Forever's only, the raid
-- module's two Forever parts behind [AllowLoadGameType camelot]), no
-- file or code path of the old TBC client of 1.9, the removed helpers, the move of the saved settings
-- (twice changes nothing), the ignore list and the empty list of guild materials with the mechanism
-- that comes back with a list. tests/test_tbc_raid.lua loads the raid part alone.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function readFile(path)
    local fh = assert(io.open(path, "rb"))
    local s = fh:read("*a")
    fh:close()
    return s
end

---------------------------------------------------------------------------
-- the TOCs
---------------------------------------------------------------------------
-- the core (Amisia, with the raid part since F-228) targets all three clients, every module (Amisia_Gear,
-- ...) Forever only (F-202, D-130; F-228, D-158): a folder of its own instead of a mark per file
local toc = readFile(ADDON_TOCS[1])
local tocs, order = { core = toc }, { "core" }
for i = 2, #ADDON_TOCS do
    local part = assert(ADDON_TOCS[i]:match("Amisia_(%a+)%.toc$"), ADDON_TOCS[i]):lower()
    tocs[part] = readFile(ADDON_TOCS[i])
    order[#order + 1] = part
end
for part, text in pairs(tocs) do
    local interface = {}
    for v in text:gmatch("## Interface:%s*([^\r\n]+)") do interface[#interface + 1] = v end
    local want = part == "core" and "16001, 20506, 11509" or "16001"
    assert(#interface == 1 and interface[1] == want, part .. ": ## Interface: " .. table.concat(interface, "|"))
    assert(not text:find("AllowLoadGameType tbc", 1, true), part .. ": no TBC line")
    assert(not text:find("## AllowLoadGameType", 1, true), part .. ": no TOC-wide load condition")
    -- a module needs the core, Quests also Dungeons & Raids (F-253, D-187)
    local needs = part == "quests" and "## Dependencies: Amisia, Amisia_Dungeons\n" or "## Dependencies: Amisia\n"
    assert(part == "core" or text:find(needs, 1, true), part .. ": needs the core")
end
-- the Forever parts (D-57): exactly these load on Forever only, every other file on all three clients
local FOREVER_FILES = { ["Core/Duels.lua"] = true, ["Raid/Handover.lua"] = true, ["Raid/TradeAnnounce.lua"] = true, ["Raid/GroupLoot.lua"] = true, ["Raid/GroupLootWindow.lua"] = true, ["Raid/SoftResRound.lua"] = true, ["Raid/SoftResWatch.lua"] = true, ["UI/SoftResWindow.lua"] = true, ["UI/SoftResChanges.lua"] = true, ["UI/GearDoll.lua"] = true,
                        ["UI/SlotCard.lua"] = true, ["UI/DuelInfo.lua"] = true,
                        ["UI/ItemKit.lua"] = true, ["UI/MerchantList.lua"] = true, ["UI/AuctionList.lua"] = true, ["UI/DungeonMapView.lua"] = true, ["UI/DungeonMapPlayer.lua"] = true }
for _, page in ipairs({ "Gear", "JournalParts", "Dungeons", "RaidJournal", "Map", "Professions", "Quests", "Talents", "MageScrolls", "Duels",
                        "Tools", "Export", "Planner", "Characters", "CharItems", "CharLocks", "CharAccounts" }) do
    FOREVER_FILES["UI/Pages/" .. page .. ".lua"] = true
end
-- the news after an update (F-236): generated data every client reads
local ALL_CLIENTS = { ["Data/WhatsNew.lua"] = true }
local function foreverOnly(name)
    if ALL_CLIENTS[name] then return false end
    return FOREVER_FILES[name] or name:find("^Data/") ~= nil or name:find("^Collect/") ~= nil or name:find("^Gear/") ~= nil
end
local tagged, gear = 0, 0
for part, text in pairs(tocs) do
    for line in text:gmatch("[^\r\n]+") do
        if not line:find("^#") and line:find("%S") then
            local name = line:gsub("%s*%[[^%]]*%]", ""):gsub("\\", "/"):match("^%s*(.-)%s*$")
            local camelot = line:find("%[AllowLoadGameType camelot%]") ~= nil
            if part ~= "core" then
                -- a whole module is Forever's: its locale files and its first file too, no mark
                assert(not camelot, name .. ": a module's files need no mark")
                assert(foreverOnly(name) or name:find("^Locales/") or name:find("/Module%.lua$"), name .. " in the module " .. part)
                gear = gear + 1
            else
                -- the core marks its Forever-only files (D-57)
                assert(camelot == (foreverOnly(name) and true or false),
                    name .. (camelot and " loads on Forever only but belongs to every client" or " is a Forever part without its load condition"))
                if camelot then tagged = tagged + 1 end
            end
        end
    end
end
assert(tagged >= 2 and gear > 50, "the Forever files: " .. tagged .. " marked, " .. gear .. " in the modules")
local version = toc:match("## Version:%s*([^\r\n]+)")
assert(version and version == NS.VERSION, "TOC version and ns.VERSION agree: " .. tostring(version) .. " / " .. tostring(NS.VERSION))
assert(version and tonumber(version:match("^(%d+)")) >= 2, "the Forever-only addon is 2.0.0 or later: " .. tostring(version))

---------------------------------------------------------------------------
-- no TBC file, no TBC code path
---------------------------------------------------------------------------
-- every file the TOC loads (the test runtime has no directory listing), and the TBC files of 1.9
local files = {}
for _, part in ipairs(order) do
    for line in tocs[part]:gmatch("[^\r\n]+") do
        if not line:find("^#") and line:find("%S") then
            files[#files + 1] = (line:gsub("%s*%[[^%]]*%]", ""):gsub("\\", "/"):match("^%s*(.-)%s*$"))
        end
    end
end
assert(#files > 30, "the addon files: " .. #files)
for _, name in ipairs({ "BisDataTBC.lua", "BisWeightsTBC.lua", "MapDataTBC.lua" }) do
    assert(io.open(ADDON_FILE(name), "rb") == nil, name .. " is gone")
end
for _, name in ipairs(files) do
    assert(not name:find("TBC", 1, true), "a file with TBC in its name: " .. name)
    if name:find("%.lua$") then
        local src = readFile(ADDON_FILE(name))
        -- a generated data file holds item and spell numbers: the TBC interface number may be part of one
        local generated = src:find("^%-%- GENERATED") ~= nil
        -- OnTooltipSetItem: only Core.lua's item tooltip hook of TBC and Era (D-57); the classic loot
        -- buttons: only Raid/SoftRes.lua's SR/HR marks in the loot window of TBC and Era (D-57)
        for _, word in ipairs({ "IsForever", "LootButton", "LootFrame_Update", "BANK_CONTAINER", "OnTooltipSetItem", "20506",
                                "NUM_BANKBAGSLOTS", "LOOTFRAME_NUMBUTTONS", "AmisiaScanTip" }) do
            local classicLoot = name == "Raid/SoftRes.lua" and (word == "LootButton" or word == "LootFrame_Update"
                or word == "LOOTFRAME_NUMBUTTONS")
            if not (generated and word == "20506") and not (word == "OnTooltipSetItem" and name == "Core/Core.lua")
                and not classicLoot then
                assert(not src:find(word, 1, true), name .. " still has " .. word)
            end
        end
        assert(not src:find("[^%.:%w_]GetSkillLineInfo%(") and not src:find("_G%.GetSkillLineInfo"),
            name .. " calls the global GetSkillLineInfo")
        assert(not src:find("_G%.GetItemInfo") and not src:find("_G%.GetItemStats") and not src:find("_G%.SendChatMessage")
            and not src:find("_G%.ChatEdit_InsertLink") and not src:find("_G%.GetContainer"), name .. " falls back to a global")
    end
end

---------------------------------------------------------------------------
-- the helpers of two clients are gone
---------------------------------------------------------------------------
assert(NS.IsForever == nil and NS.Gear.Game == nil and NS.Gear.PlannerAvailable == nil, "no switch of the 1.9 client")
assert(NS.GAME == "forever" and NS.FOREVER == true, "the tests run on Forever: " .. tostring(NS.GAME))
assert(NS.Gear.PhaseOf == nil and NS.Gear.FillRow == nil and NS.Gear.TooltipStats == nil, "no TBC data helpers")
assert(NS.SettingItem("bis.phase") == nil, "no phase setting")
assert(NS.Gear.Available(), "the Forever data loads")

---------------------------------------------------------------------------
-- the map: one data file without guard, no reputation keys, the arrow's tip
---------------------------------------------------------------------------
assert(NS.MAP and NS.MAP.game == "forever", "MapData.lua loads")
local mapSrc = readFile(ADDON_FILE("Data/MapData.lua"))
assert(not mapSrc:find("then return end", 1, true) and not mapSrc:find("quartermaster", 1, true), "no guard, no quartermaster list")
for key in pairs(NS.MAP.P) do assert(not key:find("^F:"), "no reputation key: " .. key) end
assert(NS.MapKeyOf({ "F", "Thrallmar", 5, 947, "H" }) == nil, "no key for a reputation source")
assert(NS.SettingItem("map.arrow").tip == "Ein kleines Fenster mit Kompass, Entfernung, Zeit und Koordinaten für dein Ziel und die Kartenmarkierung des Clients (Strg + Klick auf die Weltkarte). Nur ohne Pfeil des Clients: nur für Ziele, die der Client nicht selbst anzeigen kann.")
for _, name in ipairs({ "Gear/Map.lua", "Gear/MapPins.lua", "UI/Pages/Map.lua" }) do
    local src = readFile(ADDON_FILE(name))
    assert(not src:find("TBC", 1, true) and not src:find("both clients", 1, true), name .. " still names a second client")
end

---------------------------------------------------------------------------
-- the move on load
---------------------------------------------------------------------------
local s = AmisiaDB.settings.bis
assert(s.phase == nil, "the phase setting is gone")
assert(s.sources.H == nil and s.sources.F == nil, "the heroic and reputation switches are gone")
assert(s.sources.X == true and s.sources.D == false and s.view == "goals", "the rest stays")
assert(AmisiaDB.bis.guild == nil, "a guild list of another game is gone")
local me = AmisiaDB.bis.chars.Vuloo
assert(me.wish[301] and me.wish[301].prio == 3 and me.wish[301].note == "bitte", "the wishes stay")
assert(me.ex.place["I:532"], "excluded places stay")
assert(#AmisiaDB.sessions == 1 and AmisiaDB.sessions[1].id == "20261001200000-409", "the raids stay")
local function dump(t)
    if type(t) ~= "table" then return tostring(t) end
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. dump(t[k]) end
    return "{" .. table.concat(out, ",") .. "}"
end
local once = dump(AmisiaDB)
NS.BisMigrate(AmisiaDB)
NS.BisMigrate(AmisiaDB)
assert(dump(AmisiaDB) == once, "loading again changes nothing")
-- a Forever guild list stays
assert(NS.SetGuildWishes("#AMISIA-WL 1 forever 2026-10-05\nW 28830 3 Anna\n#END"))
NS.BisMigrate(AmisiaDB)
assert(AmisiaDB.bis.guild and AmisiaDB.bis.guild.game == "forever", "the own game's list stays")

---------------------------------------------------------------------------
-- the ignore list and the guild materials
---------------------------------------------------------------------------
for _, id in ipairs({ 29434, 22450, 22449, 22448 }) do assert(not NS.IGNORE[id], "no TBC entry " .. id) end
assert(NS.IGNORE[20725] and NS.IGNORE[14344] and NS.IGNORE[14343], "the Classic disenchanting results stay")
assert(next(NS.MATS) == nil and #NS.MAT_ORDER == 0 and next(NS.GEMS) == nil, "no tracked material")

-- the empty list: opening the guild bank counts nothing, the export has no bank lines
assert(NS.Get("bank.count"), "counting is on")
STUB.fire("GUILDBANKFRAME_OPENED"); STUB.tick(1)
STUB.fire("GUILDBANKFRAME_CLOSED")
assert(AmisiaDB.bank == nil and NS.Bank() == nil and not NS.BankPending(), "no count without materials")
local txt = NS.ExportText({})
assert(not txt:find("\nK ", 1, true) and not txt:find("\nB ", 1, true), "no bank lines: " .. txt)
-- an old count of materials no longer tracked is kept, but neither shown nor exported
AmisiaDB.bank = { at = STUB.now, by = "Vuloo", counts = { [32897] = 3 }, tabs = 1, filled = 1, total = 1 }
assert(NS.Bank() == nil and not NS.BankPending() and not NS.ExportText({}):find("\nB ", 1, true), "the old count stays out")
AmisiaDB.bank = nil

-- a list set in the test: the mechanism works as before
NS.MATS[12345], NS.MAT_ORDER[1] = "Testerz", 12345
STUB.messages = {}
STUB.fire("GUILDBANKFRAME_OPENED"); STUB.tick(1)
STUB.fire("GUILDBANKFRAME_CLOSED")
assert(AmisiaDB.bank and AmisiaDB.bank.counts[12345] == 12 and not AmisiaDB.bank.counts[999], "counted: 7 + 5")
assert(has(table.concat(STUB.messages, "\n"), "Gildenbank gezählt: "), table.concat(STUB.messages, "\n"))
assert(NS.Bank() == AmisiaDB.bank and NS.BankPending(), "shown and pending")
txt = NS.ExportText({})
assert(txt:find("\nB 12345 12\n", 1, true) and txt:find("\nK ", 1, true), "the B line: " .. txt)
NS.MATS[12345], NS.MAT_ORDER[1] = nil, nil
