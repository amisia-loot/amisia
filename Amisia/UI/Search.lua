-- The main window's search (D-45): what the search box over the page list finds, grouped "Seiten",
-- "Einstellungen" (a section by its name or its tab's, e.g. "Allgemein", then the single settings),
-- "Berufe" (a profession by its name), "Rezepte" (every recipe of the profession data by the client's spell name),
-- "Dungeons", "Bosse" (the facts' names and the loot data's, each with its dungeon), "Quests" (the dungeon quests by
-- their title), "Items", "Spieler", "Befehle", "Deine Charaktere" (the module Charaktere, F-292: a character by name,
-- an item one of them has); case and umlauts do not matter (norm: "rustung" finds "Rüstung"); pages and settings sections also by their keywords (PAGE_WORDS,
-- SECTION_WORDS: "dkp" finds the page Punkte). UI/MainFrame.lua shows the hits in place of the page list and
-- runs a hit's action on a click; an item hit opens a menu (Search.ItemMenu: roll round for officers, map target,
-- wish list, link). Kept fast: nothing at all under T.MAIN.SEARCH_MIN characters,
-- items only once the gear data is built or from 3 characters on (only then may the gear data be
-- built), the indexes of items and players built once and kept for a while, at most RES_MAX hits per
-- group. Item names come only from what the client already holds (AmisiaDB.itemNames and cached
-- items): the search never asks the server for an item. Players only in the officer view (D-36: the
-- numbers per player are the officers').
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local T = ns.Theme
local M = T.MAIN

local Search = {}
ns.SearchIndex = Search

Search.ITEM_MIN = 3        -- characters before the gear data may be built for the item names
Search.KEEP = 60           -- seconds an index is kept before it is built again

-- Matching ignores case and umlauts (ä a, ö o, ü u, ß ss): "rustung" and "rüstung" both find "Rüstung".
-- Every search folds the same labels, tips and names again (each key stroke, each refresh while a query is in
-- the box): kept per text, at most NORM_MAX of them, then anew.
local normCache, normN, NORM_MAX = {}, 0, 6000
local function norm(text)
    if type(text) ~= "string" then return "" end
    local n = normCache[text]
    if n then return n end
    n = (ns.Fold(text):gsub("\195\164", "a"):gsub("\195\182", "o"):gsub("\195\188", "u"):gsub("\195\159", "ss"))
    if normN >= NORM_MAX then normCache, normN = {}, 0 end
    normCache[text], normN = n, normN + 1
    return n
end
Search.Norm = norm

local function hit(text, q)
    return type(text) == "string" and norm(text):find(q, 1, true) ~= nil
end

local function now() return GetTime and GetTime() or 0 end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------
local items, itemsAt, itemsGear   -- { { id, name, low, q } }, when built, the gear table it read

local function itemInfo(id)
    if not (C_Item and C_Item.GetItemInfo) then return nil end
    local ok, name, link, q = pcall(C_Item.GetItemInfo, id)
    if ok then return name, link, q end
    return nil
end

-- The item names the client holds: those Amisia saw (loot, awards, soft-reserves) and, when allowed,
-- the gear data's items the client has cached (no server question).
local function itemIndex(withGear)
    local gear = withGear and ns.Data and ns.HasData("GEAR") and ns.Data("GEAR") or rawget(ns, "GEAR")
    if items and itemsGear == gear and now() - itemsAt < Search.KEEP then return items end
    local out, seen = {}, {}
    local known = AmisiaDB and AmisiaDB.itemNames or {}
    for id, e in pairs(known) do
        local name = type(e) == "table" and e.n
        if type(id) == "number" and type(name) == "string" and name ~= "" and name ~= ("Item " .. id) then
            seen[id] = true
            out[#out + 1] = { id = id, name = name, low = norm(name), q = tonumber(e.q) }
        end
    end
    local cached = C_Item and C_Item.IsItemDataCachedByID
    if type(gear) == "table" and type(gear.I) == "table" and cached then
        for id in pairs(gear.I) do
            if type(id) == "number" and not seen[id] and cached(id) then
                local name, _, q = itemInfo(id)
                if type(name) == "string" and name ~= "" then
                    seen[id] = true
                    out[#out + 1] = { id = id, name = name, low = norm(name), q = q }
                end
            end
        end
    end
    -- on a German client the gear data's names (as the scan saw them) for the items the client does not hold
    -- yet: found at once, no server question (as the planner's search, Catalog.lua)
    local dataN = type(gear) == "table" and type(gear.N) == "table" and type(gear.I) == "table" and type(GetLocale) == "function"
        and GetLocale() == "deDE" and gear.N or nil
    for id, name in pairs(dataN or {}) do
        if type(id) == "number" and not seen[id] and type(name) == "string" and name ~= "" and gear.I[id] then
            seen[id] = true
            local row = gear.I[id]
            out[#out + 1] = { id = id, name = name, low = norm(name), q = tonumber(row[5]) }
        end
    end
    items, itemsAt, itemsGear = out, now(), gear
    return out
end

-- The item's link into the chat line (the open one, else the chat opens with it).
local function linkToChat(id)
    local _, link = itemInfo(id)
    if not link then return end
    local CU = _G.ChatFrameUtil
    if CU and CU.InsertLink and CU.InsertLink(link) then return end
    if CU and CU.OpenChat then CU.OpenChat(link) end
end

-- What a click on an item hit offers (a menu, UI/MainFrame.lua): a map target to its source (module Dungeons
-- & Raids with the map data, as `/amisia karte <Link>`), the wish list (module Ausrüstung, as `/amisia wunsch
-- <Link>`) and the link into the chat line; Shift-click puts the link in at once. Officers also start a roll
-- round for it, for an item outside the loot window too (as `/amisia roll <Link>`, D-167).
function Search.ItemMenu(id)
    local out = {}
    if ns.StartRoll and ns.IsOfficerView() then
        out[#out + 1] = { L["Roll-Runde starten##Menü"], function()
            local _, link = itemInfo(id)
            local ok, why = ns.StartRoll(link or ("item:" .. id))
            if ok then
                if ns.ShowRollFrame then ns.ShowRollFrame() end
            elseif why then
                ns.msg(why)
            end
        end, tip = L["Startet eine Würfelrunde für das Item, auch wenn es nicht im Lootfenster liegt."] }
    end
    if ns.MapSetTarget and ns.HasData and ns.HasData("MAP") then
        out[#out + 1] = { L["Als Ziel auf der Karte"], function()
            local ok, why = ns.MapSetTarget(id)
            if not ok and why then ns.msg(why) end
        end, tip = L["Setzt das Ziel und den Pfeil zum nächsten Ort, an dem es das Item gibt."] }
    end
    if ns.WishAdd and ns.Gear and ns.Gear.Available() then
        out[#out + 1] = { L["Auf die Wunschliste"], function()
            local e, why = ns.WishAdd(id)
            local _, link = itemInfo(id)
            if e then ns.msg(L["%s steht auf deiner Wunschliste."]:format(link or ("Item " .. id))) elseif why then ns.msg(why) end
        end }
    end
    out[#out + 1] = { L["Link in den Chat"], function() linkToChat(id) end }
    return out
end

local function itemHits(q)
    local gearBuilt = rawget(ns, "GEAR") ~= nil
    if not gearBuilt and #q < Search.ITEM_MIN then return {} end
    local found = {}
    for _, e in ipairs(itemIndex(#q >= Search.ITEM_MIN)) do
        if e.low:find(q, 1, true) then found[#found + 1] = e end
    end
    table.sort(found, function(a, b)
        local sa, sb = a.low:sub(1, #q) == q, b.low:sub(1, #q) == q
        if sa ~= sb then return sa end
        return a.low < b.low
    end)
    local out = {}
    for i = 1, math.min(#found, M.RES_MAX) do
        local e = found[i]
        local color = e.q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[e.q]
        out[i] = { text = e.name, label = color and color.hex and (color.hex .. e.name .. "|r") or e.name, item = e.id,
            run = function() linkToChat(e.id) end, menu = function() return Search.ItemMenu(e.id) end }
    end
    return out
end

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------
local players, playersAt   -- { { name, low, class } }

local function playerIndex()
    if players and now() - playersAt < Search.KEEP then return players end
    local out, byLow = {}, {}
    local function add(name, class)
        if type(name) ~= "string" or name == "" or name == "-" then return end
        local low = norm(name)
        local e = byLow[low]
        if not e then
            e = { name = name, low = low }
            byLow[low] = e
            out[#out + 1] = e
        end
        if type(class) == "string" and class ~= "" then e.class = e.class or class end
    end
    for _, s in ipairs(ns.Sessions and ns.Sessions() or {}) do
        for name, m in pairs(type(s.members) == "table" and s.members or {}) do add(name, type(m) == "table" and m.class) end
        for _, a in ipairs(type(s.awards) == "table" and s.awards or {}) do
            if a.to == nil or a.to == "player" then add(a.name) end
        end
    end
    local lineup = AmisiaDB and AmisiaDB.lineup
    for _, n in pairs(type(lineup) == "table" and type(lineup.nights) == "table" and lineup.nights or {}) do
        for _, e in ipairs(type(n) == "table" and type(n.list) == "table" and n.list or {}) do add(e.n, e.c) end
    end
    players, playersAt = out, now()
    return out
end

local function playerHits(q)
    if not ns.IsOfficerView() then return {} end
    local found = {}
    for _, e in ipairs(playerIndex()) do
        if e.low:find(q, 1, true) then found[#found + 1] = e end
    end
    table.sort(found, function(a, b) return a.low < b.low end)
    local out = {}
    for i = 1, math.min(#found, M.RES_MAX) do
        local e = found[i]
        out[i] = { text = e.name, label = ns.ClassColored(e.name, e.class),
            tip = L["Öffnet die Statistik dieses Spielers."],
            run = function() if ns.ShowStats then ns.ShowStats("players", e.name) end end }
    end
    return out
end

---------------------------------------------------------------------------
-- Recipes and dungeons
---------------------------------------------------------------------------
local recipes, recipesData   -- { { name, low, skill, spell, learn } }, the profession table it read

-- Every recipe by the client's spell name (spell names are the client's own data: no server question).
-- Built once from Search.ITEM_MIN characters on (only then may the profession data be built).
local function recipeIndex()
    local Pr = ns.Prof
    if not Pr or not Pr.Available() then return {} end
    local d = ns.Data("PROFESSIONS")
    if recipes and recipesData == d then return recipes end
    local out = {}
    for _, skill in ipairs(Pr.Skills()) do
        for _, r in ipairs(Pr.Recipes(skill)) do
            local name = Pr.SpellName(r.spell) or (r.item > 0 and Pr.ItemInfo(r.item)) or nil
            if type(name) == "string" and name ~= "" then
                out[#out + 1] = { name = name, low = norm(name), skill = skill, spell = r.spell, learn = r.learn }
            end
        end
    end
    recipes, recipesData = out, d
    return out
end

local function byStart(q)
    return function(a, b)
        local sa, sb = a.low:sub(1, #q) == q, b.low:sub(1, #q) == q
        if sa ~= sb then return sa end
        if a.low ~= b.low then return a.low < b.low end
        return (a.learn or 0) < (b.learn or 0)
    end
end

local function recipeHits(q)
    if #q < Search.ITEM_MIN then return {} end
    local page = ns.Panel and ns.Panel("professions")
    if not page or not ns.Visible(page) then return {} end
    local found = {}
    for _, e in ipairs(recipeIndex()) do
        if e.low:find(q, 1, true) then found[#found + 1] = e end
    end
    table.sort(found, byStart(q))
    local Pr, out = ns.Prof, {}
    if not Pr then return out end
    for i = 1, math.min(#found, M.RES_MAX) do
        local e = found[i]
        out[i] = { text = e.name,
            tip = L["%s, ab Fertigkeit %d. Öffnet das Rezept auf der Seite Berufe."]:format(Pr.Name(e.skill), e.learn or 0),
            run = function() if ns.ShowRecipe then ns.ShowRecipe(e.skill, e.spell, e.name) end end }
    end
    return out
end

local function dungeonHits(q)
    local page = ns.Panel and ns.Panel("dungeons")
    local Dn = ns.Dungeons
    if not page or not ns.Visible(page) or not Dn or not Dn.Facts then return {} end
    local found = {}
    for _, e in ipairs(Dn.Facts() or {}) do
        if type(e) == "table" and type(e.key) == "string" then
            local name = Dn.Name(e)
            local low = norm(name)
            -- the client's name and the fact's (an English name on a German client) both find it
            if low:find(q, 1, true) or hit(e.name, q) then
                found[#found + 1] = { name = name, low = low, key = e.key, kind = e.kind }
            end
        end
    end
    table.sort(found, byStart(q))
    local out = {}
    for i = 1, math.min(#found, M.RES_MAX) do
        local e = found[i]
        out[i] = { text = e.name,
            tip = e.kind == "raid" and L["Raid. Öffnet ihn auf der Seite Raids."] or L["Dungeon. Öffnet ihn auf der Seite Dungeons."],
            run = function() if ns.ShowDungeon then ns.ShowDungeon(e.key) end end }
    end
    return out
end

-- The professions by their name or key ("Schneiderei", "tailoring"): a click opens the profession on the page
-- Berufe. From Search.ITEM_MIN characters (only then may the profession data be built).
local function professionHits(q)
    if #q < Search.ITEM_MIN then return {} end
    local page = ns.Panel and ns.Panel("professions")
    local Pr = ns.Prof
    if not page or not ns.Visible(page) or not Pr or not Pr.Available() then return {} end
    local out = {}
    for _, skill in ipairs(Pr.Skills()) do
        if #out >= M.RES_MAX then break end
        local name, key = Pr.Name(skill), Pr.Key(skill)
        if hit(name, q) or (type(key) == "string" and norm(key):sub(1, #q) == q) then
            out[#out + 1] = { text = name, tip = L["Beruf. Öffnet ihn auf der Seite Berufe."],
                run = function() if ns.ShowProfessions then ns.ShowProfessions(key or name) end end }
        end
    end
    return out
end

-- The bosses of the dungeons and raids: the names of the facts (English) and those of the loot data (the
-- client's language, as the scan saw them), each with its dungeon and its place in the game's order. A click
-- opens the dungeon at that boss.
local bosses, bossesFacts, bossesGear
local function bossIndex()
    local F = ns.DUNGEON_FACTS
    local list = type(F) == "table" and type(F.list) == "table" and F.list or nil
    local gear = rawget(ns, "GEAR")
    if bosses and bossesFacts == list and bossesGear == gear then return bosses end
    local out, seen, byKey = {}, {}, {}
    local function add(name, f, i)
        if type(name) ~= "string" or name == "" then return end
        local low = norm(name)
        local id = f.key .. "\1" .. low
        if seen[id] then return end
        seen[id] = true
        out[#out + 1] = { name = name, low = low, key = f.key, fact = f, i = i }
    end
    for _, f in ipairs(list or {}) do
        if type(f) == "table" and type(f.key) == "string" then
            byKey[f.key] = f
            for i, name in ipairs(type(f.order) == "table" and f.order or {}) do add(name, f, i) end
        end
    end
    local Dn = ns.Dungeons
    if type(gear) == "table" and type(gear.S) == "table" and Dn and Dn.SourceKey then
        for _, rec in ipairs(gear.S) do
            if type(rec) == "table" and (rec[1] == "D" or rec[1] == "X") and type(rec[3]) == "string" and rec[3] ~= "Trash" then
                local key = Dn.SourceKey(rec)
                local f = key and byKey[key]
                if f then
                    local npc = Dn.BossNpc and Dn.BossNpc(key, rec[3])
                    local at
                    for i, n in ipairs(type(f.npcs) == "table" and f.npcs or {}) do
                        if npc and n == npc then at = i break end
                    end
                    add(rec[3], f, at)
                end
            end
        end
    end
    bosses, bossesFacts, bossesGear = out, list, gear
    return out
end

local function bossHits(q)
    local page = ns.Panel and ns.Panel("dungeons")
    local Dn = ns.Dungeons
    if not page or not ns.Visible(page) or not Dn then return {} end
    local found = {}
    for _, e in ipairs(bossIndex()) do
        if e.low:find(q, 1, true) then found[#found + 1] = e end
    end
    table.sort(found, byStart(q))
    local out = {}
    for i = 1, math.min(#found, M.RES_MAX) do
        local e = found[i]
        local where = Dn.Name and Dn.Name(e.fact) or e.key
        out[i] = { text = e.name, tip = L["Boss in %s. Öffnet die Instanz bei ihm."]:format(where),
            run = function()
                if e.i and ns.ShowDungeonBoss then ns.ShowDungeonBoss(e.key, e.i)
                elseif ns.ShowDungeon then ns.ShowDungeon(e.key) end
            end }
    end
    return out
end

-- The dungeon quests by their title in the client's language (the game's, else the quest scan's) or the data's
-- English one; a click opens the quest's path on the page Dungeons. From Search.ITEM_MIN characters.
local quests, questsData, questsAt
local function questIndex()
    local d = ns.DUNGEON_QUESTS
    if type(d) ~= "table" or type(d.D) ~= "table" or type(d.Q) ~= "table" then return {} end
    if quests and questsData == d and now() - questsAt < 5 * Search.KEEP then return quests end
    local QL = _G.C_QuestLog
    local title = type(QL) == "table" and QL.GetTitleForQuestID
    local out, seen = {}, {}
    for dkey, list in pairs(d.D) do
        for _, qid in ipairs(type(list) == "table" and list or {}) do
            local rec = d.Q[qid]
            if type(rec) == "table" and not seen[qid] then
                seen[qid] = true
                local name
                if type(title) == "function" then
                    local ok, t = pcall(title, qid)
                    t = ok and ns.Plain(t) or nil
                    if type(t) == "string" and t ~= "" then name = t end
                end
                name = name or (ns.ScannedQuestTitle and ns.ScannedQuestTitle(qid)) or rec[1]
                if type(name) == "string" and name ~= "" then
                    local en = type(rec[1]) == "string" and rec[1] ~= name and norm(rec[1]) or nil
                    out[#out + 1] = { name = name, low = norm(name), en = en, key = dkey, qid = qid }
                end
            end
        end
    end
    quests, questsData, questsAt = out, d, now()
    return out
end

local function questHits(q)
    if #q < Search.ITEM_MIN then return {} end
    local page = ns.Panel and ns.Panel("dungeons")
    local Dn = ns.Dungeons
    if not page or not ns.Visible(page) or not Dn then return {} end
    local found = {}
    for _, e in ipairs(questIndex()) do
        if e.low:find(q, 1, true) or (e.en and e.en:find(q, 1, true)) then found[#found + 1] = e end
    end
    table.sort(found, byStart(q))
    local facts = {}
    for _, f in ipairs(Dn.Facts and Dn.Facts() or {}) do
        if type(f) == "table" and type(f.key) == "string" then facts[f.key] = f end
    end
    local out = {}
    for i = 1, math.min(#found, M.RES_MAX) do
        local e = found[i]
        local f = facts[e.key]
        local where = f and Dn.Name and Dn.Name(f) or e.key
        out[i] = { text = e.name, tip = L["Quest für %s. Öffnet ihren Weg auf der Seite Dungeons."]:format(where),
            run = function() if ns.ShowDungeonQuest then ns.ShowDungeonQuest(e.key, e.qid) end end }
    end
    return out
end

---------------------------------------------------------------------------
-- Keywords
---------------------------------------------------------------------------
-- Search words of a page (by its key) and of a settings section (by its key), German and English,
-- lower case: never shown, only matched at a word's start, so "dkp" finds the page Punkte and
-- "waypoint" the map. A word the name already holds needs no entry.
Search.PAGE_WORDS = {
    overview = "start home übersicht overview",   -- l10n-ok: search words
    raids = "sessions aufzeichnungen recorded",   -- l10n-ok: search words
    lineup = "aufstellung lineup gruppen groups einladen invite",   -- l10n-ok: search words
    raidcheck = "buffs flask fläschchen verbrauch consumables reparatur durability",   -- l10n-ok: search words
    raidlog = "log protokoll verlauf history",   -- l10n-ok: search words
    rolls = "loot vergabe würfeln roll dice",   -- l10n-ok: search words
    awards = "loot vergabe würfeln roll awards verteilen",   -- l10n-ok: search words
    stats = "statistik stats teilnahme attendance",   -- l10n-ok: search words
    points = "dkp epgp punkte points gebote bids",   -- l10n-ok: search words
    softres = "reserve reservierung sr softres",   -- l10n-ok: search words
    gear = "bis ausrüstung gear upgrade ziele goals wunschliste wishlist",   -- l10n-ok: search words
    dungeons = "instanz instance planer",   -- l10n-ok: search words
    raidjournal = "journal bosse bosses instanz instance",   -- l10n-ok: search words
    map = "wegpunkt waypoint pfeil arrow karte map",   -- l10n-ok: search words
    quests = "questweg questlog",   -- l10n-ok: search words
    professions = "berufe rezepte recipes crafting professions handwerk",   -- l10n-ok: search words
    scrolls = "magier mage schriftrollen scrolls",   -- l10n-ok: search words
    talents = "skillung talents build talentbaum",   -- l10n-ok: search words
    export = "website csv",   -- l10n-ok: search words
    members = "gilde mitglieder roster guild members",   -- l10n-ok: search words
    bank = "gildenbank guild bank",   -- l10n-ok: search words
    calendar = "termin raidkalender event calendar",   -- l10n-ok: search words
    duels = "duell duel",   -- l10n-ok: search words
    settings = "optionen options config einstellungen settings",   -- l10n-ok: search words
    about = "hilfe help befehle commands version",   -- l10n-ok: search words
    feedback = "bug fehler wunsch melden report",   -- l10n-ok: search words
    raidnote = "notiz note cooldowns cds einteilung assignments",   -- l10n-ok: search words
    planner = "bis planer planner ausrüstung gear modell model vorlagen templates ziele goals wunsch wish",   -- l10n-ok: search words
    calls = "lfg gruppe group suchen looking anmeldung signup aufruf call",   -- l10n-ok: search words
    tools = "werkzeuge tools scan drops",   -- l10n-ok: search words
    versions = "version versionen addon update wer who",   -- l10n-ok: search words
    characters = "twinks alts gold ruhe rested durability haltbarkeit characters",   -- l10n-ok: search words
    charitems = "taschen bags bank post mail inventar inventory items wer who",   -- l10n-ok: search words
    charlocks = "raid-id lockout reset cooldown cd abklingzeit transmutation",   -- l10n-ok: search words
    characcounts = "account accounts koppeln pair sync code link multiboxing zweitaccount",   -- l10n-ok: search words
}
Search.SECTION_WORDS = {
    points = "dkp epgp punkte points",   -- l10n-ok: search words
    rolls = "loot würfeln roll",   -- l10n-ok: search words
    rollwin = "würfeln roll dice fenster window",   -- l10n-ok: search words
    awards = "loot vergabe awards",   -- l10n-ok: search words
    map = "wegpunkt waypoint pfeil arrow karte map",   -- l10n-ok: search words
    softres = "reserve sr softres",   -- l10n-ok: search words
    signup = "anmeldung signup termin calendar",   -- l10n-ok: search words
    lineup = "aufstellung lineup einladen invite",   -- l10n-ok: search words
    bis = "bis ausrüstung gear upgrade",   -- l10n-ok: search words
    ui = "minimap größe scale ansicht view",   -- l10n-ok: search words
    chars = "twinks alts post mail tooltip",   -- l10n-ok: search words
    record = "aufnahme recording",   -- l10n-ok: search words
    questitems = "aufräumen taschen löschen überflüssig questitems clear clean bags delete",   -- l10n-ok: search words
}

local folded = {}   -- keyword text -> its folded words
local function wordHit(text, q)
    if type(text) ~= "string" then return false end
    local words = folded[text]
    if not words then
        words = {}
        for w in norm(text):gmatch("%S+") do words[#words + 1] = w end
        folded[text] = words
    end
    for _, w in ipairs(words) do
        if w:sub(1, #q) == q then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Pages and settings
---------------------------------------------------------------------------
-- The pages by name first, then those a keyword names.
local function pageHits(q)
    local out, named = {}, {}
    local function add(p)
        -- the tab in the tooltip: two pages may share a name (Raids in Raid and in Dungeons & Raids)
        local tab = ns.PanelGroup(p)
        for _, g in ipairs(ns.PANEL_GROUPS) do
            if g.key == tab then tab = g.label end
        end
        out[#out + 1] = { text = p.label, tip = L["Seite im Reiter %s."]:format(tab),
            run = function() ns.ShowPage(p.key) end }
    end
    for _, p in ipairs(ns.panels) do
        if #out >= M.RES_MAX then return out end
        if ns.Visible(p) and hit(p.label, q) then
            named[p.key] = true
            add(p)
        end
    end
    for _, p in ipairs(ns.panels) do
        if #out >= M.RES_MAX then break end
        if not named[p.key] and ns.Visible(p) and wordHit(Search.PAGE_WORDS[p.key], q) then add(p) end
    end
    return out
end

-- A setting by its label, tip, key or a choice's text (as ns.SettingHits, with the umlauts folded).
local function settingHit(it, q)
    if hit(it.label, q) or hit(it.tip, q) or hit(it.key, q) then return true end
    for _, c in ipairs(type(it.values) == "table" and it.values or {}) do
        if type(c) == "table" and hit(c[2], q) then return true end
    end
    return false
end

local function settingHits(q)
    local out = {}
    -- the sections first: by their name or their tab's ("Allgemein", "Raid", ...)
    for _, g in ipairs(ns.SettingsGroups and ns.SettingsGroups() or {}) do
        local tabHit = hit(g.label, q)
        for _, section in ipairs(g.sections or {}) do
            if #out >= M.RES_MAX then return out end
            if tabHit or hit(section.label, q) or wordHit(Search.SECTION_WORDS[section.key], q) then
                out[#out + 1] = { text = section.label,
                    tip = L["Einstellungen, Reiter %s. Öffnet den Abschnitt."]:format(g.label),
                    run = function() if ns.ShowSettingsSection then ns.ShowSettingsSection(section.key) end end }
            end
        end
    end
    for _, section in ipairs(ns.schema) do
        if ns.Visible(section) then
            for _, it in ipairs(section.items) do
                if #out >= M.RES_MAX then return out end
                if it.key and it.label and it.type ~= "desc" and ns.Visible(it) and settingHit(it, q) then
                    -- "label · Section": a sub-switch ("Ton", "Fenster zeigen") keeps its context (D-166); the
                    -- label first, so a narrow row cuts the section, not the switch
                    out[#out + 1] = { text = it.label .. " · " .. section.label,
                        tip = it.tip,
                        run = function() if ns.ShowSettings then ns.ShowSettings(it.label) end end }
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Commands
---------------------------------------------------------------------------
-- "/amisia <word> " into the chat line (the open one, else the chat opens with it): the player adds
-- what the command wants and sends it with Enter; nothing runs by the click itself.
local function commandToChat(text)
    local CU = _G.ChatFrameUtil
    if CU and CU.OpenChat then
        CU.OpenChat(text)
    elseif ChatFrame_OpenChat then
        ChatFrame_OpenChat(text)
    end
end

-- The commands of the help (ns.SlashHelpLines' rules: officers' only in the officer view, Forever's
-- only on Forever) by their words and their description, from Search.ITEM_MIN characters.
local function commandHits(q)
    if #q < Search.ITEM_MIN then return {} end
    local officer = ns.IsOfficerView()
    local out = {}
    for _, def in ipairs(ns.slash or {}) do
        if #out >= M.RES_MAX then break end
        if (officer or not def.officer) and (ns.FOREVER or not def.forever) then
            local found = wordHit(def.word, q) or wordHit(def.en, q) or hit(def.desc, q)
            for _, a in ipairs(def.aliases or {}) do found = found or wordHit(a, q) end
            if found then
                local word = ns.SlashWord(def)
                -- the bar shows the command alone (the arguments would not fit), the tooltip the rest
                out[#out + 1] = { text = "/amisia " .. word,
                    tip = (def.args and ("/amisia " .. word .. " " .. def.args .. "\n") or "")
                        .. (def.desc and (def.desc .. "\n") or "") .. L["Ein Klick schreibt den Befehl in die Chatzeile."],
                    run = function() commandToChat("/amisia " .. word .. " ") end }
            end
        end
    end
    return out
end

-- The own characters by name and the items they have (module Charaktere, Gear/CharItems.lua).
local function characterHits(q)
    if not ns.CharItems then return {} end
    return ns.CharItems.SearchHits(q, M.RES_MAX)
end

-- The hits of text: { { key, label, hits = { { text, label, tip, item, run } } } },
-- the groups without a hit left out; nothing under SEARCH_MIN characters.
function ns.Search(text)
    local q = norm(tostring(text or ""):match("^%s*(.-)%s*$") or "")
    if #q < M.SEARCH_MIN then return {} end
    local groups = {
        { key = "pages", label = L["Seiten"], find = pageHits },
        { key = "settings", label = L["Einstellungen"], find = settingHits },
        { key = "professions", label = L["Berufe"], find = professionHits },
        { key = "recipes", label = L["Rezepte"], find = recipeHits },
        { key = "dungeons", label = "Dungeons", find = dungeonHits },
        { key = "bosses", label = L["Bosse"], find = bossHits },
        { key = "quests", label = L["Quests"], find = questHits },
        { key = "items", label = "Items", find = itemHits },
        { key = "players", label = L["Spieler##Suche"], find = playerHits },
        { key = "characters", label = L["Deine Charaktere"], find = characterHits },
        { key = "commands", label = L["Befehle"], find = commandHits },
    }
    local out = {}
    for _, g in ipairs(groups) do
        -- a broken group must not stop the typing: its error goes to the client's handler
        local ok, hits = pcall(g.find, q)
        if not ok then
            ns.ReportError(hits)
        elseif #hits > 0 then
            out[#out + 1] = { key = g.key, label = g.label, hits = hits }
        end
    end
    return out
end

-- for the tests: forget the indexes
function Search._reset()
    items, itemsAt, itemsGear, players, playersAt, recipes, recipesData = nil, nil, nil, nil, nil, nil, nil
    bosses, bossesFacts, bossesGear, quests, questsData, questsAt = nil, nil, nil, nil, nil, nil
end

ns.Listen("DATA_CHANGED", function() players = nil end)
end)
