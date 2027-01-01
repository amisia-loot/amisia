-- The world the UI snapshots and the layout rules show (tools/ui_layout.py): an officer's raid with
-- members, loot, a finished roll round, awards and soft-reserves, a level 24 priest with professions.
-- Load with dofile(ADDON_DIR .. "/../tests/ui_scene.lua"); it returns S:
--   S.setup()             builds the world (once per runtime, before any page opens)
--   S.VIEWS[view]         the settings of a view (raider, officer, expert)
--   S.WINDOWS             the side windows: { key, view, open = fn() -> frame }
local S = {}

S.VIEWS = {
    raider = { ["ui.view"] = "raider", ["ui.expert"] = false },
    officer = { ["ui.view"] = "officer", ["ui.expert"] = false },
    expert = { ["ui.view"] = "officer", ["ui.expert"] = true },
    -- the expert view, the main window at its widest (tools/ui_layout.py sets the width, D-71)
    wide = { ["ui.view"] = "officer", ["ui.expert"] = true },
}

local LINK, LINK2, LINK3

function S.setup()
    RAID_CLASS_COLORS.MAGE = RAID_CLASS_COLORS.MAGE or { r = 0.25, g = 0.78, b = 0.92, colorStr = "ff3fc7eb" }
    RAID_CLASS_COLORS.ROGUE = RAID_CLASS_COLORS.ROGUE or { r = 1, g = 0.96, b = 0.41, colorStr = "fffff569" }
    STUB.class, STUB.level, STUB.faction = "PRIEST", 24, "Alliance"
    STUB.skills = { { name = "Berufe", header = true }, { name = "Schneiderei", rank = 120, id = 197 },
                    { name = "Verzauberkunst", rank = 95, id = 333 } }
    STUB.roster = {
        { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" },
        { name = "Chorf", class = "WARRIOR" }, { name = "Anna Bergmann", class = "PRIEST" },
        { name = "Bobbington", class = "MAGE", zone = "Shattrath" }, { name = "Kimtaro", class = "ROGUE" },
    }
    STUB.guild = {
        { name = "Vuloo", rank = 2 }, { name = "Fraktur", rank = 1 }, { name = "Chorf", rank = 3 },
        { name = "Anna Bergmann", rank = 4 }, { name = "Kimtaro", rank = 3, online = false },
    }
    STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
    LINK = STUB.item(32235, "Cursed Vision of Sargeras", 4)
    LINK2 = STUB.item(32837, "Warglaive of Azzinoth", 5)
    LINK3 = STUB.item(30000, "Gürtel der unendlichen Weiten", 4)
    STUB.loot = { { link = LINK, name = "Cursed Vision of Sargeras", src = "Creature-0-1-1-1-22917-1" },
                  { link = LINK2, name = "Warglaive of Azzinoth", src = "Creature-0-1-1-1-22917-1" } }
    STUB.target, STUB.targetGUID = "Illidan Stormrage", "Creature-0-1-1-1-22917-1"
    STUB.fire("LOOT_OPENED")
    -- a finished roll round and two awards
    NS.StartRoll(LINK, 5)
    STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format("Fraktur", 87, 1, 100))
    STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format("Anna Bergmann", 64, 1, 100))
    STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format("Chorf", 33, 1, 50))
    NS.StopRoll()
    local s = NS.Active()
    if s then
        NS.AddAwardTo(s, { name = "Fraktur", item = 32235, kind = "MS", src = "Illidan Stormrage" })
        NS.AddAwardTo(s, { name = "Anna Bergmann", item = 30000, kind = "OS", src = "Illidan Stormrage", note = "Tausch" })
    end
    NS.SetSoftRes("Vuloo 32235\nFraktur 32235\nBobbington 32837\nAnna Bergmann 30000\nGustav 32837\n")
    -- the officers' loot prio of two items
    STUB.prio("32837 1788000000 p:Kimtaro:Tank,c:WARRIOR:Furor,p:Bobbington,o Erst Tanks, dann DPS\n32235 1788000000 p:Anna_Bergmann:Heal,o")
    STUB.fire("LOOT_CLOSED")
    -- the guild bank: three learned materials, a count, the officers' needs, a pledge, a few log entries
    for i, m in ipairs({ { 61001, "Feuerkern", 3 }, { 61002, "Runenstoff", 1 }, { 61003, "Arkanit", 2 } }) do
        STUB.item(m[1], m[2], m[3])
        AmisiaDB.mats[m[1]] = { name = m[2], q = m[3], first = i }
    end
    NS.RebuildMats()
    AmisiaDB.bank = { at = STUB.now - 600, counts = { [61001] = 12, [61002] = 80, [61003] = 300 }, tabs = 3, filled = 3, total = 4, by = "Vuloo" }
    NS.SetBankNeed(61001, 40, 80)
    NS.SetBankNeed(61002, 50, 100)
    NS.SetBankNeed(61003, 100)
    AmisiaDB.bankPledges = { { name = "Anna Bergmann", item = 61001, count = 20, t = math.floor(STUB.now) - 3600 } }
    AmisiaDB.bankLog.tabs = { [1] = "Raidmaterial", [2] = "Rüstungen", [3] = "Verbrauchsgüter" }
    NS.MergeBankLog({
        { k = 1, y = "deposit", n = "Anna Bergmann", i = 61001, c = 20, ago = 1 },
        { k = 1, y = "withdraw", n = "Bobbington", i = 61002, c = 10, ago = 5 },
        { k = 2, y = "move", n = "Vuloo", i = 61003, c = 20, a = 2, b = 1, ago = 26 },
        { k = 0, y = "deposit", n = "Fraktur", i = 0, c = 1234567, ago = 30 },
        { k = 0, y = "repair", n = "Chorf", i = 0, c = 52340, ago = 50 },
    }, math.floor(STUB.now))
    AmisiaDB.bankLog.at = math.floor(STUB.now)
    -- two group loot rolls: one won, one still open
    _G.LOOT_ROLL_NEED = _G.LOOT_ROLL_NEED or "%s hat Bedarf ausgewählt für: %s"
    _G.LOOT_ROLL_GREED = _G.LOOT_ROLL_GREED or "%s hat Gier ausgewählt für: %s"
    _G.LOOT_ROLL_ROLLED_NEED = _G.LOOT_ROLL_ROLLED_NEED or "Bedarfswurf - %d für %s von %s"
    _G.LOOT_ROLL_WON = _G.LOOT_ROLL_WON or "%s gewinnt: %s"
    if NS.GroupRolls then NS.GroupRolls._resetMatchers() end
    STUB.rolls[1] = LINK3
    STUB.fire("START_LOOT_ROLL", 1, 60000, 1)
    for _, line in ipairs({ LOOT_ROLL_NEED:format("Anna Bergmann", LINK3), LOOT_ROLL_GREED:format("Chorf", LINK3),
                            LOOT_ROLL_ROLLED_NEED:format(71, LINK3, "Anna Bergmann"), LOOT_ROLL_WON:format("Anna Bergmann", LINK3) }) do
        STUB.fire("CHAT_MSG_LOOT", line, "", "", "", "")
    end
    STUB.rolls[2] = LINK2
    STUB.fire("START_LOOT_ROLL", 2, 60000, 2)
    STUB.fire("CHAT_MSG_LOOT", LOOT_ROLL_NEED:format("Kimtaro", LINK2), "", "", "", "")
    -- the officers' loot rules: three own (the disenchanter's name is missing) and an offer
    NS.Set("awards.bankName", "Bobbington")
    NS.AddLootRule({ k = "m", to = "bank" })
    NS.AddLootRule({ k = "q", q = 3, to = "de" })
    NS.AddLootRule({ k = "p", items = "32837", to = "Kimtaro" })
    AmisiaDB.lootRules.offer = { from = "Fraktur", rev = math.floor(STUB.now) + 5, at = math.floor(STUB.now),
        list = { AmisiaDB.lootRules.list[1], { id = "beef", k = "i", items = { 30000, 32235 }, to = "bank", by = "Fraktur" } } }
    -- the guild bids DKP: standings (the list shown to everyone) and the two awards' costs
    S.dkp()
    if s then
        for i, a in ipairs(s.awards) do NS.SetAwardPoints(s, a.id, i == 1 and 60 or 25) end
    end
end

-- DKP (bids, open) and EPGP standings.
function S.dkp()
    STUB.points("dkp\nCFG raid=10 boss=5 time=5 bench=10 mode=bid seal=0 min=10 step=5 pub=1\n"
        .. "P Vuloo 240\nP Fraktur 185\nP Chorf 90\nP Anna_Bergmann 310\nP Kimtaro 45\nP Bobbington 1200\n#END")
end
function S.epgp()
    STUB.points("epgp\nCFG raid=10 boss=10 time=5 bench=10 base=100 minep=50 scale=100 ref=66 os=50 pub=1\n"
        .. "P Vuloo 1240 380\nP Fraktur 985 120\nP Chorf 40 0\nP Anna_Bergmann 1310 640\nP Kimtaro 450 75\nP Bobbington 2200 1500\n#END")
end

-- A raid night with twelve characters and many awards for the loot table (F-417).
function S.lootGrid()
    local names = { { "Pentum Gremium", "WARRIOR" }, { "Vulo Vultrox", "PRIEST" }, { "Firez Jr", "MAGE" }, { "Sub Suey", "ROGUE" }, { "Priestulus Priest", "PRIEST" },
        { "Herr Maier", "WARRIOR" }, { "Chain Sy", "SHAMAN" }, { "Jugo Rette", "MAGE" }, { "Corpus Jr", "ROGUE" }, { "Laurent Chlodwig", "PRIEST" }, { "Ziepel Jr", "SHAMAN" }, { "Zdar Jr", "MAGE" } }
    local d, pool = NS.Data("GEAR"), {}
    for id, row in pairs(d.I) do if row[5] == 4 and (row[7] or 0) >= 60 and NS.Gear.GROUP[row[1]] then pool[#pool + 1] = id end end
    table.sort(pool)
    local t = math.floor(STUB.now) - 90000
    local s = { id = "lootgrid", date = date("%Y-%m-%d", t), zone = "Die Tiefengrabhügel", instanceID = 3052, start = t, last = t + 7200, members = {}, loot = {}, items = {},
        drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
    for i, n in ipairs(names) do
        s.members[n[1]] = { class = n[2], first = t, last = t }
        for k = 1, i == 12 and 0 or math.max(1, 15 - i) do
            local id = pool[(i * 37 + k * 53) % #pool + 1]
            STUB.item(id, "Verderbtes Fundstück " .. id, 4)
            s.awards[#s.awards + 1] = { id = ("%012x"):format(i * 100 + k), name = n[1], item = id, t = t + k * 300, kind = k % 3 == 0 and "OS" or "MS", src = "Khalith die Schreckensspinnerin", to = "player" }
        end
    end
    -- the slots and levels of the item data, not the stub's one helmet
    C_Item.GetItemInfoInstant = function() return nil end
    C_Item.GetDetailedItemLevelInfo = function(id) local row = NS.Gear.Item(id) return row and row[7] end
    table.insert(AmisiaDB.sessions, 1, s)
    NS.Fire("DATA_CHANGED")
end

-- Awarded items still in the own bags (the trade helper, Handover.lua): Anna's belt with 72 minutes
-- and Fraktur's helm with 25 minutes to trade.
function S.handover()
    STUB.bags[0] = { LINK3, LINK }
    STUB.bagInfo[0] = { [1] = { guid = "Item-1-A", trade = "1 Std. 12 Min." }, [2] = { guid = "Item-1-B", trade = "25 Min." } }
    STUB.fire("BAG_UPDATE_DELAYED")
    STUB.tick(1)
end

-- A raid night's sign-ups (the lineup, Lineup.lua): a bot's text with headings, 22 guild members,
-- a likely, an ambiguous and an unknown name, a guest from the group, the bench and the absent;
-- then "Automatisch einteilen" with one held player.
local lineupDone
-- the names the German client gives the spells of the lineup's buffs (F-224; the stub has no C_Spell)
local BUFF_NAMES = {
    int = "Arkane Intelligenz", sta = "Machtwort: Seelenstärke", spirit = "Göttlicher Willen", shadow = "Schattenschutz",
    wild = "Mal der Wildnis", kings = "Segen der Könige", might = "Segen der Macht", wisdom = "Segen der Weisheit",
    devotion = "Aura der Hingabe", retri = "Aura der Vergeltung", conc = "Aura der Konzentration",
    fireres = "Aura des Feuerwiderstands", battle = "Schlachtruf", command = "Befehlsruf", windfury = "Totem des Windzorns",
    soe = "Totem der Erdstärke", goa = "Totem der luftgleichen Anmut", manaspring = "Totem der Manaquelle",
    healstream = "Totem des heilenden Flusses", flametongue = "Totem der Flammenzunge", tremor = "Totem des Erdstoßes",
    poisontotem = "Totem der Giftreinigung", trueshot = "Aura des Volltreffers", lotp = "Rudelführer", moonkin = "Mondkin-Aura",
    bloodpact = "Blutpakt", sunder = "Rüstung zerreißen", expose = "Rüstung schwächen", faerie = "Feenfeuer",
    elements = "Fluch der Elemente", reckless = "Fluch der Tollkühnheit", mark = "Mal des Jägers",
    demo = "Demoralisierender Ruf", thunder = "Donnerknall", jow = "Richturteil der Weisheit", jol = "Richturteil des Lichts",
    scorch = "Verbessertes Versengen", chill = "Winterkälte", weaving = "Schattenwirken", vtouch = "Vampirberührung",
    rebirth = "Wiedergeburt", soulstone = "Seelenstein herstellen", healthstone = "Gesundheitsstein herstellen",
    curse = "Fluch aufheben", magic = "Magiebannung", poison = "Vergiftung heilen", disease = "Krankheit heilen",
    tranq = "Einlullender Schuss", fearward = "Furchtzauberschutz", innervate = "Anregen", manatide = "Totem der Manaflut",
}
-- The gear planner on the main hand's enchantments: a dagger with Healing Spells +55 on it, Spell Power +30 chosen; mats: the materials.
function S.enchanted(mats)
    local link = STUB.item(13964, "Hexenklinge", 3)
    local it, worn = STUB.items[13964], STUB.worn
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_WEAPONMAINHAND", 2, 15, 57
    it.stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 35, ITEM_MOD_SPELL_POWER_SHORT = 8 }
    STUB.worn = setmetatable({ [16] = link:gsub("item:13964:%d*:", "item:13964:2505:") }, { __index = worn })
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
    NS.Enchants.SetGoal("MAINHAND", 2504)
    NS.ShowPlanner("enchant", nil, "MAINHAND")
    if mats then NS.PageFrame("planner").enchMats:Click() end
    STUB.worn = worn
end
function S.lineup()
    -- the planner's lists, not the buffs (a shot of the buffs turns them on)
    if NS._lineupBuffs then NS._lineupBuffs(false) end
    if lineupDone then return end
    lineupDone = true
    if NS.LineupBuffSpell and NS.HasData("RAIDBUFFS") then
        local byId = {}
        for _, d in ipairs(NS.Data("RAIDBUFFS").entries) do byId[d[4]] = BUFF_NAMES[d[1]] end
        NS.LineupBuffSpell = function(spell, icon) return byId[spell], icon ~= 0 and icon or nil end
    end
    local add = {
        { "Bob Eisherz", "WARRIOR" }, { "Grimm Felsfaust", "WARRIOR" }, { "Lina Sonnfeld", "PALADIN" },
        { "Mara Quell", "SHAMAN" }, { "Tobi Hain", "DRUID" }, { "Ella Licht", "PRIEST" }, { "Rurik Stahl", "WARRIOR" },
        { "Sven Dorn", "ROGUE" }, { "Jo Klinge", "ROGUE" }, { "Uli Donner", "SHAMAN" }, { "Pia Pfeil", "HUNTER" },
        { "Nora Frost", "MAGE" }, { "Zed Schatten", "WARLOCK" }, { "Ida Funke", "MAGE" }, { "Vulo Hunt", "HUNTER" },
        { "Vulo Pala", "PALADIN", 52 }, { "Kai Wind", "HUNTER" }, { "Eda Glut", "WARLOCK" },
    }
    for _, a in ipairs(add) do
        STUB.guild[#STUB.guild + 1] = { name = a[1], class = a[2], rank = 3, level = a[3], online = a[1] ~= "Ida Funke" }
    end
    STUB.guild[1].class, STUB.guild[2].class, STUB.guild[3].class = "PRIEST", "SHAMAN", "WARRIOR"
    STUB.guild[4].class, STUB.guild[5].class = "PRIEST", "ROGUE"
    STUB.fire("GUILD_ROSTER_UPDATE")
    STUB.tick(11)
    NS.SetLineupText(table.concat({
        "**Geschmolzener Kern** Donnerstag 20:00",
        "Tanks (3)", "1. :Warrior: Bob Eisherz", "2. :Warrior: Grimm Felsfaust", "3. :Paladin: Lina Sonnfeld",
        "Heiler (5)", "Mara Quell", "Tobi Hain", "Ella Licht", "Anna", "Vuloo",
        "Nahkampf", "Rurik Stahl", "Sven Dorn", "Jo Klinge", "Uli Donner", "Chorf", "Kimtaro",
        "Fernkampf", "Pia Pfeil", "Nora Frost", "Zed Schatten", "Ida Funke", "Bobbington", "Vulo", "Kai Windd",
        "Ersatz", "Eda Glut", "Fraktur", "Abgemeldet", "Niemand Nirgends",
    }, "\n"))
    NS.LineupAutoAssign()
    local n = NS.LineupNight()
    for i, e in ipairs(n.list) do
        if e.n == "Nora Frost" then NS.LineupHold(nil, i, true) end
    end
end

-- The members page (F-104): the lineup's guild with zones, some offline with their last time online,
-- a note, and the professions of a few members from the recipe exchange (as lists of recipes).
local membersDone
function S.members()
    S.lineup()
    if membersDone then return end
    membersDone = true
    local zones = { "Sturmwind", "Eisenschmiede", "Tanaris", "Silithus", "Winterquell", "Brennende Steppe", "Feralas" }
    local away = { { 0, 0, 2, 19 }, { 0, 0, 0, 5 }, { 0, 1, 3, 0 } }
    local off = 0
    for i, m in ipairs(STUB.guild) do
        m.zone = zones[(i - 1) % #zones + 1]
        m.level = m.level or 60
        if m.online == false then
            off = off + 1
            m.last = away[(off - 1) % #away + 1]
        end
    end
    STUB.guild[2].note = "Kasse und Bank"
    -- the recipe exchange is the gear module's (a run "without gear" has none, F-202)
    if not NS.DropsToday then return end
    local D = NS.DropsToday()
    local function list(n)
        local out = {}
        for k = 1, n do out[k] = tostring(100000 + k) end
        return table.concat(out, ",")
    end
    AmisiaDB.crafters = AmisiaDB.crafters or { v = 1, src = {}, c = {} }
    local c = AmisiaDB.crafters.c
    c["Fraktur"] = { via = "Fraktur", self = true, seen = D - 3, p = {
        [171] = { r = 225, m = 300, l = list(84) }, [182] = { r = 240, m = 300, l = list(1) },
        [185] = { r = 150, m = 225, l = list(20) }, [129] = { r = 225, m = 225, l = list(12) },
        [356] = { r = 90, m = 150, l = list(1) } } }
    c["Chorf"] = { via = "Chorf", self = true, seen = D, p = {
        [164] = { r = 300, m = 300, l = list(140) }, [186] = { r = 285, m = 300, l = list(9) } } }
    c["Bob Eisherz"] = { via = "Bob Eisherz", self = true, seen = D - 1, p = {
        [202] = { r = 180, m = 225, l = list(40) }, [197] = { r = 60, m = 75, l = list(15) }, [185] = { r = 30, m = 75, l = list(4) } } }
    if NS.Crafters then NS.Crafters.Changed() end   -- the module Berufe (F-370)
    STUB.fire("GUILD_ROSTER_UPDATE")
    STUB.tick(11)
end

-- The page Aufrufe (F-211): three calls of the guild (a dungeon by its key with a note, a quest with a time, a
-- full call for help); the form; the own call with four sign-ups (one in the group, one invited, one offline).
local callsDone
function S.calls(mode)
    S.members()
    if not callsDone then
        callsDone = true
        local at = GetServerTime() + 5400
        STUB.fire("CHAT_MSG_ADDON", "Amisia", "1EA\tabcd\t2\tD\tsmcath\tKathedrale\t38\t0\t1/1/3\t0/1/2\t0/0/1\tO\tQuest Herod, bitte mit Schlüssel", "GUILD", "Fraktur")
        STUB.fire("CHAT_MSG_ADDON", "Amisia", "1EA\tbeef\t1\tQ\t-\tDie Feste von Grim Batol\t45\t" .. at .. "\t0/1/2\t0/0/1\t0/0/0\tO\t-", "GUILD", "Chorf")
        STUB.fire("CHAT_MSG_ADDON", "Amisia", "1EA\tcafe\t5\tH\t-\tHilfe bei der Elitequest\t30\t0\t0/1/2\t0/1/2\t0/1/2\tF\tAm Turm", "GUILD", "Anna Bergmann")
        STUB.tick(1)
    end
    NS.ShowPage("calls")
    if mode == "mine" and not NS.GuildCalls.Own() then
        NS.GuildCalls.Create({ art = "D", key = "smcath", title = "Scharlachrotes Kloster: Kathedrale", min = 38, at = 0,
            need = { T = 1, H = 1, S = 3 }, note = "Quest Herod" })
        local own = NS.GuildCalls.Own()
        own.signups = {
            { n = "Fraktur", r = "H", l = 40, c = "SHAMAN", t = time() }, { n = "Chorf", r = "T", l = 41, c = "WARRIOR", t = time() },
            { n = "Anna Bergmann", r = "S", l = 39, c = "PRIEST", t = time() }, { n = "Kimtaro", r = "S", l = 38, c = "ROGUE", t = time() },
        }
    end
    NS.GuildCalls.PageMode(mode or "list")
    NS.Refresh()
end

-- The page Amisia-Versionen (F-237): the lineup's guild, eight hellos (several versions, an officer, modules from none
-- to all, four languages, one offline, one older than 2.104.0), a guild question whose answers are in (the online
-- members without a hello: "kein Amisia?") and a raid question (Bobbington, in the raid without an answer).
local versionsDone
function S.versions(tab)
    S.members()
    if not versionsDone then
        versionsDone = true
        local own = NS.VERSION
        for _, h in ipairs({ { "Fraktur", own, "O", "rgdt", "deDE" }, { "Chorf", "2.109.0", "-", "rg", "enUS" },
            { "Anna Bergmann", own, "-", "rgdt", "frFR" }, { "Bob Eisherz", own, "-", "rgdt", "deDE" },
            { "Lina Sonnfeld", own, "-", "r", "deDE" }, { "Mara Quell", "2.108.1", "-", "rgd", "deDE" },
            { "Kimtaro", "2.100.0", "-", "rg", "deDE" }, { "Tobi Hain", own, "-", "rgdt", "esES" } }) do
            STUB.fire("CHAT_MSG_ADDON", "Amisia", ("1HI\t%s\t1\t%s\t-\t%s\t%s"):format(h[2], h[3], h[4], h[5]), "GUILD", h[1],
                "", 0, 0, "", 0)
        end
        STUB.tick(1)
        NS.VersionAsk("guild")
        NS.VersionAsk("raid")
        STUB.tick(17)
    end
    NS.VersionsPageState(tab or "all", false)
    NS.ShowPage("versions")
    NS.Refresh()
end

-- The duels page (F-106): an evening at the duel spot of Durotar: duels of strangers and own ones,
-- a flight, players without a class, a tournament of three duels; the view chosen by the caller.
local duelsDone
function S.duels(view, class)
    if not duelsDone then
        duelsDone = true
        local cast = { { "Tuoppi Foreverpvp", "WARLOCK" }, { "Dark Merlin", "PRIEST" }, { "Kovu Foreverpvp", "DRUID" },
            { "Itskchief Foreverpvp" }, { "Fastwizard Fastwizard", "MAGE" }, { "Mcvisa Ppc" }, { "Saltar Grande", "HUNTER" },
            { "Two Foreverpvp", "PRIEST" }, { "Hydra Foreverpvp", "PRIEST" }, { "Illi Foreverpvp" },
            { "Rook Foreverpvp", "ROGUE" }, { "Curzy Foreverpvp", "PALADIN" }, { "Mitza Lock", "WARLOCK" },
            { "Worstclass Foreverpvp", "WARRIOR" }, { "Ggwp Foreverpvp", "SHAMAN" }, { "Vuloo", "PRIEST" } }
        local d = AmisiaDB.duels
        d.zones = { "Durotar · Tor von Orgrimmar", "Durotar" }
        local now = math.floor(STUB.now)
        for i = 1, 40 do
            local a, b = cast[(i * 7) % #cast + 1], cast[(i * 3 + 1) % #cast + 1]
            if a == b then b = cast[(i * 3 + 2) % #cast + 1] end
            local tour = i > 37 and "\t1" or ""
            d.list[#d.list + 1] = ("%d\t%s\t%s\t%d\t%s"):format(now - (40 - i) * 95, a[1], b[1], i % 3 == 0 and 2 or 1,
                i % 9 == 0 and "F" or "K") .. tour
        end
        for _, e in ipairs(cast) do if e[2] then d.cls[e[1]] = e[2] end end
        d.tour = { n = 1 }
        NS.Duels.Changed()
    end
    AmisiaDB.settings.window = AmisiaDB.settings.window or {}
    AmisiaDB.settings.window.duels = { view = view or "hist", class = class or "all" }
    NS.ShowDuels()
end

-- The game calendar (Raid/Calendar.lua): tonight's raid "Geschmolzener Kern" (an hour from now),
-- a meeting and Onyxia later; the raid's invite list holds names of the pasted list (one declined,
-- one tentative) and names only the calendar knows.
local calendarDone
function S.calendar()
    if calendarDone then return end
    calendarDone = true
    STUB.calendar({ events = {
        { title = "Geschmolzener Kern", at = STUB.now + 3600, eventType = 0, id = 31, inviteStatus = 3 },
        { title = "Gildentreffen", days = 2, eventType = 3, id = 32 },
        { title = "Onyxia", days = 4, eventType = 0, id = 33, inviteStatus = 6 },
    }, invites = { [31] = {
        { name = "Bob Eisherz", classFilename = "WARRIOR", level = 60, inviteStatus = 6 },
        { name = "Mara Quell", classFilename = "SHAMAN", level = 60, inviteStatus = 8 },
        { name = "Sven Dorn", classFilename = "ROGUE", level = 60, inviteStatus = 2 },
        { name = "Vuloo", classFilename = "PRIEST", level = 60, inviteStatus = 3 },
        { name = "Lea Morgen", classFilename = "MAGE", level = 60, inviteStatus = 6 },
        { name = "Tim Abend", classFilename = "DRUID", level = 60, inviteStatus = 5 },
        { name = "Ute Still", classFilename = "PRIEST", level = 60, inviteStatus = 7 },
    } } })
    STUB.guild[#STUB.guild + 1] = { name = "Lea Morgen", class = "MAGE", rank = 3 }
    STUB.guild[#STUB.guild + 1] = { name = "Tim Abend", class = "DRUID", rank = 3 }
    STUB.guild[#STUB.guild + 1] = { name = "Ute Still", class = "PRIEST", rank = 4, online = false }
    STUB.fire("GUILD_ROSTER_UPDATE")
    STUB.tick(11)
    NS.SignupLoadTerms()
    STUB.tick(1)
end

-- The sign-ups from Amisia this client keeps for tonight's raid (the raid calendar window): every
-- role, tentative and signed off ones, a long note.
local rcSignupsDone
function S.raidCalendarSignups()
    S.calendar()
    if rcSignupsDone then return end
    rcSignupsDone = true
    local ev = NS.Cal.Events()[1]
    local keep, t = NS._signup.keepSeen, math.floor(STUB.now)
    keep(ev.night, "Pia Pfeil", { s = "A", r = "R", c = "HUNTER", t = t, w = "komme 20:15" })
    keep(ev.night, "Jo Klinge", { s = "X", r = "M", c = "ROGUE", t = t, w = "Nachtschicht, sorry" })
    keep(ev.night, "Lea Morgen", { s = "A", r = "R", c = "MAGE", t = t, w = "Feuer" })
    keep(ev.night, "Bob Eisherz", { s = "A", r = "T", c = "WARRIOR", t = t })
    keep(ev.night, "Hanna Licht", { s = "A", r = "H", c = "PALADIN", t = t,
        w = "komme etwas später, muss noch das Kind ins Bett bringen" })
    keep(ev.night, "Kai Fels", { s = "A", r = "M", c = "WARRIOR", t = t })
    keep(ev.night, "Nele Mond", { s = "V", r = "H", c = "DRUID", t = t, w = "vielleicht" })
    keep(ev.night, "Olaf Grimm", { s = "V", r = "T", c = "PALADIN", t = t })
    keep(ev.night, "Rike Sturm", { s = "X", r = "R", c = "WARLOCK", t = t, w = "Urlaub" })
end

-- Tonight's lineup with the calendar's invite list and two sign-ups from Amisia (a note, a sign-off).
local lineupCalDone
function S.lineupCalendar()
    S.lineup()
    S.calendar()
    if lineupCalDone then return end
    lineupCalDone = true
    local ev = NS.Cal.Events()[1]
    NS.LineupReadCalendar(ev, function() end)
    STUB.tick(1)
    local night = ev.night
    NS.LineupSignup(night, "Pia Pfeil", { s = "A", r = "R", c = "HUNTER", t = math.floor(STUB.now), w = "komme 20:15" }, false)
    NS.LineupSignup(night, "Jo Klinge", { s = "X", r = "M", c = "ROGUE", t = math.floor(STUB.now) }, false)
    NS.LineupSignup(night, "Lea Morgen", { s = "A", r = "R", c = "MAGE", t = math.floor(STUB.now), w = "Feuer" }, false)
end

-- The raid check (Raid/RaidCheck.lua): the scene's raid with buffs (a flask, elixirs, food, class
-- buffs; one raider out of sight with an own report, one without anything), the own reports of
-- three raiders (durability red, orange, fine; empty and unenchanted slots; free points), and raid
-- IDs of the account and of the guild (Molten Core: locked, free, heard from another).
local raidCheckDone
function S.raidCheck()
    S.lineup()
    if raidCheckDone then return end
    raidCheckDone = true
    local function aura(id, dur) return { name = "Buff " .. id, spellId = id, duration = dur, expirationTime = GetTime() + dur - 300 } end
    local auras = {
        raid1 = { aura(17626, 7200), aura(19705, 900), aura(10938, 1800), aura(10157, 1800) },
        raid2 = { aura(17538, 3600), aura(11390, 3600), aura(11405, 3600), aura(11348, 3600), aura(11349, 3600), aura(11371, 3600), aura(11396, 3600),
                  aura(19705, 900), aura(10938, 1800) },
        raid3 = { aura(10938, 1800), aura(10157, 1800) },
        raid4 = { aura(17627, 7200), aura(10938, 1800) },
        raid6 = { aura(17626, 7200), aura(19705, 900), aura(10938, 1800), aura(10157, 1800) },
    }
    auras.player = auras.raid1
    _G.C_UnitAuras = { GetAuraDataByIndex = function(unit, i) local l = auras[unit] return l and l[i] end }
    _G.UnitIsVisible = function(u) return u ~= "raid5" end
    STUB.playerRaidIndex = 1
    local answers = NS._raidcheck.answers()
    local t = math.floor(STUB.now)
    answers["fraktur"] = { name = "Fraktur", at = t - 120, dur = 24, below = 2, ilvl = 61.3, empty = {}, unench = { 9, 8 }, free = 0, heard = true,
                           cons = { elixirs = { {}, {} }, food = {}, have = {} } }
    answers["chorf"] = { name = "Chorf", at = t - 40, dur = 46, below = 0, ilvl = 58.1, empty = { 18 }, unench = {}, free = 2, heard = true,
                         cons = { elixirs = {}, have = {} } }
    answers["bobbington"] = { name = "Bobbington", at = t - 300, dur = 88, below = 0, ilvl = 60.4, empty = {}, unench = { 15 }, free = 0, heard = true,
                              cons = { flask = {}, elixirs = {}, food = {}, have = {} } }
    local st = AmisiaDB.raidcheck
    local r = t + 3 * 86400
    st.names[409] = "Geschmolzener Kern"
    st.names[249] = "Onyxias Hort"
    st.own["Vuloo"] = { at = t, c = "PRIEST", l = 24, ids = {} }
    st.own["Vulo Pala"] = { at = t - 3600, c = "PALADIN", l = 52, ids = { { m = 409, d = 9, r = r, k = 4, t = 10 } } }
    st.heard["Vulo Hunt"] = { by = "Vulo Hunt", at = t - 600, c = "HUNTER", l = 60, ids = { { m = 409, d = 9, r = r, k = 10, t = 10 },
                                                                                          { m = 249, d = 9, r = r, k = 1, t = 1 } } }
    st.heard["Bob Eisherz"] = { by = "Bob Eisherz", at = t - 900, c = "WARRIOR", l = 60, ids = {} }
    st.heard["Grimm Felsfaust"] = { by = "Bob Eisherz", at = t - 900, c = "WARRIOR", l = 60, ids = { { m = 409, d = 9, r = r, k = 2, t = 10 } } }
    st.heard["Mara Quell"] = { by = "Mara Quell", at = t - 60, c = "SHAMAN", l = 60, ids = {} }
    STUB.alts("Vulo_Pala Vulo_Hunt\nGrimm_Felsfaust Bob_Eisherz")
    -- the members page's item levels (F-210): heard by AC
    AmisiaDB.guildChars = { v = 1, list = { ["Bob Eisherz"] = { main = "Bob Eisherz", il = 63, at = t - 900, by = "Bob Eisherz", self = true },
        ["Grimm Felsfaust"] = { main = "Bob Eisherz", il = 48, at = t - 900, by = "Bob Eisherz" },
        ["Anna Bergmann"] = { il = 57, at = t - 3 * 86400 } } }
    NS.RaidIDsChoose(409)
    NS.Set("raidcheck.chat", true)
end

-- A priest build with every talent state: full (gold frame, glow), partly learned, reachable,
-- locked, met and unmet prerequisite lines.
function S.priestPlan()
    local plan = NS.Talents.NewPlan("PRIEST")
    plan.ranks[105849], plan.ranks[105850], plan.ranks[105846] = 5, 1, 3
    plan.ranks[105848], plan.ranks[105845] = 3, 1   -- since 70425 Improved Power Word: Shield is in row 2 (10 points)
    plan.ranks[105833], plan.ranks[105832] = 5, 1
    return plan
end

-- The page Feedback (F-130): own reports in every state on a character that reaches the author;
-- author: the author's inbox (open and done reports, the first one chosen), shown as him.
-- The priest outside the raid, in Westfall, the zones of the Eastern Kingdoms and Kalimdor known to the
-- client (those of Stormwind's neighbourhood with their place in the world), a target at Sentinel Hill
-- and the player facing north-west.
local mapWorldDone = false
function S.mapWorld()
    STUB.instance = { type = "none" }
    STUB.place.map = 1436
    STUB.map.pos = { x = 0.42, y = 0.3 }
    _G.GetPlayerFacing = function() return 0.8 end
    if mapWorldDone then return end
    mapWorldDone = true
    STUB.maps[1415] = { name = "Östliche Königreiche", parent = 947, mapType = 2 }
    STUB.maps[1414] = { name = "Kalimdor", parent = 947, mapType = 2 }
    local zones = {
        [1436] = { "Westfall", 1415, { 0, 0, 1000, 1000, 1000 } }, [1429] = { "Wald von Elwynn", 1415, { 0, 1000, 0, 1200, 900 } },
        [1453] = { "Sturmwind", 1415, { 0, 600, -200, 600, 500 } }, [1433] = { "Rotkammgebirge", 1415, { 0, 2200, 200, 800, 700 } },
        [1431] = { "Dämmerwald", 1415, { 0, 1100, 1000, 1000, 800 } }, [1426] = { "Dun Morogh", 1415, { 0, 1500, -2600, 1600, 1200 } },
        [1455] = { "Eisenschmiede" }, [1432] = { "Loch Modan" }, [1437] = { "Sumpfland" }, [1424] = { "Vorgebirge des Hügellands" },
        [1421] = { "Silberwald" }, [1434] = { "Schlingendorntal" }, [1435] = { "Sümpfe des Elends" }, [1418] = { "Ödland" },
        [1438] = { "Teldrassil", 1414 }, [1439] = { "Dunkelküste", 1414 }, [1440] = { "Eschental", 1414 },
        [1413] = { "Brachland", 1414 }, [1442] = { "Steinkrallengebirge", 1414 }, [1457] = { "Darnassus", 1414 },
        [1411] = { "Durotar", 1414 }, [1412] = { "Mulgore", 1414 }, [1456] = { "Donnerfels", 1414 }, [1454] = { "Orgrimmar", 1414 },
        [1443] = { "Desolace", 1414 }, [1441] = { "Tausend Nadeln", 1414 }, [1445] = { "Düstermarschen", 1414 },
    }
    for id, z in pairs(zones) do
        local w = z[3]
        STUB.maps[id] = { name = z[1], parent = z[2] or 1415, mapType = 3,
            world = w and { w[1], w[2], w[3], w[4], w[5] } or nil }
    end
    -- the map is the module Dungeons & Raids', the BiS state the module Ausrüstung's (F-228)
    if not NS.Map then return end
    NS.Map._reset()
    if NS.BisBump then NS.BisBump() end
    NS.MapSetPoint({ map = 1436, x = 0.565, y = 0.476 }, "Questgeber Gryan Stoutmantle", "Q:65")
end

function S.feedback(author)
    STUB.faction = "Horde"
    local fb = AmisiaDB.feedback
    local now = time()
    fb.out = {
        { id = now .. "-1", kind = "B", text = "Rangliste zeigt falsche Stufe", meta = { v = "2.52.0" }, at = now - 60, state = "wait", tries = 1, next = now + 1800 },
        { id = now .. "-2", kind = "W", text = "Eine Suche in der Wunschliste wäre schön", meta = { v = "2.52.0" }, at = now - 3600, state = "done", tries = 1, next = 0 },
        { id = now .. "-3", kind = "B", text = "Ging nie an", meta = { v = "2.51.0" }, at = now - 90000, state = "lost", tries = 10, next = 0 },
    }
    fb.inbox = {
        { id = "1-1", from = "Kim Eisherz", kind = "B", text = "Rangliste zeigt falsche Stufe\nnach dem Stufenaufstieg", at = now - 120,
          meta = { v = "2.52.0", g = "f", loc = "deDE", cls = "MAGE", lvl = 23, page = "duels", err = "Amisia/UI/Pages/Duels.lua:12: attempt to index nil" } },
        { id = "1-2", from = "Pug", kind = "W", text = "Bitte eine Spalte für die Zone", at = now - 7200, meta = { v = "2.51.0", g = "f", loc = "enUS" } },
        { id = "1-3", from = "Ann Ally", kind = "W", text = "Mehr Farben", at = now - 90000, done = true, meta = { v = "2.50.1", g = "f", loc = "deDE" } },
    }
    local player = STUB.player
    if author then STUB.player = "Vulo Vultrox" end
    NS.ShowFeedback(author and "inbox" or "write")
    STUB.player = player
end

-- Run times (F-166): the Deadmines with a best run, two more runs (one not finished) and, for the
-- window, a running clock 12:34 in with three bosses down (Miner Johnson skipped), 4325 mob XP, 1g 46s
-- 20c looted and one of its three rares seen dead (F-180).
local DM = { 2741, 2742, 3676, 2743, 2744, 2745, 2746, 2747 }
function S.runTimes(live)
    local now = math.floor(STUB.now)
    local function run(at, t, splits, d, c)
        local s = {}
        for i, v in ipairs(splits) do if v then s[DM[i]] = v end end
        return { at = at, t = t, s = s, n = 5, c = c or "Vuloo", d = d }
    end
    local best = run(now - 86400, 1452, { 90, 250, false, 420, 610, 800, 1010, 1452 }, true)
    AmisiaDB.runTimes = { v = 1, live = {}, last = {}, inst = { deadmines = { nm = "Die Todesminen", best = best,
        seg = { [2741] = { t = 85, at = now - 3 * 86400, c = "Fraktur" }, [2742] = { t = 150, at = best.at, c = "Vuloo" } },
        runs = { run(now - 3600, 610, { 100, 270, false, 455, 610 }, nil, "Vuloo"), best,
                 run(now - 3 * 86400, 1530, { 85, 300, 410, 520, 700, 880, 1100, 1530 }, true, "Fraktur") } } } }
    NS.RunTimes.Loaded()
    NS.RunTimes._reset()
    if live then
        AmisiaDB.runTimes.live[NS.UnitFullName("player")] = { k = "deadmines", i = 36, nm = "Die Todesminen", at = now - 754, r = 1,
            s = { [2741] = 95, [2742] = 238, [2743] = 431 }, n = 5, x = 4325, g = 14620, rk = { [599] = true } }
    end
end

-- The run window in Blackrock Depths (F-180): 21 bosses in three rows, eleven of them down, 48210 mob
-- XP, 12g 7s looted, its one rare not seen yet; no best run.
function S.runTimesMany()
    local now = math.floor(STUB.now)
    local enc = { 227, 228, 229, 230, 231, 232, 233, 234, 235, 236, 237, 238, 239, 240, 241, 2791, 242, 243, 244, 2789, 2790 }
    local s = {}
    for i = 1, 11 do s[enc[i]] = i * 150 end
    AmisiaDB.runTimes = { v = 1, live = {}, last = {}, inst = {} }
    NS.RunTimes.Loaded()
    NS.RunTimes._reset()   -- the clock of the shot before
    AmisiaDB.runTimes.live[NS.UnitFullName("player")] = { k = "brd", i = 230, nm = "Schwarzfelstiefen", at = now - 1712, r = 1,
        s = s, n = 5, x = 48210, g = 120745, rk = {} }
end

-- The dungeon bar (F-168): in the Hall of Thanes after the first fight (the clock runs) and the first
-- boss, following a route of three stops on its second; list: the segment whose list is open (the
-- list's frame is the shot).
-- The bar in the Scarlet Monastery before the first kill (F-174): the map's name and the bosses of all
-- four wings, each under its wing's name.
function S.dungeonBarWings()
    STUB.areas[796] = "Scharlachrotes Kloster"
    STUB.instance = { name = "Scharlachrotes Kloster", type = "party", id = 189 }
    STUB.fire("PLAYER_LEAVING_WORLD")
    STUB.fire("PLAYER_ENTERING_WORLD")
    NS.DungeonBar.Update()
    NS.DungeonBar.Toggle("bosses")
    return AmisiaDungeonBarList
end

function S.dungeonBar(list)
    if not (NS.DungeonBar.Shown() == "thanes") then
        STUB.instance = { name = "Halle der Thane", type = "party", id = 3065 }
        STUB.fire("PLAYER_LEAVING_WORLD")
        STUB.fire("PLAYER_ENTERING_WORLD")
        STUB.fire("PLAYER_REGEN_DISABLED"); STUB.fire("PLAYER_REGEN_ENABLED")
        STUB.tick(754)
        STUB.fire("ENCOUNTER_END", 3493, "Faldrim Anvilmar", 1, 5, 1)
        if NS.RunTimer then NS.RunTimer.Hide() end
        STUB.maps[1426] = STUB.maps[1426] or { name = "Dun Morogh", mapType = 3 }
        local R = NS.Routes
        R._reset()
        R.AddStop(1426, 0.2, 0.3)
        R.AddStop(1426, 0.4, 0.35)
        R.AddStop(1426, 0.5, 0.6)
        R.Follow()
        R.Next()
    end
    NS.DungeonBar.Update()
    if list then
        NS.DungeonBar.Toggle(list)
        return AmisiaDungeonBarList
    end
    if AmisiaDungeonBarList then AmisiaDungeonBarList:Hide() end
    return AmisiaDungeonBar
end

-- The small dungeon map of key: its room as large as its two corners make it (the stub knows no such size).
function S.dungeonMap(key, floor)
    local D = NS.Theme.DMAPWIN
    NS.DungeonMapWindow.Show(key)
    local f = AmisiaDungeonMap
    f.map.clip.GetWidth = function() return D.W - 2 * D.PAD - 6 end
    f.map.clip.GetHeight = function()
        return D.H - D.TOP + f.map.inset.points.TOPLEFT.y - D.FOOT_Y - NS.Theme.CHIP_H - NS.Theme.DMAP.STATUS_H - 6
    end
    NS.DungeonMapView.Show(f.map, key, floor)
    return f
end

-- The own position (F-290) as a measured one would be: in Ragefire Chasm, the first boss killed, the point place
-- ({ x, y, r, live, yaw }, percent of the floor) in state st; while fn() runs. Everything is as before afterwards.
function S.position(st, place, fn)
    local P, R, V = NS.PosTrack, NS.Runs, NS.DungeonMapView
    local keep = { inst = STUB.instance, Supported = P.Supported, Want = P.Want, State = P.State, Fix = P.Fix, Killed = R.Killed,
        live = AmisiaDB.settings.dungeonmap }
    STUB.instance = { name = "Der Flammenschlund", type = "party", id = 389 }
    local fl = V.TileMap("rfc").floors[1]
    local x, y = NS.PosFloor.ToWorld(fl, place[1] / 100 * fl.w, place[2] / 100 * fl.h)
    P.Supported, P.Want = function() return true end, function() end
    P.State = function() return st end
    P.Fix = function() return { x = x, y = y, z = fl.z0 or 0, inst = 389, r = place[3], live = place[4], yaw = place[5] } end
    R.Killed = function(k, i) return k == "rfc" and i == 1 end
    AmisiaDB.settings.dungeonmap = { live = true }
    local f = fn()
    NS.Fire("POS_FIX")
    local page = NS.PageFrame("dungeons")
    for _, v in ipairs({ f and f.map or page and page.mapView }) do
        NS.DungeonMapPlayer.Refresh()
        NS.DungeonMapPlayer.Tick(NS.DungeonMapPlayer.Of(v), 1)
    end
    STUB.instance, R.Killed, AmisiaDB.settings.dungeonmap = keep.inst, keep.Killed, keep.live
    P.Supported, P.Want, P.State, P.Fix = keep.Supported, keep.Want, keep.State, keep.Fix
    return f
end

-- The window "Questgegenstände aufräumen" (F-173): two sure items (one in two stacks), a likely one, two
-- unclear ones and a kept one; their quest marks and the client's quest flags.
function S.questItems()
    local function qitem(id, name)
        STUB.item(id, name, 1)
        STUB.items[id].classID, STUB.items[id].equipLoc = 12, ""
    end
    qitem(77001, "Altes Siegel der Wacht"); qitem(77002, "Krokodilträne"); qitem(77003, "Gnollpfote")
    qitem(77004, "Schlammprobe aus dem Tal"); qitem(77005, "Seltsamer Stein"); qitem(77006, "Familienring")
    STUB.bags[4] = { 77001, 77002, 77002, 77003, 77004, 77005, 77006 }
    STUB.bagInfo[4] = { [2] = { count = 4 }, [3] = { count = 2 } }
    C_Container.GetContainerItemQuestInfo = function(bag, slot)
        if bag == 4 and slot == 1 then return { isQuestItem = true, questID = 77501 } end
        return { isQuestItem = false }
    end
    _G.GetCursorInfo = _G.GetCursorInfo or function() return nil end
    _G.DeleteCursorItem = _G.DeleteCursorItem or function() end
    local titles = { [77501] = "Die Wacht am Fluss", [77502] = "Tränen des Krokodils", [77503] = "Gnolle vertreiben",
        [77504] = "Schlamm im Tal" }
    C_QuestLog.GetTitleForQuestID = function(q) return titles[q] end
    for _, q in ipairs({ 77501, 77502, 77503 }) do STUB.questsDone[q] = true end
    NS.QUEST_ITEMS = { built = "2026-11-10", count = 3, I = { [77003] = "D77503", [77004] = "D77504", [77006] = "D77503" } }
    STUB.fire("QUEST_LOG_UPDATE")
    NS.QuestItems.Learn(77002, 77502)
    NS.QuestItems.SetKeep(77006, true)
    NS.QuestItemsWindow.Show()
    return AmisiaQuestItems
end

-- The window of an item that starts a quest (F-181): one of two start items looted, after the login's delay
function S.questStart()
    STUB.item(77101, "Einfache Zeichnung", 1)
    STUB.items[77101].classID, STUB.items[77101].equipLoc = 12, ""
    STUB.item(77102, "Zerknitterte Notiz", 1)
    STUB.items[77102].classID, STUB.items[77102].equipLoc = 12, ""
    STUB.bags[3] = { 77101, 77102 }
    local starts = { [77101] = 77601, [77102] = 77602 }
    C_Container.GetContainerItemQuestInfo = function(bag, slot)
        local q = starts[C_Container.GetContainerItemID(bag, slot)]
        if q then return { isQuestItem = true, questID = q } end
        return { isQuestItem = false }
    end
    STUB.fire("QUEST_LOG_UPDATE")
    STUB.tick(NS.QuestStart.LOGIN_DELAY + 1)
    NS.QuestStart.Pass()
    return AmisiaQuestStart
end

-- The target window (F-203): the client's map pin in Durotar, the player walking towards it; compact
-- with true.
function S.targetWindow(compact)
    STUB.instance = { name = "Durotar", type = "none", id = 0 }
    STUB.maps[1411] = { name = "Durotar", mapType = 3, world = { 1, 0, 0, 1000, 1000 } }
    STUB.place.map = 1411
    STUB.map.pos = { x = 0.1, y = 0.1 }
    STUB.facing = 0.4
    NS.Set("map.arrow", "on")
    NS.Set("map.compact", compact and true or false)
    if NS.MapTarget() then NS.MapClearTarget() end
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(1411, 0.552, 0.538))
    local f = _G.AmisiaArrow
    f.scripts.OnUpdate(f, 0.1)
    STUB.map.pos = { x = 0.11, y = 0.105 }
    f.scripts.OnUpdate(f, 1)
    return f
end

-- The window "Gilden-Warteschlange" (F-227): the own Arathi Basin and Warsong Gulch queues with the client's
-- estimate, two guild members under them (one waiting, one whose queue popped).
function S.guildQueue()
    if not NS.GuildQueue then return end
    STUB.instance = { name = "Orgrimmar", type = "none", id = 0 }
    STUB.items[20558] = STUB.items[20558] or { name = "Ehrenabzeichen der Kriegshymnenschlucht", icon = 133282 }
    STUB.items[20559] = STUB.items[20559] or { name = "Ehrenabzeichen des Arathibeckens", icon = 133283 }
    STUB.queues[1] = { status = "queued", map = "Arathibecken", since = STUB.clock - 637, est = 1793000, expire = 0 }
    STUB.queues[2] = { status = "queued", map = "Kriegshymnenschlucht", since = STUB.clock - 45, est = 688000, expire = 0 }
    STUB.fire("UPDATE_BATTLEFIELD_STATUS")
    STUB.fire("CHAT_MSG_ADDON", "Amisia", "1QW\t1\t3:W:412", "GUILD", "Fraktur")
    STUB.fire("CHAT_MSG_ADDON", "Amisia", "1QW\t1\t2:P:0", "GUILD", "Chorf")
    STUB.tick(1)
    NS.GuildQueue.Refresh()
    return _G.AmisiaGuildQueue
end

-- The window "Abfahrten" at Ratchet's dock (F-267): the ship to Booty Bay lies at the dock (green "legt ab"),
-- measured 2 minutes ago.
function S.transportWindow()
    -- the window is the module Dungeons & Raids' (F-267): without it there is none
    if not (NS.Map and NS.Transport) then return end
    STUB.instance = { name = "Brachland", type = "none", id = 0 }
    STUB.maps[1413] = STUB.maps[1413] or { name = "Brachland", mapType = 3 }
    STUB.maps[1413].world = { 1, 0, 0, 1000, 1000 }
    STUB.maps[1434] = STUB.maps[1434] or { name = "Schlingendorntal", mapType = 3 }
    STUB.maps[1434].world = { 0, 0, 0, 1000, 1000 }
    STUB.areas[35], STUB.areas[392] = STUB.areas[35] or "Beutebucht", STUB.areas[392] or "Ratschet"
    -- the docks of Ratchet and Booty Bay, whatever map data an earlier scene left
    NS.MAP = NS.MAP or { game = "forever", P = {}, G = {}, E = {}, F = {} }
    NS.MAP.T = { { 1413, 6370, 3860, "S", "N", { { 35, "Booty Bay", "RB", "A" } } },
        { 1434, 2590, 7310, "S", "N", { { 392, "Ratchet", "RB", "B" } } } }
    NS.Map._reset()
    NS.Map._resetPlaces()
    NS.Transport._reset()
    NS.TransportsLoaded(AmisiaDB)
    local now = NS.Transport.Now()
    AmisiaDB.transports.routes.RB = { per = 3000, dB = 1500, wA = 300, wB = 200, t = now, how = "r" }
    AmisiaDB.transports.realms[GetNormalizedRealmName()] = { RB = { ph = now - 2850, t = now - 1200, how = "r" } }
    NS.Set("map.transportTimes", true)
    NS.Set("map.transportWindow", true)
    NS.TransportWindow.Update({ t = now, ok = true, cont = 1, wx = 640, wy = 390 })
    return _G.AmisiaTransportTimer
end

-- The module Charaktere (F-292, F-293): eight own characters, two of level 60, one the module never saw (the core knows
-- it), three bank characters of level 1 (one of the Horde on another realm), with raid IDs, cooldowns, mail and items.
local charsDone
-- the own auras (F-393): four of them and the client's spells; the one called name chosen, its fields of part
local aurasDone = false
function S.auras(name, part)
    if not NS.Auras then return end
    if not aurasDone then
        aurasDone = true
        local names = { [139] = "Erneuerung", [589] = "Schattenwort: Schmerz", [8092] = "Gedankenschlag", [1244] = "Machtwort: Seelenstärke",
            [10060] = "Seele der Macht", [588] = "Inneres Feuer", [17] = "Machtwort: Schild", [586] = "Verblassen", [1295687] = "Infernal Slash" }
        local book = { 139, 589, 8092, 1244, 588, 17, 586 }
        _G.C_Spell = _G.C_Spell or {}
        local name = C_Spell.GetSpellName
        C_Spell.GetSpellName = function(id) return names[id] or name and name(id) or nil end
        C_Spell.GetSpellCooldownDuration = function() return { IsZero = function() return true end } end
        _G.C_SpellBook = { GetNumSpellBookSkillLines = function() return 1 end,
            GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book } end,
            GetSpellBookItemInfo = function(i) return { spellID = book[i], name = names[book[i]], itemType = 1, isPassive = false } end,
            IsSpellKnown = function() return false end }
        local make = _G.CreateFrame
        _G.CreateFrame = function(...)
            local f = make(...)
            f.SetAlphaFromBoolean = f.SetAlphaFromBoolean or function(self, v, a, b) self:SetAlpha(v and a or b) end
            return f
        end
        _G.UnitExists = _G.UnitExists or function(u) return u == "player" end
        STUB.fire("SPELLS_CHANGED")
        local A = NS.Auras
        local g = A.AddGroup("Meine Zauber", { way = "right" })
        A.Add("buff", 588, { show = "off", group = g.id })
        A.Add("debuff", 589, { look = "bar", show = "always", x = -220, y = -140, more = { 8092 }, group = g.id })
        A.Add("cd", 8092, { off = true })
        A.Add("item", 0, { item = 13 })
        A.Add("weapon", 0, { show = "off" })
        A.Add("boss", 1295687, { boss = 3488, sound = "warning", role = "tank", look = "text", sign = "target", long = 15 })
        A.Add("cast", 0, { look = "bar", size = 26, width = 240, sign = "target" })
        NS.BossCast.Seen = function() return { enc = 3488, { sec = 10.2, len = 1.5, done = true, target = true, name = "Infernal Slash" }, { sec = 30.1, len = 6.2, done = true, channel = true, name = "Rain of Chaos" }, { sec = 47, len = 1.1, target = true, name = "Infernal Slash" } } end
        A.Add("buff", 1244, { who = "class", owner = "MAGE", show = "always" })
        A.Add("power", 0, { unit = "target", look = "bar", cut = "below", limit = 20, note = "Hinrichten", st = { barFade = true, barSpark = true, barParts = 5, border = 1, glow = "proc", move = "pulse", warn = 10 } })
        A.Add("list", 0, { harm = true, unit = "target", what = "short", more = { 589 }, st = { border = 2, dispel = true, round = true, glow = "still" } })
        NS.AuraShow.Eye(2, true)
    end
    NS.ShowPage("auras")
    local f = NS.PageFrame("auras")
    if part then f.edit.tabs[part]:Click() end
    for _, r in ipairs(f.list.rows) do
        local x = r.item
        if x and (x.g and x.g.name or x.a and NS.Auras.Title(x.a)) == name then r:GetScript("OnClick")(r, "LeftButton") end
    end
end

function S.characters()
    if charsDone or not NS.Chars then return end
    charsDone = true
    local factions = { [21] = "Beutebucht", [72] = "Sturmwind", [87] = "Blutsegelbukaniere", [529] = "Argentumdämmerung", [749] = "Hydraxianer" }
    local coins = { [1792] = "Ehre", [3402] = "Händlergunst", [3485] = "Marke der Kriegsherren" }
    C_Reputation = C_Reputation or {}
    C_Reputation.GetFactionDataByID = C_Reputation.GetFactionDataByID or function(id) return factions[id] and { name = factions[id] } or nil end
    C_CurrencyInfo = C_CurrencyInfo or {}
    local info = C_CurrencyInfo.GetCurrencyInfo
    C_CurrencyInfo.GetCurrencyInfo = function(id) return coins[id] and { name = coins[id], iconFileID = 134 } or info and info(id) or nil end
    local t = math.floor(time())
    local day = 86400
    for _, x in ipairs({ { 14047, "Runenstoff", 1 }, { 4306, "Seidenstoff", 1 }, { 2589, "Leinenstoff", 1 }, { 12360, "Arkanitbarren", 2 },
        { 13444, "Erheblicher Manatrank", 1 }, { 13463, "Traumblatt", 1 }, { 13467, "Eiskappe", 1 }, { 8170, "Unverwüstliches Leder", 1 },
        { 12363, "Arkankristall", 2 }, { 7076, "Essenz der Erde", 2 }, { 16309, "Drachenfeueramulett", 3 }, { 6948, "Ruhestein", 1 },
        { 18706, "Arenameister", 3 }, { 17182, "Sulfuras, Hand von Ragnaros", 5 }, { 11122, "Karotte am Stiel", 1 },
        { 12640, "Löwenherzhelm", 4 }, { 13404, "Maske der Unvergebenen", 3 }, { 14551, "Kraftschlaghandschuhe", 4 } }) do
        STUB.item(x[1], x[2], x[3])
    end
    local realm = GetRealmName and GetRealmName() or "Everlook"
    local worn = "12640:1,13404:1,14551:1,18706:1,11122:1,16309:1"
    local function char(e, at)
        e.at, e.realm, e.faction = t - at, e.realm or realm, e.faction or "A"
        return e
    end
    AmisiaDB.chars = { v = 1, list = {
        ["Vulo Vultrox"] = char({ class = "WARRIOR", level = 60, money = 18734210, zone = "Eisenschmiede", resting = true, dur = 24, durAvg = 61,
            free = 2, slots = 80, worn = "17182:1," .. worn, bags = "6948:1,14047:3,13444:10,12360:2", bank = "12363:4,7076:12,14047:20", home = "Eisenschmiede", bankFree = 41, bankSlots = 96,
            bankAt = t - 2 * day, mail = {}, mailAt = t - day,
            ah = ("%d:12363:4:180000,%d:17182:1:99000000,%d:13463:20:44000"):format(t + 7200, t + 90000, t - 3600), ahAt = t - 5 * 3600,
            coins = "1792:7753,3402:90,3485:21", reps = "72:7:3400:21000,529:6:11900:12000,749:8:0:0,87:1:200:36000,21:5:10:6000" }, 5 * 3600),
        ["Vulo Frost"] = char({ class = "MAGE", level = 60, money = 4120533, zone = "Feralas", dur = 88, durAvg = 93, free = 31, slots = 72,
            worn = worn, bags = "6948:1,14047:40,13444:5,13463:8", bank = "13467:30", bankAt = t - 9 * day,
            coins = "3402:12", reps = "72:6:500:12000,529:4:120:3000", ah = "", ahAt = t - 3 * day }, 2 * day),
        ["Vulo Pala"] = char({ class = "PALADIN", level = 52, money = 812044, xp = 61200, xpMax = 147000, rested = 88000, resting = true, zone = "Gadgetzan", home = "Gadgetzan",
            dur = 47, durAvg = 70, free = 11, slots = 64, worn = worn, bags = "6948:1,2589:7,8170:14" }, 6 * day),
        ["Vulo Lager"] = char({ class = "WARRIOR", level = 1, money = 2450000, xp = 0, xpMax = 400, rested = 600, resting = true, zone = "Sturmwind",
            dur = 100, durAvg = 100, free = 0, slots = 80, bags = "6948:1,14047:200,12360:11,12363:22", bank = "14047:400,4306:260,2589:180,7076:30", home = "Sturmwind", bankFree = 1, bankSlots = 48,
            bankAt = t - 3600, mailAt = t - 3600, mailMore = true, mail = { { t + 40 * 3600, 0, "14047:60,13444:20" },
                { t + 2.6 * day, 150000, "" }, { t + 24 * day, 0, "12360:3" } } }, 3600),
        ["Vulo Stoffe"] = char({ class = "MAGE", level = 1, money = 90312, xp = 120, xpMax = 400, rested = 420, resting = true, zone = "Sturmwind",
            dur = 100, durAvg = 100, free = 38, slots = 64, bags = "4306:120,2589:60", bank = "14047:100", bankAt = t - 12 * day }, 12 * day),
        ["Vulo Kraut"] = char({ class = "DRUID", level = 1, money = 733, xp = 40, xpMax = 400, rested = 100, zone = "Donnerfels", faction = "H",
            realm = "Zephras", dur = 100, durAvg = 100, free = 9, slots = 16, bags = "13463:60,13467:45" }, 34 * day),
    } }
    NS.CharsLoaded(AmisiaDB)
    local me = AmisiaDB.chars.list["Vuloo"]
    if not me then
        AmisiaDB.chars.list["Vuloo"] = char({ class = "PRIEST", level = 24, money = 53211, xp = 8200, xpMax = 26800, rested = 12000, resting = true,
            zone = "Dunkelhain", dur = 71, durAvg = 84, free = 14, slots = 56, worn = "18706:1,11122:1", bags = "6948:1,2589:34,13444:2",
            bank = "4306:15", bankAt = t - day, mailAt = t - day, mail = {} }, 0)
    end
    for name, a in pairs({ ["Vulo Vultrox"] = { 60, 62, "WARRIOR", "164:300:300,186:290:300,129:225:225,185:150:225" }, ["Vulo Frost"] = { 60, 58, "MAGE", "197:300:300,333:265:300" },
        ["Vulo Pala"] = { 52, 47, "PALADIN", "186:240:300,171:255:300" }, ["Vulo Klinge"] = { 37, 34, "ROGUE" }, ["Vulo Lager"] = { 1, 1, "WARRIOR" },
        ["Vulo Stoffe"] = { 1, 1, "MAGE" }, ["Vulo Kraut"] = { 1, 1, "DRUID" }, ["Vuloo"] = { 24, 22, "PRIEST", "197:120:150,333:95:150" } }) do
        local e = AmisiaDB.account.chars[name] or { at = t - 20 * day }
        e.level, e.il, e.class, e.profs, e.guild = a[1], a[2], a[3], a[4], "Amisia"
        if AmisiaDB.chars.list[name] then e.at = AmisiaDB.chars.list[name].at end
        AmisiaDB.account.chars[name] = e
    end
    local rc = AmisiaDB.raidcheck
    local wed = t + 3 * day
    rc.names[409], rc.names[249], rc.names[2981], rc.names[3052] = "Geschmolzener Kern", "Onyxias Hort", "Hyjalgipfel", "Grabhügeltiefen"
    rc.own = { ["Vuloo"] = { at = t, c = "PRIEST", l = 24, ids = {} },
        ["Vulo Vultrox"] = { at = t - 5 * 3600, c = "WARRIOR", l = 60, ids = { { m = 249, d = 9, r = wed, k = 1, t = 1 }, { m = 2981, d = 9, r = wed, k = 4, t = 10 } } },
        ["Vulo Frost"] = { at = t - 2 * day, c = "MAGE", l = 60, ids = { { m = 3052, d = 9, r = wed, k = 8, t = 8 } } },
        ["Vulo Pala"] = { at = t - 6 * day, c = "PALADIN", l = 52, ids = {} } }
    AmisiaDB.prof = AmisiaDB.prof or { chars = {} }
    AmisiaDB.prof.cd = AmisiaDB.prof.cd or {}
    AmisiaDB.prof.cd["Vulo Frost"] = { realm = realm, faction = "A", seen = t, [18560] = t - 3600 }
    AmisiaDB.prof.cd["Vulo Pala"] = { realm = realm, faction = "A", seen = t, [17187] = t + 14.4 * 3600 }
    AmisiaDB.settings.window = AmisiaDB.settings.window or {}
    AmisiaDB.settings.window.chars = { pin = "Vulo Vultrox" }
    NS.Fire("RAIDIDS")
    NS.Fire("PROF_COOLDOWNS")
    NS.GuildCharsLoaded(AmisiaDB)
end

-- The page Charaktere with a picture chosen: view over the list, or a character's details with tab. The next shot starts at the first ones.
function S.charView(view, name, tab)
    S.characters()
    local st = AmisiaDB.settings.window.chars
    st.view, st.tab = view, tab
    NS.ShowCharacter(name)
    st.view, st.tab = nil, nil
end

-- Two other accounts (F-305): one paired, one by code.
function S.accounts()
    if not NS.CharLinks then return end
    local t = math.floor(time())
    AmisiaDB.charLinks = { v = 1, id = "0a0a0a0a", list = {
        ["1b1b1b1b"] = { label = "Account 2", at = t - 600, via = "sync", key = "0123456789abcdef", since = t - 86400, list = {
            ["Vulo Zweitbank"] = { at = t - 7200, class = "ROGUE", level = 21, money = 1234567, xp = 4000, xpMax = 22000, rested = 9000, resting = true, zone = "Donnerfels",
                dur = 80, durAvg = 90, free = 12, slots = 48, bags = "14047:9,2589:60", bank = "4306:80", bankAt = t - 7200, worn = "18706:1", il = 19, guild = "Amisia",
                profs = "197:140:150,333:99:150", ids = "", cds = "", realm = GetRealmName and GetRealmName() or nil, faction = "A", mail = {}, mailAt = t - 7200 } } },
        ["2c2c2c2c"] = { label = "Alter Account mit Lager", at = t - 3 * 86400, via = "code", list = {
            ["Vulo Reserve"] = { at = t - 3 * 86400, class = "WARLOCK", level = 60, money = 88123456, il = 55, ids = "409:9:" .. (t + 86400) .. ":7:10", zone = "Orgrimmar" },
            ["Vulo Drittbank"] = { at = t - 4 * 86400, class = "HUNTER", level = 3, money = 12 } } },
    } }
    NS.CharLinksLoaded(AmisiaDB)
end

-- The levelling window (F-376) with a made-up state: the own tailoring window is open.
function S.level(state)
    S.ownProfs(true)
    local T, keep, open = C_TradeSkillUI, NS.LevelStep.State, NS.ProfTour.Open
    NS.ProfTour.Open = function() return state.shop and 2 or 0 end
    C_TradeSkillUI = { GetBaseProfessionInfo = function() return { professionID = 197 } end, OpenRecipe = function() end,
        CraftRecipe = function() end, GetRemainingRecasts = function() return state.busy or 0 end, GetRecipeRequirements = function() return {} end }
    local cast = UnitCastingInfo
    UnitCastingInfo = function() if state.busy then return "x", "x", 1, 0, 0, true, "id", false, 1 end end
    NS.LevelStep.State = function() return state end
    local me = NS.UnitFullName("player")
    AmisiaDB.prof = AmisiaDB.prof or {}
    AmisiaDB.prof.chars = AmisiaDB.prof.chars or {}
    AmisiaDB.prof.chars[me] = AmisiaDB.prof.chars[me] or {}
    AmisiaDB.prof.chars[me][197] = AmisiaDB.prof.chars[me][197] or { rank = 120, max = 150, day = NS.DropsToday(), known = {} }
    state.skill, state.rank, state.max = 197, 120, 150
    STUB.fire("TRADE_SKILL_CLOSE")
    STUB.tick(1)
    -- a top reached while the window was open
    if state.kind == "top" then
        NS.LevelStep.State = function() return { kind = "gap", label = "", name = "", skill = 197 } end
        STUB.fire("TRADE_SKILL_SHOW")
        STUB.tick(1)
        NS.LevelStep.State = function() return state end
        STUB.fire("BAG_UPDATE_DELAYED")
        STUB.tick(1)
    else
        STUB.fire("TRADE_SKILL_SHOW")
        STUB.tick(1)
    end
    C_TradeSkillUI, NS.LevelStep.State, NS.ProfTour.Open = T, keep, open
    UnitCastingInfo = cast
    S.ownProfs(false)
    return AmisiaLevelFrame
end

-- Three own professions in the spell book, or none again.
function S.ownProfs(on)
    S.book = S.book or { GetProfessions, GetProfessionInfo }
    if not on then
        GetProfessions, GetProfessionInfo = S.book[1], S.book[2]
        return
    end
    local list = { { "Schneiderei", 120, 150, 197 }, { "Verzauberkunst", 95, 150, 333 }, { "Kochkunst", 300, 300, 185 } }
    GetProfessions = function() return 1, 2, 3 end
    GetProfessionInfo = function(i) local p = list[i] return p[1], 136241, p[2], p[3], 3, 0, p[4] end
end

-- Further states of pages, shot after the pages themselves (in every view the page shows in):
-- { page, name, open = fn() } opens the page in that state through its public entry point; module =
-- "gear", "dungeons", "talents", "quests", "characters", "professions" or "auras" marks a state of a core page that needs that module
-- (tests/module_scene.lua, F-202, F-228).
S.STATES = {
    { page = "gear", name = "gear-here", open = function() NS.ShowGear("here") end },
    { page = "gear", name = "gear-wish", open = function() NS.ShowGear("wish") end },
    { page = "gear", name = "gear-sim", open = function() NS.ShowGear("sim") end },
    -- F-263: the search over all items in the head row
    { page = "gear", name = "gear-search", open = function() NS.ShowGearSearch("a") end },
    -- the gear planner (F-149): the wish list tab, a set category of the side bar, the search
    { page = "planner", name = "planner-wish", open = function() NS.ShowPlanner("wish") end },
    { page = "planner", name = "planner-goals", open = function() NS.ShowPlanner("goals") end },
    { page = "planner", name = "planner-sets", open = function() NS.ShowPlanner("sets", "dungeon") end },
    { page = "planner", name = "planner-bis", open = function() NS.ShowPlanner("sets", "sim"); NS.PageFrame("planner").list.rows[2]:Click() end },
    { page = "planner", name = "planner-search", open = function() NS.ShowPlanner("search", "a") end },
    -- F-175: the main hand's suggestions with the gear of unknown source shown ("Quelle unbekannt", "?")
    { page = "planner", name = "planner-nosource", open = function()
        NS.Set("bis.noSource", true)
        NS.ShowPlanner("suggest", nil, "MAINHAND")
    end },
    -- the enchantments of the main hand (F-363) with one chosen, then what the chosen one still takes (F-364)
    { page = "planner", name = "planner-enchant", open = function() S.enchanted(false) end },
    { page = "planner", name = "planner-enchantmats", open = function() S.enchanted(true) end },
    { page = "raidlog", name = "raidlog-bench", open = function() NS.ShowRaidLog("bench") end },
    { page = "raidlog", name = "raidlog-rolls", open = function() NS.ShowRaidLog("rolls") end },
    { page = "raidlog", name = "raidlog-discord", open = function() NS.ShowRaidLog("discord") end },
    { page = "stats", name = "stats-fame", open = function() NS.ShowStats("fame") end },
    -- F-264: the players as CSV to copy
    { page = "stats", name = "stats-csv", open = function() NS.ShowStats("csv") end },
    { page = "softres", name = "softres-raider", open = function() NS.ShowSoftRes("raider") end },
    { page = "softres", name = "softres-check", open = function() NS.ShowSoftRes("check") end },
    -- the bosses of the Deadmines as a new dungeon shows them (F-154: the bosses with their portraits
    -- left, the first with an upgrade chosen and its loot right), then the last boss chosen
    { page = "dungeons", name = "dungeons-bosses", open = function()
        AmisiaDB.settings.bis.dpart = "bosses"
        NS.ShowDungeon("deadmines")
    end },
    { page = "dungeons", name = "dungeons-bosses-last", open = function()
        AmisiaDB.settings.bis.dpart = "bosses"
        NS.ShowDungeon("deadmines")
        local V = NS.PageFrame("dungeons").bossView
        local last
        for _, r in ipairs(V.list.rows) do if r:IsShown() and r.item then last = r end end
        if last then last:Click() end
    end },
    -- F-250: Cookie with what the NPC scan read of him ("Stufe ~19 | Humanoid | Elite"), his loot with the
    -- chances of the base stock beside the upgrades' gains, and his recipe as a group
    { page = "dungeons", name = "dungeons-bosses-loot", open = function()
        AmisiaDB.settings.bis.dpart = "bosses"
        STUB.scanNames = { L = { [NS.ScanById.Locale()] = { Q = {}, N = {}, R = { [645] = "Elite/Humanoid" } } } }
        NS.ShowDungeon("deadmines")
        local V = NS.PageFrame("dungeons").bossView
        for _, r in ipairs(V.list.rows) do
            if r:IsShown() and r.item and r.item.text == "Cookie" then r:Click() end
        end
        STUB.scanNames = nil
    end },
    -- the dungeon quests of the Deadmines, then the quest path of "Red Silk Bandanas" (F-135): two
    -- steps done, the third in the log, the rest open
    { page = "dungeons", name = "dungeons-quests", open = function()
        AmisiaDB.settings.bis.dpart = "quests"
        NS.ShowDungeon("deadmines")
    end },
    { page = "dungeons", name = "dungeons-questpath", open = function()
        STUB.questsDone[65], STUB.questsDone[132], STUB.questsActive[135] = true, true, true
        -- the zones of the givers, so the steps name their places
        STUB.maps[1436] = { name = "Westfall", mapType = 3 }
        STUB.maps[1433] = { name = "Rotkammgebirge", mapType = 3 }
        STUB.maps[1453] = { name = "Sturmwind", mapType = 3 }
        NS.Map._reset()
        STUB.fire("QUEST_ACCEPTED", 135)
        NS.ShowDungeonQuest("deadmines", 214)
    end },
    -- the run planner of the Deadmines (F-139): the stops by zone, the bosses in order, the run's XP
    { page = "dungeons", name = "dungeons-run", open = function()
        STUB.xp = { 3000, 21300 }
        STUB.maps[1436] = { name = "Westfall", mapType = 3 }
        STUB.maps[1453] = { name = "Sturmwind", mapType = 3 }
        NS.Map._reset()
        AmisiaDB.questxp = AmisiaDB.questxp or {}
        AmisiaDB.questxp[214] = { 1750, 24 }
        NS.ShowDungeonQuest("deadmines", "run")
    end },
    -- the longest quest path of the data for the character (it scrolls)
    { page = "dungeons", name = "dungeons-questpath-long", open = function()
        local best, bestKey, bestN = nil, nil, 0
        local keys = {}
        for key in pairs(NS.DUNGEON_QUESTS.D) do keys[#keys + 1] = key end
        table.sort(keys)
        for _, key in ipairs(keys) do
            for _, q in ipairs((NS.DungeonQuests(key))) do
                local n = #NS.Dungeons.QuestPath(q, key).steps
                if q.qid and n > bestN then best, bestKey, bestN = q.qid, key, n end
            end
        end
        if best then NS.ShowDungeonQuest(bestKey, best) end
    end },
    -- the part Zugang of the Scholomance (F-266): the Skeleton Key, its ten steps, two done, the third next
    { page = "dungeons", name = "dungeons-access", open = function()
        STUB.questsDone[5066], STUB.questsDone[5092] = true, true
        STUB.maps[1422] = { name = "Westliche Pestländer", mapType = 3 }
        STUB.maps[1446] = { name = "Tanaris", mapType = 3 }
        STUB.maps[1449] = { name = "Krater von Un'Goro", mapType = 3 }
        NS.Map._reset()
        NS.ShowDungeon("scholo", "access")
    end },
    -- the part Karte of the Deadmines without the client's uiMap (F-270): the tile map, the boss spots, the entrance
    { page = "dungeons", name = "dungeons-map", open = function() NS.ShowDungeon("deadmines", "map") end },
    -- the same with the own position in Ragefire Chasm (F-290): the point, its circle and wedge, the next boss with the way
    { page = "dungeons", name = "dungeons-map-position", open = function()
        S.position("track", { 45, 55, 4, true, 2.2 }, function() NS.ShowDungeon("rfc", "map") end)
    end },
    -- the detail view of a raid (F-143): the link back, the image, the bosses
    { page = "raidjournal", name = "raidjournal-detail", open = function() NS.ShowRaid("onyxia") end },
    -- a set token with its pieces open under it, the loot by quality (F-295)
    { page = "raidjournal", name = "raidjournal-token", open = function()
        AmisiaDB.settings.bis.lootSort = "quality"
        STUB.item(279031, "Verderbter Helm des Wächters", 4)
        STUB.item(279032, "Verderbter Helm der Schildwache", 4)
        STUB.item(279033, "Verderbter Helm des Vorboten", 4)
        for id, name in pairs({ [280930] = "Krone der Gerechtigkeit", [280936] = "Kopfstück der Gerechtigkeit", [280937] = "Großhelm der Gerechtigkeit",
            [280877] = "Grimmstichmaske", [280918] = "Strahlenkranz der Überzeugung", [280924] = "Krone der Überzeugung" }) do STUB.item(id, name, 4) end
        NS.ShowRaid("onyxia")
        local V = NS.PageFrame("raidjournal").bossView
        NS.PageFrame("raidjournal").tokenOpen = nil
        NS.Refresh()
        for _ = 1, 30 do
            for _, r in ipairs(V.loot.rows) do
                if r:IsShown() and r.item and r.item.id == 279032 and not r.item.open then r:Click() return end
            end
            V.loot:GetScript("OnMouseWheel")(V.loot, -1)
        end
    end },
    -- the part Zeiten (F-166): the best run, the bosses' best splits and segments, the latest runs
    { page = "dungeons", name = "dungeons-times", open = function()
        S.runTimes()
        NS.ShowDungeon("deadmines", "times")
    end },
    { page = "professions", name = "professions-camp", open = function() NS.ShowProfessions("lager") end },
    { page = "professions", name = "professions-favor", open = function() NS.ShowProfessions("gunst") end },
    { page = "professions", name = "professions-tailoring", open = function() NS.ShowProfessions("schneiderei") end },
    -- three filters at once leave no recipe: the empty state names what each removal gives back
    { page = "professions", name = "professions-empty", open = function()
        local p = AmisiaDB.settings.professions
        p.known, p.source, p.guildFilter = "known", "F", "has"
        NS.ShowProfessions("schneiderei")
    end },
    -- the route (F-137): the steps of tailoring, then the shopping list with vendor recipes
    { page = "professions", name = "professions-route", open = function()
        local p = AmisiaDB.settings.professions
        p.known, p.source, p.guildFilter, p.mode, p.routeTab, p.routeVendor = nil, nil, nil, "route", "steps", nil
        NS.ShowProfessions("schneiderei")
    end },
    { page = "professions", name = "professions-shop", open = function()
        local p = AmisiaDB.settings.professions
        p.mode, p.routeTab, p.routeVendor = "route", "shop", true
        NS.ShowProfessions("schneiderei")
    end },
    -- the favourites and the crafting list (D-82): two tailoring recipes each
    { page = "professions", name = "professions-fav", open = function()
        local p = AmisiaDB.settings.professions
        p.mode, p.routeVendor = "fav", nil
        for i, r in ipairs(NS.Prof.Recipes(197)) do if i <= 3 then NS.Prof.SetFav(r.spell, true) end end
        NS.ShowProfessions("schneiderei")
    end },
    { page = "professions", name = "professions-queue", open = function()
        AmisiaDB.settings.professions.mode = "queue"
        for i, r in ipairs(NS.Prof.Recipes(197)) do if i <= 3 then NS.Prof.QueueAdd(r.spell, i * 2) end end
        NS.ShowProfessions("schneiderei")
    end },
    -- the member mode (F-182): a crafter's shared tailoring recipes, as a click on her box opens it
    -- (a crafter of her own, so the guild of the other scenes stays as it is)
    { page = "professions", name = "professions-member", open = function()
        local ids = {}
        for i, r in ipairs(NS.Prof.Recipes(197)) do if i <= 12 then ids[#ids + 1] = tostring(r.spell) end end
        AmisiaDB.crafters = AmisiaDB.crafters or { v = 1, src = {}, c = {} }
        AmisiaDB.crafters.c["Mira Nadel"] = { via = "Mira Nadel", self = true, seen = NS.DropsToday(), p = {
            [197] = { r = 165, m = 225, l = table.concat(ids, ",") } } }
        NS.Crafters.Changed()
        NS.ShowMemberRecipes("Mira Nadel", 197)
    end },
    -- the guild's professions (F-233): the overview scrolled to the cards with the guild's lines (the guild
    -- as the other scenes have it; no members added, so the page Mitglieder stays as it is)
    { page = "professions", name = "professions-guild", open = function() NS.ShowProfessions("gilde") end },
    -- "Aus Material" (F-233): every recipe that needs linen cloth, shift-clicked in
    { page = "professions", name = "professions-material", open = function()
        STUB.item(2589, "Leinenstoff", 1)
        local p = AmisiaDB.settings.professions
        p.mode, p.find, p.matSearch = "recipes", "mat", STUB.items[2589].link
        NS.ShowProfessions("tailoring")   -- the key: the same in both locales
    end },
    -- the recipe wish (F-233): two wished tailoring recipes in "Gesucht" under the favourites, one fulfilled
    { page = "professions", name = "professions-wish", open = function()
        local p = AmisiaDB.settings.professions
        p.mode, p.find = "fav", nil
        local r = NS.Prof.Recipes(197)
        NS.Prof.SetFav(r[1].spell, true)
        NS.Prof.SetWatch(r[#r].spell, true)
        NS.Prof.SetWatch(r[#r - 1].spell, true)
        AmisiaDB.prof.watch[r[#r - 1].spell].hit = "Bob Eisherz"
        NS.ShowProfessions("tailoring")
    end },
    -- the guild orders (F-231): an own order accepted by Fraktur, two the own character can craft (Kimtaro offline),
    -- one of Chorf accepted by Fraktur; written into the store, so nothing is sent
    { page = "professions", name = "professions-orders", open = function()
        local t, me, r = math.floor(time()), NS.UnitFullName("player"), NS.Prof.Recipes(197)
        AmisiaDB.prof = AmisiaDB.prof or {}
        AmisiaDB.prof.chars = AmisiaDB.prof.chars or {}
        local c = AmisiaDB.prof.chars[me] or {}
        AmisiaDB.prof.chars[me] = c
        c[197] = c[197] or { rank = 150, max = 225, day = NS.DropsToday(), known = {} }
        c[197].known = c[197].known or {}
        c[197].known[r[2].spell], c[197].known[r[3].spell] = true, true
        local function o(spell, n, mats, state, by, ago, note)
            return { rev = 1, spell = spell, n = n, mats = mats, state = state, by = by, at = t - ago, changed = t - ago,
                seen = t - 60, note = note }
        end
        AmisiaDB.orders = { v = 1, own = { ["a001"] = o(r[1].spell, 4, "B", "T", "Fraktur", 7200, "Stoff hab ich") },
            heard = { ["Fraktur"] = { ["f001"] = o(r[2].spell, 2, "H", "O", nil, 3600, "zahle 5g") },
                      ["Kimtaro"] = { ["k001"] = o(r[3].spell, 1, "A", "O", nil, 2 * 86400) },
                      ["Chorf"] = { ["c001"] = o(r[4].spell, 10, "B", "T", "Fraktur", 600) } } }
        AmisiaDB.orders.own["a001"].owner = me
        NS.ShowProfessions("auftraege")
    end },
    -- the overview with own professions (F-374): what one can learn now, the way to the next rank
    { page = "professions", name = "professions-own", open = function()
        S.ownProfs(true)
        NS.ShowProfessions("overview")
    end },
    -- the crafting list with recipes nobody of the own characters knows: the button "Bei der Gilde bestellen" (F-373)
    { page = "professions", name = "professions-orderlist", open = function()
        AmisiaDB.settings.professions.mode = "queue"
        for i, r in ipairs(NS.Prof.Recipes(197)) do if i > 3 and i <= 6 then NS.Prof.QueueAdd(r.spell, i) end end
        NS.ShowProfessions("tailoring")
        S.ownProfs(false)
    end },
    -- the cooldowns (F-232) with their symbols: own lines, one lacks an item, guild lines ready and waiting, the longest names
    { page = "professions", name = "professions-cooldowns", open = function()
        local t, me = math.floor(time()), NS.UnitFullName("player")
        STUB.item(14256, "Teufelsstoff", 1)
        STUB.item(14342, "Mondstoff", 1)
        AmisiaDB.prof = AmisiaDB.prof or {}
        AmisiaDB.prof.cd = { [me] = { faction = "A", [18560] = t + 92340, [17187] = t - 5, [1225469] = t + 10740 } }
        AmisiaDB.prof.cdHeard = {}
        for i, n in ipairs({ "Anna Bergmann", "Fraktur", "Chorf", "Kimtaro" }) do
            AmisiaDB.prof.cdHeard[n] = { by = n, at = t, [18560] = i % 2 == 0 and t - 10 or t + 175440, [17187] = i % 2 == 1 and t - 10 or t + 7200 }
        end
        NS.ShowProfessions("abklingzeiten")
    end },
    -- the priest build of S.priestPlan (every talent state)
    { page = "talents", name = "talents-plan", open = function() NS.ShowTalents(NS.Talents.Encode(S.priestPlan())) end },
    { page = "bank", name = "bank-stock", open = function() NS.ShowBank("bestand") end },
    { page = "bank", name = "bank-needs", open = function() NS.ShowBank("bedarf") end },
    -- the scene has no guild bank API: the link "Jetzt abgleichen" of the sharing line shows as on TBC and Forever
    { page = "bank", name = "bank-log", open = function() NS.BankShareCanAsk = function() return true, 0 end; NS.ShowBank("log") end },
    { page = "bank", name = "bank-text", open = function() NS.ShowBank("text") end },
    { page = "settings", name = "settings-lootrules", open = function() NS.ShowSettingsSection("lootrules") end },
    -- the head button "Einstellungen" of the page Rolls: its sections, "Zurück zu Rolls" (D-49)
    { page = "settings", name = "settings-rolls", open = function() NS.ShowSettingsFor("rolls") end },
    { page = "settings", name = "settings-search", open = function() NS.ShowSettings("ton") end },
    { page = "points", name = "points-epgp", open = function() S.epgp(); NS.ShowPage("points") end },
    -- the raid of the guild's other group, read only (F-357)
    { page = "awards", name = "awards-group", open = function()
        local own = NS.Sessions()[#NS.Sessions()]
        local r = { v = 1, d = own.date, i = own.instanceID or 0, z = "Die Tiefengrabhügel", t0 = own.start + 600, l = own.start + 5400, ld = "Kim Eisherz",
            a = { { "bbbbbbbbbbb1", "Ole Dorn", 32235, 420, "MS", 0, "Khalith die Schreckensspinnerin", "player", "", 0 },
                  { "bbbbbbbbbbb2", "Mira Stein", 32837, 900, "OS", 1, "Amethrax", "player", "Gruppenbeute: Gier 82", 0 } },
            g = {}, m = { { "Ole Dorn", "WARRIOR" }, { "Mira Stein", "MAGE" }, { "Kim Eisherz", "PRIEST" } } }
        r.h, r.at, r.by, r.via, r.got = NS.GuildRaids._test.digest(r), own.start + 6000, "Kim Eisherz", "Kim Eisherz", own.start + 6000
        AmisiaDB.guildRaids = { v = 1, own = {}, list = { ["1234567"] = r } }
        NS.Fire("DATA_CHANGED")
        NS.ShowAwards("g:1234567")
    end },
    -- the loot table (F-417): twelve characters, one of them opened
    { page = "lootgrid", name = "lootgrid-open", open = function() S.lootGrid(); NS.ShowLootGrid(); NS.PageFrame("lootgrid").list.rows[2]:Click() end },
    { page = "awards", name = "awards-handover", open = function() S.handover(); NS.ShowHandover() end },
    -- a chosen award with its edit panel (officer view; F-354)
    { page = "awards", name = "awards-edit", open = function()
        NS.ShowPage("awards")
        local O = NS.PageFrame("awards").officer
        local r = O and O:IsShown() and O.list.rows[1]
        if r then r:Click() end
    end },
    -- the lineup: the match view, the planner, the paste field
    { page = "lineup", name = "lineup-match", open = function() S.lineup(); NS.ShowLineup("match") end },
    { page = "lineup", name = "lineup-planner", open = function() S.lineup(); NS.ShowLineup("planner") end },
    { page = "lineup", name = "lineup-paste", open = function() S.lineup(); NS.ShowLineup("paste") end },
    -- the invite view (F-084): every status, tries, the raiders not on the list
    { page = "lineup", name = "lineup-invite", open = function()
        S.lineup()
        local IV = NS.LineupInv
        IV._reset()
        IV._set(nil, "Bob Eisherz", "I", 1)
        IV._set(nil, "Grimm Felsfaust", "D", 1)
        IV._set(nil, "Lina Sonnfeld", "N", 2)
        IV._set(nil, "Mara Quell", "G", 1)
        IV._set(nil, "Tobi Hain", "U", 1)
        IV._set(nil, "Rurik Stahl", "D", 3)
        NS.ShowLineup("invite")
    end },
    -- F-163: the guild's invites beside the lineup's (rank picker, "Gilde einladen", the rows "über Gilde
    -- einladen" and "auf Flüstern"); a night without a lineup shows the view with its empty state
    { page = "lineup", name = "lineup-invite-guild", open = function()
        S.lineup()
        local IV = NS.LineupInv
        IV._reset()
        IV._set(nil, "Bob Eisherz", "I", 1)
        IV._set(nil, "Gerda Gildenmeisterin", "I", 1, "guild")
        IV._set(nil, "Olaf Offizier", "D", 2, "guild")
        IV._set(nil, "Rudi Rekrut", "N", 1, "inv")
        NS.ShowLineup("invite", NS.LineupTonight())
    end },
    { page = "lineup", name = "lineup-invite-empty", open = function()
        S.lineup()
        NS.LineupInv._reset()
        NS.ShowLineup("invite", "2026-12-24")
    end },
    -- F-165: the view "Rollen" with its three lists (the longest status: the client refused the main tanks)
    { page = "lineup", name = "lineup-roles", open = function()
        S.lineup()
        local RO = NS.LineupRoles
        RO._reset()
        RO.SetList("tanks", "Bob Eisherz, Grimm Felsfaust, Lina Sonnfeld")
        RO.SetList("assist", "Mara Quell, Tobi Hain, Rurik Stahl, Ella Licht")
        RO.SetList("ml", "Vuloo, Mara Quell")
        RO.SetAuto(true)
        STUB.fire("ADDON_ACTION_FORBIDDEN", "Amisia", "SetPartyAssignment()")
        NS.ShowLineup("roles", NS.LineupTonight())
    end },
    -- the lineup with the calendar: the events to choose, then the rows with their sources
    { page = "lineup", name = "lineup-calendar", open = function() S.lineup(); S.calendar(); NS.ShowLineup("calendar"); STUB.tick(1) end },
    { page = "lineup", name = "lineup-sources", open = function()
        S.lineupCalendar()
        NS.ShowLineup("match", NS.Cal.Events()[1].night)
    end },
    { page = "lineup", name = "lineup-sources-planner", open = function()
        S.lineupCalendar()
        NS.ShowLineup("planner", NS.Cal.Events()[1].night)
    end },
    -- F-161: the planner's player list, the saved templates, the block to copy
    { page = "lineup", name = "lineup-players", open = function()
        S.lineup()
        NS._lineupPlayers(true)
        NS.ShowLineup("planner", NS.LineupTonight())
    end },
    { page = "lineup", name = "lineup-sets", open = function()
        S.lineup()
        NS._lineupPlayers(false)
        NS.LineupSaveSet(NS.LineupTonight(), "Geschmolzener Kern Stamm")
        NS.LineupSaveSet(NS.LineupTonight(), "Zehner")
        NS.ShowLineup("sets", NS.LineupTonight())
    end },
    -- F-224: the planner's buffs in place of the lists (three blocks, the line "Es fehlt")
    { page = "lineup", name = "lineup-buffs", open = function()
        S.lineup()
        NS._lineupBuffs(true)
        NS.ShowLineup("planner", NS.LineupTonight())
    end },
    { page = "lineup", name = "lineup-export", open = function()
        S.lineup()
        NS.ShowLineup("export", NS.LineupTonight())
    end },
    -- the raid check: buffs, gear, raid IDs; the lineup with the "ID" marks of Molten Core
    { page = "raidcheck", name = "raidcheck-buffs", open = function() S.raidCheck(); NS.ShowRaidCheck("buffs") end },
    { page = "raidcheck", name = "raidcheck-gear", open = function() S.raidCheck(); NS.ShowRaidCheck("gear") end },
    { page = "raidcheck", name = "raidcheck-ids", open = function() S.raidCheck(); NS.ShowRaidCheck("ids") end },
    { page = "lineup", name = "lineup-raidids", open = function() S.raidCheck(); NS.ShowLineup("match", NS.LineupTonight()) end },
    -- the card "Raid-Anmeldung" with the own sign-up for the first date
    { page = "overview", name = "overview-signup", open = function()
        S.calendar()
        local t = NS.SignupTerms()
        if t and t[1] and not NS.SignupOf()[t[1].night] then NS.SignupSet(t[1], "V", "H", "komme 20:15") end
        NS.ShowPage("overview")
    end },
    -- the calendar page with the scene's dates: tonight's raid chosen (its participants on the right),
    -- the meeting in two days, Onyxia in four, the recorded raid of the scene
    { page = "calendar", name = "calendar-dates", open = function()
        S.raidCalendarSignups()
        NS.ShowCalendar(NS.Cal.Events()[1].night)
        STUB.tick(1)
    end },
    -- a day without a date (ten days on): the day's inset says so, no buttons
    { page = "calendar", name = "calendar-empty-day", open = function()
        S.calendar()
        NS.ShowCalendar(NS.NightOf(time() + 10 * 86400))
    end },
    -- the search over the page list: pages, settings, items and (officers) players
    { page = "overview", name = "search-ra", open = function()
        NS.ShowPage("overview")
        local box = AmisiaFrame.search
        box:SetText("ra")
        box.scripts.OnTextChanged(box, true)
    end },
    { page = "overview", name = "search-cursed", open = function()
        NS.ShowPage("overview")
        local box = AmisiaFrame.search
        box:SetText("cursed")
        box.scripts.OnTextChanged(box, true)
    end },
    -- one character: the page list with "Noch 1 Zeichen für die Suche" under it; a keyword ("dkp")
    -- finds the page Punkte and its settings, a command too
    { page = "overview", name = "search-one", open = function()
        NS.ShowPage("overview")
        local box = AmisiaFrame.search
        box:SetText("e")
        box.scripts.OnTextChanged(box, true)
    end },
    { page = "overview", name = "search-dkp", open = function()
        NS.ShowPage("overview")
        local box = AmisiaFrame.search
        box:SetText("dkp")
        box.scripts.OnTextChanged(box, true)
    end },
    -- the members page with the lineup's guild: zones, offline members with their last time online,
    -- a note, professions from the recipe exchange (main and secondary) and the own ones
    { page = "members", name = "members-guild", open = function() S.members(); NS.ShowPage("members") end },
    -- the page Aufrufe (F-211): the guild's calls, the form, the own call with its sign-ups
    { page = "calls", name = "calls-list", open = function() S.calls("list") end },
    { page = "calls", name = "calls-form", open = function() S.calls("form") end },
    { page = "calls", name = "calls-mine", open = function() S.calls("mine") end },
    -- the duels page: the history, the leaderboard, the classes and one class against the others
    { page = "duels", name = "duels-hist", open = function() S.duels("hist") end },
    { page = "duels", name = "duels-board", open = function() S.duels("board") end },
    { page = "duels", name = "duels-classes", open = function() S.duels("classes") end },
    { page = "duels", name = "duels-priest", open = function() S.duels("classes", "PRIEST") end },
    -- the page Amisia-Versionen (F-237): versions, modules, languages, online and offline, outdated, without
    -- Amisia (still in the raid: its questions tick the clock 18 s, after the map's leaving the raid that ends
    -- the recording)
    { page = "versions", name = "versions-guild", open = function() S.versions("all") end },
    { page = "versions", name = "versions-none", open = function() S.versions("none") end },
    -- the map page outside the raid, in Westfall: every zone with the quest steps and a target (the
    -- card with distance and direction), the own zone alone, the items without a place
    { page = "map", name = "map-all", open = function() S.mapWorld(); NS.ShowMap("alle") end },
    { page = "map", name = "map-here", open = function() S.mapWorld(); NS.ShowMap("hier") end },
    { page = "map", name = "map-noplace", open = function()
        S.mapWorld()
        NS.ShowMap("alle")
        local f = NS.PageFrame("map")
        if f and f.noPlace:IsShown() then f.noPlace:Click() end
    end },
    -- the page Feedback: a new report with every state of the own reports; the author's inbox
    { page = "feedback", name = "feedback-write", open = function() S.feedback(false) end },
    { page = "feedback", name = "feedback-inbox", open = function() S.feedback(true) end },
    -- F-178: the Deadmines' quests in a full party of five (the raid becomes a party): Fraktur and
    -- Chorf with Amisia (every state between them), Anna and Kimtaro without (unknown); four marks a row
    { page = "dungeons", name = "dungeons-quests-group", open = function()
        STUB.party = true
        STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" },
            { name = "Chorf", class = "WARRIOR" }, { name = "Anna Bergmann", class = "PRIEST" }, { name = "Kimtaro", class = "ROGUE" } }
        STUB.fire("GROUP_ROSTER_UPDATE")
        local GQ = NS.GroupQuests
        local cycle = { { "ready", "open" }, { "active", "done" }, { "done", "locked" }, { "open", "active" }, { "na", "ready" } }
        local a, b = {}, {}
        for i, qid in ipairs(GQ.ListOf("deadmines")) do
            local c = cycle[(i - 1) % #cycle + 1]
            a[#a + 1], b[#b + 1] = { qid, c[1] }, { qid, c[2] }
        end
        for who, list in pairs({ Fraktur = a, Chorf = b }) do
            STUB.fire("CHAT_MSG_ADDON", "Amisia", "1QS\tdeadmines\t1\t-\t" .. GQ.Encode(list), "PARTY", who)
        end
        AmisiaDB.settings.bis.dpart = "quests"
        NS.ShowDungeon("deadmines")
    end },
    -- the scan rows of the tools page (F-186): nothing ran; an item scan running (percent, time, bar,
    -- the other starts greyed); the queue of F-188 running; everything through (items and quests waiting, the NPC names taken over,
    -- the next step with this session's entries)
    { page = "tools", name = "tools-idle", open = function()
        AmisiaDB.scan.count, AmisiaDB.scan.retry = 0, {}
        NS.ShowPage("tools")
    end },
    { page = "tools", name = "tools-running", open = function()
        S.toolsInstance = STUB.instance
        STUB.instance = { name = "Elwynn Forest", type = "none", id = 0 }
        NS.ScanStart(1, 2000)
        STUB.tick(1)
        NS.ShowPage("tools")
    end },
    -- "Alles Fehlende scannen" running (F-188): its plan above the rows, "Anhalten", the gear row's run
    { page = "tools", name = "tools-all", open = function()
        NS.ScanStop()
        NS.ScanAll.Start()
        NS.ShowPage("tools")
    end },
    { page = "tools", name = "tools-finished", open = function()
        NS.ScanCommand("stop")
        local s = AmisiaDB.scan
        s.next, s.done, s.count, s.retry = s.to + 1, time(), 412, { 7, 8, 9 }
        s.quests = { loc = "deDE", next = 6627, done = time(), at = time(), n = 4901, list = {}, none = "" }
        s.npcs = { v = 2, loc = "deDE", a = 2135, b = 279114, doneA = time(), doneB = time(), at = time(), n = 0, list = {}, empty = "" }
        NS.ShowPage("tools")
        STUB.instance = S.toolsInstance or STUB.instance
    end },
    -- who shares (F-189): three guild members announced their drop data; the members in place of the list
    { page = "tools", name = "tools-who", open = function()
        local today = NS.DropsToday()
        for i, who in ipairs({ "Fraktur", "Chorf", "Anna Bergmann" }) do
            STUB.fire("CHAT_MSG_ADDON", "Amisia", ("1DV\t2\t%d\t%d\t0:abc%d:%d"):format(10 * i, today, i, 10 * i), "GUILD", who, "Vuloo", 0, 0, "", 0)
        end
        NS.ShowPage("tools")
        local D = NS.PageFrame("tools").drops
        if D.who:GetText() ~= NS.L["Zur Liste"] then D.who:Click() end
    end },
    -- the scene's priest opens the mage scrolls by command (any class may); last, as the page list
    -- keeps its row from then on
    { page = "scrolls", name = "scrolls", always = true, open = function() NS.ShowMageScrolls() end },
    -- the module Charaktere (F-292, F-293): the list, a character's details, one the module never saw; the items of all,
    -- a search, a bank character's bank, a bank never opened; the IDs and cooldowns
    { page = "characters", name = "characters-list", module = "characters", open = function()
        S.characters()
        NS.ShowCharacter()
    end },
    { page = "characters", name = "characters-detail", module = "characters", open = function() NS.ShowCharacter("Vulo Vultrox") end },
    -- the pictures over the list and in a character's details (F-398)
    { page = "characters", name = "characters-bags", module = "characters", open = function() S.charView("bags") end },
    { page = "characters", name = "characters-profs", module = "characters", open = function() S.charView("profs") end },
    { page = "characters", name = "characters-place", module = "characters", open = function() S.charView("place") end },
    { page = "characters", name = "characters-detail-items", module = "characters", open = function() S.charView(nil, "Vulo Lager", "items") end },
    { page = "characters", name = "characters-detail-profs", module = "characters", open = function() S.charView(nil, "Vulo Frost", "profs") end },
    { page = "characters", name = "characters-detail-mail", module = "characters", open = function() S.charView(nil, "Vulo Lager", "mail") end },
    { page = "characters", name = "characters-detail-ids", module = "characters", open = function() S.charView(nil, "Vulo Vultrox", "ids") end },
    { page = "characters", name = "characters-detail-empty", module = "characters", open = function() S.charView(nil, "Vulo Klinge", "mail") end },
    { page = "characters", name = "characters-detail-auctions", module = "characters", open = function() S.charView(nil, "Vulo Vultrox", "mail") end },
    { page = "characters", name = "characters-detail-rep", module = "characters", open = function() S.charView(nil, "Vulo Vultrox", "rep") end },
    { page = "charrep", name = "charrep-rep", module = "characters", open = function() S.characters() AmisiaDB.settings.window.chars.rep = nil NS.ShowPage("charrep") end },
    { page = "charrep", name = "charrep-coins", module = "characters", open = function() S.characters() AmisiaDB.settings.window.chars.rep = "coins" NS.ShowPage("charrep") end },
    { page = "characters", name = "characters-detail-bank", module = "characters", open = function() NS.ShowCharacter("Vulo Lager") end },
    { page = "characters", name = "characters-detail-unknown", module = "characters", open = function() NS.ShowCharacter("Vulo Klinge") end },
    { page = "charitems", name = "charitems-all", module = "characters", open = function()
        S.characters()
        NS.ShowCharItems()
    end },
    { page = "charitems", name = "charitems-search", module = "characters", open = function() NS.ShowCharItems("runen") end },
    { page = "charitems", name = "charitems-bank", module = "characters", open = function()
        NS.ShowCharItems("", "Vulo Lager")
        NS.PageFrame("charitems").places.bank:Click()
    end },
    { page = "charitems", name = "charitems-nobank", module = "characters", open = function()
        NS.ShowCharItems("", "Vulo Pala")
        NS.PageFrame("charitems").places.bank:Click()
    end },
    { page = "charitems", name = "charitems-worn-grid", module = "characters", open = function()
        NS.ShowCharItems()
        NS.PageFrame("charitems").places.worn:Click()
    end },
    { page = "charlocks", name = "charlocks-full", module = "characters", open = function()
        S.characters()
        NS.ShowPage("charlocks")
    end },
    { page = "characcounts", name = "characcounts-full", module = "characters", open = function()
        S.characters()
        S.accounts()
        NS.ShowPage("characcounts")
    end },
    { page = "characters", name = "characters-accounts", module = "characters", open = function() NS.ShowCharacter() end },
    { page = "characters", name = "characters-account-detail", module = "characters", open = function() NS.ShowCharacter("Vulo Zweitbank") end },
    { page = "overview", name = "overview-characters", module = "characters", open = function()
        S.characters()
        NS.ShowPage("overview")
    end },
    -- the module Auras (F-393): the first page, an icon's and a bar's fields, the spells to choose from
    { page = "auras", name = "auras-trigger", module = "auras", open = function() S.auras("Schattenwort: Schmerz", "trigger") end },
    { page = "auras", name = "auras-look-bar", module = "auras", open = function() S.auras("Schattenwort: Schmerz", "look") end },
    { page = "auras", name = "auras-look-icon", module = "auras", open = function() S.auras("Inneres Feuer", "look") end },
    { page = "auras", name = "auras-text", module = "auras", open = function() S.auras("Inneres Feuer", "text") end },
    { page = "auras", name = "auras-action", module = "auras", open = function() S.auras("Schattenwort: Schmerz", "action") end },
    { page = "auras", name = "auras-load", module = "auras", open = function() S.auras("Schattenwort: Schmerz", "load") end },
    { page = "auras", name = "auras-boss", module = "auras", open = function() S.auras("Infernal Slash", "trigger") end },
    { page = "auras", name = "auras-cast", module = "auras", open = function() S.auras("Boss wirkt gerade", "trigger") end },
    { page = "auras", name = "auras-power", module = "auras", open = function() S.auras("Ziel: Leben", "look") end },
    { page = "auras", name = "auras-power-text", module = "auras", open = function() S.auras("Ziel: Leben", "text") end },
    { page = "auras", name = "auras-list", module = "auras", open = function() S.auras("Ziel: Schwächungszauber", "trigger") end },
    { page = "auras", name = "auras-group", module = "auras", open = function() S.auras("Meine Zauber") end },
    { page = "auras", name = "auras-bosspick", module = "auras", open = function()
        S.auras("Infernal Slash", "trigger")
        NS.PageFrame("auras").edit.spell:Click()
    end },
    { page = "auras", name = "auras-pick", module = "auras", open = function()
        S.auras("Inneres Feuer", "trigger")
        NS.PageFrame("auras").edit.spell:Click()
    end },
}

S.WINDOWS = {
    { key = "rollframe", view = "officer", open = function()
        -- a rolling guild's round (the scene's guild bids DKP; the windows after it show that)
        NS.Set("points.system", "roll")
        NS.StartRoll(LINK2, 30)
        STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format("Kimtaro", 92, 1, 100))
        STUB.fire("CHAT_MSG_SYSTEM", (RANDOM_ROLL_RESULT):format("Bobbington", 41, 1, 100))
        NS.ShowRollFrame()
        return AmisiaRollFrame
    end },
    { key = "awarddialog", view = "officer", open = function()
        NS.ShowAwardDialog(LINK)
        return AmisiaAwardDialog
    end },
    -- the window "Auftrag stellen" (F-231) for a tailoring recipe
    { key = "orderdialog", view = "raider", open = function()
        return NS.ShowOrderDialog(NS.Prof.Recipes(197)[2].spell)
    end },
    -- the same window with what the crafting list asks of the guild (F-373), more than places are free
    { key = "orderlistdialog", view = "raider", open = function()
        for i, r in ipairs(NS.Prof.Recipes(197)) do if i > 3 and i <= 10 then NS.Prof.QueueAdd(r.spell, i) end end
        local d = NS.ShowOrderListDialog()
        NS.Prof.QueueRemove(nil)
        return d
    end },
    -- the levelling window (F-376) in the states that differ in what they show; the names are the longest of the data
    { key = "levelwindow-craft", view = "raider", open = function()
        return S.level({ kind = "craft", label = NS.L["Jetzt"], name = NS.L["noch etwa %dx %s"]:format(14, "Schwere Schieferlederstiefel des Wächters"),
            sub = NS.L["oft ein Skillpunkt"] .. " · " .. NS.L["bis Rang %d"]:format(150), tone = "yellow", icon = { item = 2320 }, recipe = NS.Prof.Recipes(197)[2],
            mats = { { item = 2320, need = 14, bags = 20, bank = 0, twinks = 0 }, { item = 14047, need = 140, bags = 12, bank = 60, twinks = 240 },
                { item = 2321, need = 28, bags = 3, bank = 0, twinks = 0 } },
            note = NS.L["Braucht eine Station: %s"]:format("Spinnrad"), next = NS.L["Danach: zum Lehrer, %s lernen"]:format("Fachmann"), action = { kind = "craft", spell = 1 }, times = 14, parts = {} })
    end },
    { key = "levelwindow-learn", view = "raider", open = function()
        return S.level({ kind = "learn", label = NS.L["Beim Lehrer lernen"], name = "Schwerer Magiestoffballen und Rotes Magiestoffgewand", icon = {}, recipe = NS.Prof.Recipes(197)[2],
            sub = "2g 50s · Georgio Bolero, Sturmwind", note = NS.L["Lehrer unbestätigt. Kennt er es nicht, nimm ein anderes Rezept."],
            next = NS.L["Danach: etwa %dx %s"]:format(12, "Rotes Magiestoffgewand"), action = { kind = "way", point = { map = 1453, x = 0.5, y = 0.5 } } })
    end },
    { key = "levelwindow-gap", view = "raider", open = function()
        return S.level({ kind = "gap", label = NS.L["Hier fehlt ein Rezept"], name = NS.L["Von %d bis %d gibt kein Lehrerrezept Punkte."]:format(255, 300),
            icon = {}, action = { kind = "vendor" } })
    end },
    -- the shopping tour in the same window (F-377): more things than rows, the longest words
    { key = "levelwindow-tour", view = "raider", open = function()
        local mats = {}
        for i, id in ipairs({ 14047, 2320, 2321, 2589, 2592, 4306, 4338 }) do
            mats[i] = { item = id, need = 100 + i, bags = 0, bank = 0, twinks = 0, count = 100 + i, more = NS.L["gerechnet mit %s je Stück"]:format("1g 23s 45c") }
        end
        return S.level({ kind = "tour", label = NS.L["Einkaufstour, noch %d Halte"]:format(5), name = NS.L["Auktionshaus"], sub = "Sturmwind · " .. NS.L["dort kaufst du selbst"],
            icon = {}, mats = mats, next = NS.L["Danach: %s"]:format(NS.L["Briefkasten"]), action = { kind = "way", point = { map = 1453, x = 0.5, y = 0.5 } } })
    end },
    -- the auction house without a tour (F-420): the amount over the button, three links
    { key = "levelwindow-auction", view = "raider", open = function()
        local mats = {}
        for i, id in ipairs({ 14047, 2320, 2321 }) do
            mats[i] = { item = id, need = 1000 + i, bags = 0, bank = 0, twinks = 0, count = 1000 + i, more = NS.L["nur %d im Angebot, zusammen %s"]:format(900 + i, "123g 45s 67c") }
        end
        mats[1].more = NS.L["davon %d für %s"]:format(640, "22g 29s 45c")
        return S.level({ kind = "auction", label = NS.L["Auktionshaus"], name = NS.L["Das fehlt dir noch"], sub = NS.L["für den nächsten Schritt"], icon = {}, mats = mats,
            note = NS.L["Nicht im Angebot: %s."]:format("Traumblatt"), shop = true, switch = true,
            action = { kind = "ahbuy", item = 14047, n = 640, max = 1001, total = 222945, text = NS.L["%dx %s für %s kaufen"]:format(640, "Runenstoff", "22g 29s 45c") } })
    end },
    { key = "levelwindow-shop", view = "raider", open = function()
        return S.level({ kind = "craft", label = NS.L["Jetzt"], name = NS.L["noch etwa %dx %s"]:format(5, "Leinentasche"), sub = NS.L["bis Rang %d"]:format(50), tone = "green",
            icon = { item = 2320 }, recipe = NS.Prof.Recipes(197)[2], mats = { { item = 2320, need = 5, bags = 20, bank = 0, twinks = 0 } }, shop = true,
            next = NS.L["Danach: geschafft, Höchstrang %d"]:format(300), action = { kind = "craft", spell = 1 }, times = 5, parts = {}, busy = 4 })
    end },
    { key = "levelwindow-top", view = "raider", open = function()
        return S.level({ kind = "top", label = NS.L["Geschafft"], name = NS.L["Höchstrang %d"]:format(300) })
    end },
    -- the window "Fehlt dir noch" beside a merchant (F-368): packs, too dear, sold out, other currency, a long name
    { key = "merchantlist", view = "raider", open = function()
        local keep = { NS.ProfNeeds.Merchant, GetMoney }
        GetMoney = function() return 52000 end
        local function row(item, missing, batch, price, more)
            local e = { index = 1, item = item, missing = missing, batch = batch, price = price, other = false, coming = 0, uses = { { kind = "list", n = missing } } }
            e.times = math.ceil(missing / batch)
            for k, v in pairs(more or {}) do e[k] = v end
            return e
        end
        NS.ProfNeeds.Merchant = function()
            return { row(2320, 140, 1, 10, { uses = { { kind = "list", n = 40 }, { kind = "route", skill = 197, n = 60 },
                { kind = "order", who = "Anna Bergmann", n = 40 } } }), row(2880, 12, 5, 100), row(3371, 9, 1, 90000), row(4289, 4, 1, 50, { times = 0 }),
                row(14047, 6, 1, 0, { other = true }), row(2321, 0, 1, 100, { coming = 40, times = 0 }) }
        end
        STUB.fire("MERCHANT_SHOW")
        STUB.tick(1)
        NS.ProfNeeds.Merchant, GetMoney = keep[1], keep[2]
        return AmisiaMerchantFrame
    end },
    -- the window "Fehlt dir noch" beside the auction house (F-369): priced, not on offer, unknown, cheaper at the vendor
    { key = "auctionlist", view = "raider", open = function()
        local keep = NS.ProfNeeds.Auction
        local function row(item, missing, more)
            local e = { item = item, missing = missing, uses = { { kind = "list", n = missing } } }
            for k, v in pairs(more) do e[k] = v end
            return e
        end
        NS.ProfNeeds.Auction = function()
            return { row(14047, 140, { price = 123456, days = 0 }), row(4306, 60, { price = 1250, days = 13 }), row(2589, 20, { price = 90, days = 2, gone = true }),
                row(2592, 12, {}), row(2320, 40, { vendor = 10, shop = true }) }
        end
        S.ownProfs(true)
        NS.Set("prof.ahWindow", true)
        STUB.fire("AUCTION_HOUSE_SHOW")
        STUB.tick(1)
        NS.ProfNeeds.Auction = keep
        S.ownProfs(false)
        return AmisiaAuctionFrame
    end },
    -- the window "Neu in Amisia" (F-236) with every version of the shipped news
    { key = "whatsnew", view = "raider", open = function() return NS.ShowWhatsNew(nil) end },
    { key = "priodialog", view = "officer", open = function()
        NS.ShowPrioDialog(LINK2)
        return AmisiaPrioDialog
    end },
    { key = "rollframe-bid", view = "officer", open = function()
        S.dkp()
        NS.StartRoll(LINK2, 30)
        STUB.fire("CHAT_MSG_RAID", "!bid 50", "Kimtaro")
        STUB.fire("CHAT_MSG_RAID", "!bid 80", "Anna Bergmann")
        STUB.fire("CHAT_MSG_RAID", "!bid 900", "Chorf")
        NS.ShowRollFrame()
        return AmisiaRollFrame
    end },
    { key = "rollframe-need", view = "officer", open = function()
        S.epgp()
        NS.StartRoll(LINK3, 30)
        STUB.fire("CHAT_MSG_RAID", "!need", "Anna Bergmann")
        STUB.fire("CHAT_MSG_RAID", "!need", "Chorf")
        STUB.fire("CHAT_MSG_WHISPER", "!greed", "Kimtaro")
        STUB.fire("CHAT_MSG_RAID", "!need", "Bobbington")
        NS.ShowRollFrame()
        return AmisiaRollFrame
    end },
    { key = "awarddialog-points", view = "officer", open = function()
        NS.StopRoll()
        NS.ShowAwardDialog(LINK3)
        return AmisiaAwardDialog
    end },
    { key = "softresframe", view = "officer", open = function()
        NS.ToggleSoftResFrame()
        return AmisiaSoftResFrame
    end },
    { key = "softresframe-code", view = "officer", open = function()
        -- the softres.it code (its Gargul export) in the import window: the preview of the code
        NS.ToggleSoftResFrame()
        local F = AmisiaSoftResFrame
        F.editBox:SetText("eNpljzFPxDAMhf+L5wxNVdoj27EwggSIAXVwa1dEpMnJSVmq/ncSDkErMsXv6X1+XmHmhIQJwaxgCQzgoOuRQMEojInpnMDo7la3N1V+CpYLHWX9LQtaekooKf46bd0U590SsQczoYusgGwcg9CLuLwMNgUxTEk4snxyBPO2gseZs3f2HksNhzHr8CiWY8qCD6nY+XdxS3zwJZXX2MTzNV/O0KeTbja1H/oy/rDvwrBDv6KIDfLHfkb/ceDrf/yu6tqM7PN9KHTof/XrqlEwZaqBe+uId81Lagh+iRKcK5l++wJJR3km")
        NS.SoftResImportPreview()
        return F
    end },
    { key = "softresframe-check", view = "officer", open = function()
        -- a softres.it CSV against the raid: a wrong class, a misspelt name with its suggestion, a
        -- raider not in the raid, doubles and a raider with more items than fit
        NS.ToggleSoftResFrame()
        local F = AmisiaSoftResFrame
        local rows = { "Item Name,Item ID,From,Raider Name,Raider Class,Raider Spec,Raider Note,Extra Reserves,Date" }
        for _, l in ipairs({ { 32235, "Fraktur", "Mage" }, { 32837, "Fraktur", "Mage" }, { 32235, "Bobingtn", "Mage" },
                             { 30000, "Gustav", "Warrior" }, { 30000, "Gustav", "Warrior" }, { 32837, "Vuloo", "Priest" } }) do
            rows[#rows + 1] = ("Item,%d,Boss,%s,%s,Spec,,0,2026-10-17"):format(l[1], l[2], l[3])
        end
        for i = 1, 10 do
            local id = 40000 + i
            STUB.item(id, "Testitem " .. i, 4)
            rows[#rows + 1] = ("Item,%d,Boss,Kimtaro,Rogue,Spec,,0,2026-10-17"):format(id)
        end
        F.editBox:SetText(table.concat(rows, "\n"))
        NS.SoftResImportPreview()
        return F
    end },
    { key = "softresframe-empty", view = "officer", open = function()
        -- no list loaded and nothing pasted: the help and the text box over the whole window
        NS.ToggleSoftResFrame()
        local F, list = AmisiaSoftResFrame, AmisiaDB.softres
        AmisiaDB.softres = nil
        F.editBox:SetText("")
        NS.SoftResImportRefresh()
        AmisiaDB.softres = list
        return F
    end },
    { key = "gearframe", view = "raider", open = function()
        NS.ToggleGearFrame()
        return AmisiaGearFrame
    end },
    { key = "talentframe", view = "raider", open = function()
        -- the big talent window ("Talentrechner") with the priest build of the page's state
        local plan = S.priestPlan()
        NS.Talents.State().class = plan.class
        NS.TalentsSetPlan(plan)
        NS.ShowTalentFrame()
        return AmisiaTalentFrame
    end },
    { key = "lootrules-bar", view = "officer", open = function()
        -- one click: the bar beside the loot window with what the rules would hand out
        NS.Set("lootrules.mode", "click")
        NS.Set("awards.deName", "Chorf")
        STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 2, 1, 1
        local green = STUB.item(70001, "Grüner Gürtel", 2)
        STUB.loot = { { link = green, name = "Grüner Gürtel", src = "Creature-0-1-1-1-22918-1" },
                      { link = STUB.item(61001, "Feuerkern", 3), name = "Feuerkern", src = "Creature-0-1-1-1-22918-1" } }
        STUB.fire("LOOT_OPENED", false)
        return NS.LootRulesBar()
    end },
    { key = "rollwindow", view = "raider", open = function()
        -- the raiders' roll window: the result of the round before under the running one
        local rw = NS._rollWindow
        rw.start({ "a1b2", "item:32837", "20", "R", "-", "-", "-", "-", "-" }, "Fraktur", "Fraktur")
        rw.finish("a1b2", "Fraktur", "Anna Bergmann", "95:MS", false, "D")
        rw.start({ "c3d4", "item:32235::::::::70", "20", "R", "-", "Vuloo,Chorf", "2", "-", "-" }, "Fraktur", "Fraktur")
        -- another raider's roll leads
        STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format("Fraktur", 18, 1, 100))
        return AmisiaRollWindow
    end },
    { key = "rollwindow-mini", view = "raider", open = function()
        -- folded to its bar (F-425): the item, the time left and who leads
        NS._rollWindow.start({ "c3d5", "item:32235::::::::70", "20", "R", "-", "-", "-", "-", "-" }, "Fraktur", "Fraktur")
        STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format("Fraktur", 84, 1, 100))
        AmisiaRollWindow.minBtn:Click()
        return AmisiaRollWindow.mini
    end },
    { key = "rollwindow-gargul", view = "raider", open = function()
        -- a round the loot lead started with Gargul: the window marked "(Gargul)" with its note
        NS.RollWindowForeign({ link = "item:32235::::::::70", secs = 20, note = "Tanks zuerst" }, "Fraktur", "Fraktur")
        return AmisiaRollWindow
    end },
    { key = "rollwindow-bid", view = "raider", open = function()
        S.dkp()
        NS.RollWindowTest(LINK, "B")
        return AmisiaRollWindow
    end },
    { key = "rollwindow-need", view = "raider", open = function()
        S.epgp()
        NS._rollWindow.start({ "e5f6", "item:30000", "20", "N", "-", "-", "150", "75", "-" }, "Fraktur", "Fraktur")
        return AmisiaRollWindow
    end },
    { key = "rollwindow-tie", view = "raider", open = function()
        STUB.chatLock = true
        NS._rollWindow.start({ "0707", "item:32837", "10", "R", "T", "-", "-", "-", "Vuloo,Kimtaro" }, "Fraktur", "Fraktur")
        NS._rollWindow.refresh()
        STUB.chatLock = false
        return AmisiaRollWindow
    end },
    { key = "runtimer", view = "raider", open = function()
        -- the run timer (F-166): a running clock in the Deadmines against the best run
        S.runTimes(true)
        NS.RunTimer.Show("deadmines")
        return AmisiaRunTimer
    end },
    { key = "runtimer-many", view = "raider", open = function()
        -- the run window of a dungeon with many bosses (F-180): Blackrock Depths, 21 portraits in rows
        S.runTimesMany()
        NS.RunTimer.Show("brd")
        return AmisiaRunTimer
    end },
    { key = "routebar", view = "raider", open = function()
        -- the route bar on the world map (F-167): the route mode with the stop tool, a named route of
        -- three stops and a line, one offer waiting
        STUB.instance = { name = "Dun Morogh", type = "none", id = 0 }
        STUB.maps[1426] = { name = "Dun Morogh", mapType = 3 }
        local R = NS.Routes
        R._reset()
        WorldMapFrame:Show()
        WorldMapFrame:SetMapID(1426)
        R.AddStop(1426, 0.2, 0.3)
        R.AddStop(1426, 0.4, 0.35)
        R.AddStop(1426, 0.5, 0.6)
        R.StartLine(1426, 0.2, 0.3)
        R.LineTo(0.3, 0.5)
        R.EndLine()
        R.SetName("Zur Höhle der Trogg")
        R.SetTool("stop")
        STUB.tick(0)
        return AmisiaRouteBar
    end },
    { key = "routebar-off", view = "raider", open = function()
        -- the route mode off: the switch alone with the count of the offers
        NS.Routes._reset()
        WorldMapFrame:Show()
        STUB.tick(0)
        NS.RouteMap.RefreshBar()
        return AmisiaRouteBar
    end },
    { key = "tradehelper", view = "raider", open = function()
        -- the trade window with Anna: the helper beside it
        S.handover()
        _G.TradeFrame = _G.TradeFrame or CreateFrame("Frame", "TradeFrame", UIParent)
        STUB.npc = "Anna Bergmann"
        STUB.fire("TRADE_SHOW")
        return AmisiaTradeHelper
    end },
    { key = "grouploot", view = "officer", open = function()
        -- the master looter's window over group loot (F-301) with every state a raider can have
        local GL, rows, running = NS.GroupLoot, NS.GroupLoot.Rows, NS.GroupLoot.Running
        GL.Running = function() return true end
        GL.Rows = function()
            local out = {}
            for i, e in ipairs({ { "Kimtaro", "ROGUE", "0", "kein Amisia" }, { "Lea Morgen", "MAGE", "-", "keine Antwort (Amisia zu alt?)" },
                { "Tim Abend", "DRUID", "N", "abgelehnt" }, { "Chorf", "WARRIOR", "X", "ausgeschaltet" },
                { "Ute Still", "PRIEST", "P", "gefragt, noch keine Antwort" }, { "Ida Funke", "WARLOCK", "off", "offline" },
                { "Anna Bergmann", "PRIEST", "Y", "passt automatisch" }, { "Fraktur", "SHAMAN", "Y", "passt automatisch" } }) do
                out[i] = { name = e[1], class = e[2], s = e[3], text = e[4] }
            end
            return out, 2
        end
        GL.Window.Show()
        GL.Rows, GL.Running = rows, running
        return AmisiaGroupLootFrame
    end },
    -- the setup assistant (Setup.lua): the offer and each of its six steps
    { key = "setup-offer", view = "officer", open = function()
        return NS._setup.showOffer()
    end },
    { key = "setup-1", view = "officer", open = function()
        NS.Set("awards.deName", "")
        return NS.ShowSetup(1)
    end },
    { key = "setup-2", view = "officer", open = function() return NS.ShowSetup(2) end },
    { key = "setup-3", view = "officer", open = function()
        -- a DKP guild: the system's points rows show
        NS.Set("points.system", "dkp")
        return NS.ShowSetup(3)
    end },
    { key = "setup-3-epgp", view = "officer", open = function()
        NS.Set("points.system", "epgp")
        return NS.ShowSetup(3)
    end },
    { key = "setup-4", view = "officer", open = function() return NS.ShowSetup(4) end },
    { key = "setup-5", view = "officer", open = function()
        -- the scene's three rules and the materials preset (already there: the status line says so)
        NS.ShowSetup(5)
        NS._setup.addPreset(NS._setup.presets[3])
        return NS._setup.frame()
    end },
    { key = "setup-6", view = "officer", open = function() return NS.ShowSetup(6) end },
    -- the raid sign-up window (UI/Signup.lua) with the first date chosen
    { key = "signup", view = "raider", open = function()
        S.calendar()
        return NS.ShowSignup()
    end },
    -- the sign-up window after a click whose calendar entry did not work (part H3: the scene's
    -- calendar cannot write): the hint with "Warum?"
    { key = "signup-calendar-hint", view = "raider", open = function()
        S.calendar()
        local t = NS.SignupTerms()[1]
        _G.ToggleCalendar = _G.ToggleCalendar or function() end
        NS.SignupSet(t, "A", "H", "komme 20:15", { click = true })
        return NS.ShowSignup(t.night)
    end },
    -- the raid calendar window (UI/RaidCalendar.lua, part I): tonight's raid with the calendar's
    -- invites and sign-ups from Amisia (notes, a sign-off), the dates on the left
    -- (every group and role, a long note, guessed roles from the calendar's names; more names than
    -- rows, so the list scrolls)
    { key = "raidcalendar", view = "raider", open = function()
        S.raidCalendarSignups()
        NS.ShowRaidCalendar(NS.Cal.Events()[1].night)
        STUB.tick(1)
        return AmisiaRaidCalendarFrame
    end },
    { key = "raidcalendar-officer", view = "officer", open = function()
        S.raidCalendarSignups()
        NS.ShowRaidCalendar(NS.Cal.Events()[1].night)
        STUB.tick(1)
        return AmisiaRaidCalendarFrame
    end },
    -- the question before the calendar write probe (W.Confirm): the warning, "Ausführen", "Abbrechen"
    { key = "confirm", view = "raider", open = function()
        local text = NS.L["Kalender-Schreibprüfung: schreibt in den Kalender: meldet dich beim gewählten Ereignis an, vorläufig, entfernt dich und stellt danach deinen alten Stand wieder her. Ereignis: %s, %s (dein Status %s)."]:format(
            "test123", "12.10. 20:00", "7 NotSignedup")
        return NS.W.Confirm(NS.L["Kalender-Schreibprüfung"], text, NS.L["Ausführen"], function() end)
    end },
    { key = "selftest", view = "officer", open = function()
        NS.SelfTest.Show()
        return AmisiaSelfTestFrame
    end },
    -- the quest items to clear away (F-173)
    -- the windows of the SR round (F-309, F-311)
    { key = "srstart", view = "officer", open = function()
        STUB.leader = true
        NS.SRRound.Window.ShowStart()
        AmisiaSRRoundStart.raid:SetValue("barrow")
        NS.SRRound.Window.StartHardText()
        return AmisiaSRRoundStart
    end },
    { key = "srwindow", view = "officer", open = function()
        NS.SRRound.Window.Show()
        return AmisiaSRRoundFrame
    end },
    -- the round of a host who left can be taken over (F-428), a long name
    { key = "srwindow-lost", view = "officer", open = function()
        local R = NS.SRRound
        local keep = R.Lost
        STUB.leader = true
        R.Lost = function() return { hostName = "Fraktur Winterkirsch", key = "hyjal", why = "left", count = 23, known = 23, busy = false } end
        NS.SRRound.Window.Show()
        R.Lost = keep
        return AmisiaSRRoundFrame
    end },
    -- the class filter and a set token folded out (F-386..F-388), in a running round with reservations
    { key = "srwindow-class", view = "officer", open = function()
        local R = NS.SRRound
        STUB.leader = true
        -- the words the client has for places, kinds and classes (their lengths count for the layout)
        for k, v in pairs({ INVTYPE_WEAPON = "Einhändig", INVTYPE_SHOULDER = "Schultern", INVTYPE_WAIST = "Taille", INVTYPE_NECK = "Hals", INVTYPE_HAND = "Hände",
            LOCALIZED_CLASS_NAMES_MALE = { WARRIOR = "Krieger", PALADIN = "Paladin", HUNTER = "Jäger", ROGUE = "Schurke", PRIEST = "Priester", SHAMAN = "Schamane",
                MAGE = "Magier", WARLOCK = "Hexenmeister", DRUID = "Druide" } }) do _G[k] = v end
        local kinds = { [4] = { "Stoff", "Leder", "Kette", "Platte" }, [2] = { [15] = "Dolche" } }
        C_Item.GetItemSubClassInfo = function(class, sub) return kinds[class] and kinds[class][sub] or nil end
        STUB.item(279036, "Verderbte Stulpen der Verteidigung", 4)
        if not R.Hosted() then R.Start({ key = "barrow", max = 2 }) end
        R.Request("+", 278968)
        R.Window.Show()
        local F = AmisiaSRRoundFrame
        local loot, at = R.Loot("barrow"), nil
        for i, b in ipairs(loot.bosses) do if b.name == "Torment of the Sayaad" then at = i end end
        for _, r in ipairs(F.cats.rows) do if r.item and r.item.kind == "boss" and r.item.i == at then r:Click() break end end
        local menu, keep = nil, NS.W.Menu
        NS.W.Menu = function(_, list) menu = list end
        F.filter:Click()
        NS.W.Menu = keep
        for _, e in ipairs(menu) do if e[1]:find(NS.SoftResClassName("WARRIOR"), 1, true) then e[2]() end end
        for _, r in ipairs(F.items.rows) do if r:IsShown() and r.item and r.item.token then r.fold:Click() break end end
        return F
    end },
    -- the best upgrades of the round (F-422), a class with a long name beside the button
    { key = "srwindow-best", view = "officer", open = function()
        local R = NS.SRRound
        STUB.leader = true
        _G.LOCALIZED_CLASS_NAMES_MALE = { WARLOCK = "Hexenmeister" }
        if not R.Hosted() then R.Start({ key = "hyjal", max = 2 }) end
        R.Window.Show()
        local F = AmisiaSRRoundFrame
        for _, r in ipairs(F.cats.rows) do if r.item and r.item.kind == "boss" then r:Click() break end end
        local menu, keep = nil, NS.W.Menu
        NS.W.Menu = function(_, list) menu = list end
        F.filter:Click()
        NS.W.Menu = keep
        for _, e in ipairs(menu) do if e[1]:find("Hexenmeister", 1, true) then e[2]() end end
        F.best:Click()
        return F
    end },
    -- the bar of a break another one announced (F-361): the longest line
    { key = "breakbar", view = "raider", open = function()
        NS.PullTimer.BreakNow = function() return 3599, 3600, "Fraktur Winterkirsch", NS end
        NS.BreakBar.Update()
        return AmisiaBreakBar
    end },
    -- swaps after opening again (F-360): both kinds of row, with the loot lead's actions
    { key = "srchanges", view = "officer", open = function()
        NS.SRWatch.Window.Show({
            { name = "Vulo Sturmwind", class = "PRIEST", lost = { 18814 }, gained = { 18816 }, kind = "swap" },
            { name = "Kim", class = "MAGE", lost = { 18814, 18816 }, gained = {}, kind = "swap" },
        }, true)
        return AmisiaSRChangesFrame
    end },
    { key = "srhard", view = "officer", open = function()
        NS.SRRound.Window.ShowStart()
        AmisiaSRRoundStart.raid:SetValue("barrow")
        AmisiaSRRoundStart.hard:Click()
        AmisiaSRRoundStart:Hide()
        return AmisiaSRHardPicker
    end },
    { key = "srextra", view = "officer", open = function()
        NS.SRRound.Window.ShowStart()
        AmisiaSRRoundStart.raid:SetValue("barrow")
        AmisiaSRRoundStart.extra:Click()
        AmisiaSRRoundStart:Hide()
        return AmisiaSRExtraPicker
    end },
    { key = "questitems", view = "raider", open = function() return S.questItems() end },
    -- the window of an item that starts a quest (F-181)
    { key = "queststart", view = "raider", open = function() return S.questStart() end },
    -- the target window with its compass (F-203), detailed and compact
    { key = "targetwin", view = "raider", open = function() return S.targetWindow() end },
    { key = "targetwin-compact", view = "raider", open = function() return S.targetWindow(true) end },
    -- the guild queue with its battleground marks (F-227)
    { key = "guildqueue", view = "raider", open = function()
        local f = S.guildQueue()
        STUB.queues[1], STUB.queues[2] = nil, nil
        return f
    end },
    -- the window at a dock with its departure times (F-267)
    { key = "transportwin", view = "raider", open = function() return S.transportWindow() end },
    -- the link to copy (F-176): the author's Discord
    -- the window of the page Accounts (F-305): a code to copy, the name to pair with
    { key = "charlink-copy", view = "raider", open = function()
        S.characters()
        return NS.ShowCharLink("copy")
    end },
    { key = "charlink-pair", view = "raider", open = function()
        local f = NS.ShowCharLink("pair")
        f.ok:Click()
        return f
    end },
    { key = "linkwindow", view = "raider", open = function()
        return NS.W.ShowLink(NS.Theme.LINKS[2].name, NS.Theme.LINKS[2].url)
    end },
    -- the own weights (F-230): the window with a set of the simulation's shadow numbers, then the paste window
    -- with a list and its preview (the weighting stays Speedrun for the shots after them)
    { key = "weightsframe", view = "raider", open = function()
        local o = NS.BisOpts()
        NS.OwnWeights.Save(o.class, o.spec, "Schatten (Sim)", { INT = 0.24, SP = 1, SP_SHADOW = 1, SPI = 0.01, HIT = 1.14,
            CRIT = 0.84, HASTE = 0.73 }, { pick = true, replace = true })
        NS.Set("bis.kind", "Speedrun")
        return NS.ShowWeights()
    end },
    { key = "weightspaste", view = "raider", open = function()
        local P = NS.WeightsOpenPaste("paste")
        P.area.box:SetText("Intellect=0.5, SpellDamage=1, HitRating=1.2, Foo=3")
        P.area.box:GetScript("OnTextChanged")(P.area.box, true)
        STUB.tick(0.4)
        return P
    end },
    -- the dungeon bar (F-168), last (it stands in a dungeon): every segment, then each list open
    { key = "dungeonbar", view = "raider", open = function() return S.dungeonBar() end },
    { key = "dungeonbar-bosses", view = "raider", open = function() return S.dungeonBar("bosses") end },
    { key = "dungeonbar-quests", view = "raider", open = function() return S.dungeonBar("quests") end },
    { key = "dungeonbar-wings", view = "raider", open = function() return S.dungeonBarWings() end },
    -- the small dungeon map (F-291): with the own position and the switches, paused in a fight, and the map of several
    -- floors without it
    { key = "dungeonmap", view = "raider", open = function()
        return S.position("track", { 45, 55, 4, true, 2.2 }, function() return S.dungeonMap("rfc") end)
    end },
    { key = "dungeonmap-combat", view = "raider", open = function()
        return S.position("combat", { 45, 55, 6, false }, function() return S.dungeonMap("rfc") end)
    end },
    { key = "dungeonmap-floors", view = "raider", open = function() return S.dungeonMap("sfk", 2) end },
    -- two bosses marked to kill (F-294); the marks go again for the views after it
    { key = "dungeonmap-marks", view = "raider", open = function()
        NS.BossMarks.Toggle("rfc", 2)
        NS.BossMarks.Toggle("rfc", 4)
        local f = S.dungeonMap("rfc")
        AmisiaDB.bossMarks = nil
        return f
    end },
}

-- The module of each side window (F-202, D-130; F-228, D-158): by the start of its key; the others are
-- the core's. A run without the module (tests/test_without_*.lua) leaves its windows out.
local WINDOW_MODULE = {
    gearframe = "gear", weightsframe = "gear", weightspaste = "gear", talentframe = "talents", runtimer = "dungeons", routebar = "dungeons",
    questitems = "quests", queststart = "quests", targetwin = "dungeons", dungeonbar = "dungeons", dungeonmap = "dungeons",
    charlink = "characters", orderdialog = "professions", orderlistdialog = "professions", levelwindow = "professions", merchantlist = "professions", auctionlist = "professions",
}
for _, w in ipairs(S.WINDOWS) do
    w.module = WINDOW_MODULE[w.key:match("^[^-]+")] or "core"
end

return S
