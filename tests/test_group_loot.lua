--[[clients Vulo_Sturmwind Fraktur Kim_Eisherz Anna Pug]]
--[[preload
_G.Menu = { ModifyMenu = function(tag, fn) STUB.menus = STUB.menus or {}; STUB.menus[tag] = fn end }
Enum.LootMethod.Group, Enum.LootMethod.Needbeforegreed = 3, 4
_G.UnitIsVisible = function(u) return u ~= STUB.far end
INFO, ROLLED, CONFIRMED, ANSWER = {}, {}, {}, "close"
_G.GetLootRollItemInfo = function(id)
    local i = INFO[id]
    if i then return 134, i.name, 1, i.q, true, i.need ~= false, i.greed ~= false end
end
_G.RollOnLoot = function(id, kind)
    ROLLED[#ROLLED + 1] = { id = id, kind = kind }
    if ANSWER == "block" then STUB.fire("ADDON_ACTION_FORBIDDEN", "Amisia", "RollOnLoot()") end
    if ANSWER == "error" then error("no") end
    if kind > 0 then STUB.fire("CONFIRM_LOOT_ROLL", id, kind) end
end
_G.ConfirmLootRoll = function(id, kind) CONFIRMED[#CONFIRMED + 1] = id end
function LOOT(id, item, name, q, opts)
    STUB.rolls[id] = STUB.item(item, name, q)
    for k, v in pairs(opts or {}) do STUB.items[item][k] = v end
    INFO[id] = { name = name, q = q, need = opts and opts.need, greed = opts and opts.greed }
    STUB.fire("START_LOOT_ROLL", id, 60000)
end
function SAID(part)
    for _, m in ipairs(STUB.messages) do if type(m) == "string" and m:find(part, 1, true) then return true end end
    return false
end
function ROLLS(id)
    for _, r in ipairs(ROLLED) do if r.id == id then return r.kind end end
    return -1
end
function MENU()
    local out = {}
    STUB.menus.MENU_UNIT_SELF(nil, { CreateDivider = function() end, CreateButton = function(_, text, fn)
        out[#out + 1] = { text = text, fn = fn }
        return {}
    end })
    return out
end
function PICK(part)
    for _, e in ipairs(MENU()) do if e.text:find(part, 1, true) then e.fn() return true end end
    return false
end
function ASKED() return AmisiaConfirmFrame ~= nil and AmisiaConfirmFrame:IsShown() end
]]
-- The master looter over group loot (GroupLoot.lua, GroupLootWindow.lua, F-301, D-226): an officer with
-- the assist starts it from the own portrait's menu, every raider is asked once, a yes passes by itself on
-- the chosen qualities only, the master looter needs; a no, a switch, an end, a master looter out of sight,
-- a stranger's start leave the rolls to the players.
local VULO, FRAK, KIM, ANNA, PUG = "Vulo Sturmwind", "Fraktur", "Kim Eisherz", "Anna", "Pug"
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 2 }, { name = KIM, rank = 4 }, { name = ANNA, rank = 4 } })
local function raid(ranks)
    BUS.setRaid({ VULO, FRAK, KIM, ANNA, PUG })
    for _, name in ipairs(CLIENTS) do
        for i, r in ipairs(ranks) do C(name, ("STUB.roster[%d].rank = %d"):format(i, r)) end
        C(name, "STUB.fire('GROUP_ROSTER_UPDATE')")
    end
end
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind" or STUB.player == "Fraktur"
        STUB.lootMethod, STUB.lootThreshold = 3, 2
        STUB.instance = { name = "Naxxramas", type = "raid", id = 533 }
        if STUB.player == "Pug" then STUB.inGuild = false end]])
end
raid({ 2, 1, 0, 0, 0 })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD", true, false)]])
end
BUS.tick(30)
local function loot(id, item, name, q, opts)
    for _, who in ipairs(CLIENTS) do C(who, ("LOOT(%d, %d, %q, %d, %s)"):format(id, item, name, q, opts or "nil")) end
    BUS.tick(1)
end
local function kinds(id)
    local out = {}
    for i, who in ipairs(CLIENTS) do out[i] = C(who, ("ROLLS(%d)"):format(id)) end
    return table.concat(out, " ")
end
local function expect(id, want, what) local got = kinds(id); assert(got == want, what .. ": " .. got) end

-- raiders have no start in their menu; the old test is gone everywhere
assert(C(KIM, "#MENU()") == 0 and C(PUG, "#MENU()") == 0)
assert(C(FRAK, "#MENU()") == 1 and C(FRAK, "MENU()[1].text:find('Plündermeister starten', 1, true) ~= nil") == true)
assert(C(FRAK, "NS.GroupLoot.Ask == nil") == true, "no test of automatic passing any more")
-- nothing running: everybody rolls himself
loot(1, 30000, "Brustplatte", 4)
expect(1, "-1 -1 -1 -1 -1", "nothing runs")

-- the loot method first: an assistant cannot switch it, the leader is asked
for _, name in ipairs(CLIENTS) do C(name, "STUB.lootMethod = 0") end
C(FRAK, "PICK('Plündermeister starten')")
assert(C(FRAK, "SAID('Der Schlachtzugsleiter muss die Beute') and not NS.GroupLoot.Running()") == true)
C(VULO, "C_PartyInfo.SetLootMethod = function(m) SET = m; STUB.lootMethod = m end; PICK('Plündermeister starten')")
assert(C(VULO, "ASKED()") == true)
C(VULO, "AmisiaConfirmFrame.cancel:Click()")
assert(C(VULO, "SET == nil and not NS.GroupLoot.Running()") == true)
C(VULO, "PICK('Plündermeister starten'); AmisiaConfirmFrame.ok:Click()")
BUS.tick(1.5)
assert(C(VULO, "SET == 3 and NS.GroupLoot.Running()") == true, "switched and started")
for _, name in ipairs(CLIENTS) do C(name, "STUB.lootMethod = 3") end
C(VULO, "NS.GroupLoot.Stop()")
BUS.tick(2)
assert(C(KIM, "NS.GroupLoot.Session() == nil") == true, "the end reaches the raiders")
-- the question open from that start does nothing any more
C(KIM, "AmisiaConfirmFrame.ok:Click()")
assert(C(KIM, "AmisiaDB.groupLoot == nil or AmisiaDB.groupLoot.said == nil") == true)
BUS.tick(40)

-- Fraktur, an assistant, starts
C(FRAK, "PICK('Plündermeister starten')")
assert(C(FRAK, "NS.GroupLoot.Running() and AmisiaGroupLootFrame:IsShown()") == true, "a click starts, the list opens")
BUS.tick(2)
assert(C(KIM, "ASKED()") == true and C(ANNA, "ASKED()") == true and C(VULO, "ASKED()") == true, "everybody is asked")
assert(C(PUG, "ASKED()") == false, "a guest without the guild cannot check the officer: no question")
assert(C(KIM, "AmisiaConfirmFrame.ok:GetText() .. AmisiaConfirmFrame.cancel:GetText()") == "JaNein")
-- nobody said yes: the master looter's client rolls nothing
loot(2, 30000, "Brustplatte", 4)
expect(2, "-1 -1 -1 -1 -1", "no yes yet")
C(KIM, "AmisiaConfirmFrame.ok:Click()")
C(ANNA, "AmisiaConfirmFrame.cancel:Click()")
BUS.tick(1)
local function state(who)
    return C(FRAK, ("for _, e in ipairs(NS.GroupLoot.Rows()) do if e.name == %q then return e.s end end return '?'"):format(who))
end
assert(state(KIM) == "Y" and state(ANNA) == "N" and state(VULO) == "P", state(KIM) .. state(ANNA) .. state(VULO))
assert(state(PUG) == "0" or state(PUG) == "-", state(PUG))
assert(C(FRAK, "AmisiaGroupLootFrame.status:GetText()") == "1 von 4 passen automatisch", C(FRAK, "AmisiaGroupLootFrame.status:GetText()"))
assert(C(KIM, "NS.GroupLoot.sign:IsShown()") == true and C(ANNA, "NS.GroupLoot.sign == nil") == true)
-- the loot lead follows the master looter, not the raid leader
assert(C(FRAK, "NS.IsLootLead()") == true and C(VULO, "NS.IsLootLead()") == false)
assert(C(KIM, "NS.IsLootLeadName('Fraktur')") == true)

-- the rolls: Fraktur needs (and confirms), Kim passes, the others roll themselves
loot(3, 30000, "Brustplatte", 4)
expect(3, "-1 1 0 -1 -1", "an epic")
assert(C(FRAK, "CONFIRMED[#CONFIRMED]") == 3, "the question of a bound item answered for the own need")
loot(4, 30001, "Ring", 3, "{ need = false }")
expect(4, "-1 2 0 -1 -1", "a rare one he cannot need: greed")
loot(5, 30002, "Stoff", 2)
expect(5, "-1 -1 -1 -1 -1", "uncommon is free by default")
loot(6, 30003, "Legende", 5)
expect(6, "-1 -1 -1 -1 -1", "legendary always free")
loot(7, 30004, "Rezept", 4, "{ classID = 9 }")
loot(8, 30005, "Questitem", 4, "{ classID = 12 }")
expect(7, "-1 -1 -1 -1 -1", "recipes free")
expect(8, "-1 -1 -1 -1 -1", "quest items free")
-- the qualities change while it runs
C(FRAK, "NS.Set('grouploot.q2', true)")
BUS.tick(1)
loot(9, 30006, "Guertel", 2)
expect(9, "-1 1 0 -1 -1", "uncommon chosen")
-- unreadable: nobody's client rolls
for _, who in ipairs(CLIENTS) do C(who, "STUB.rolls[10] = nil; STUB.fire('START_LOOT_ROLL', 10, 60000)") end
BUS.tick(1)
expect(10, "-1 -1 -1 -1 -1", "unreadable")
assert(C(KIM, "SAID('nicht lesbar')") == true)
-- the master looter out of sight: the raider rolls himself
C(KIM, "STUB.far = 'raid2'")
loot(11, 30000, "Brustplatte", 4)
expect(11, "-1 1 -1 -1 -1", "out of sight")
assert(C(KIM, "SAID('zu weit weg')") == true)
C(KIM, "STUB.far = nil; ANSWER = 'block'")
loot(12, 30000, "Brustplatte", 4)
assert(C(KIM, "SAID('blockiert')") == true, "a refused click is said")
C(KIM, "ANSWER = 'close'")
-- who rolled on it all the same
C(FRAK, [[LOOT(13, 30007, "Helm", 4)
    local e = NS.GroupRolls.EntryOf(13)
    e.by = { Anna = { c = "N", r = 80 }, ["Kim Eisherz"] = { c = "P" }, Fraktur = { c = "N", r = 90 } }
    e.win, e.done = "Fraktur", true]])
BUS.tick(7)
assert(C(FRAK, "SAID('nicht gepasst haben Anna (Bedarf).')") == true, "the name of who rolled")
assert(C(FRAK, "SAID('gehört dir. Alt-Klick')") == true, "what to do with it")

-- the same mode of another loot addon on the raider's client: Amisia keeps its hands off
C(KIM, "Gargul = { GargulMasterLoot = { Mode = { isActive = function() return true end } } }")
loot(23, 30000, "Brustplatte", 4)
assert(C(KIM, "ROLLS(23)") == -1, "the other addon rolls")
C(KIM, "Gargul = nil")

-- a raider's own switch
C(KIM, "NS.GroupLoot.sign:Click()")
BUS.tick(1)
assert(state(KIM) == "X" and C(FRAK, "SAID('Kim Eisherz passt nicht mehr automatisch')") == true)
loot(14, 30000, "Brustplatte", 4)
expect(14, "-1 -1 -1 -1 -1", "switched off")
C(KIM, "PICK('Automatisch passen')")
C(ANNA, "NS.Dispatch('beute an')")
BUS.tick(1)
assert(state(KIM) == "Y" and state(ANNA) == "Y", "on again, and after a no")
loot(15, 30000, "Brustplatte", 4)
expect(15, "-1 1 0 0 -1", "both pass")

-- a second officer cannot start one beside it, a stranger's or a member's message counts for nothing
C(VULO, "AmisiaConfirmFrame.cancel:Click(); NS.GroupLoot.Start()")
assert(C(VULO, "SAID('Fraktur ist schon Plündermeister') and not NS.GroupLoot.Running()") == true)
C(ANNA, "NS.CommSend('GL', { 'abcd', 'R', '34', '5' }, 'RAID')")
C(PUG, "NS.CommSend('GL', { 'abcd', 'R', '34', '5' }, 'RAID')")
BUS.tick(2)
assert(C(KIM, "NS.GroupLoot.Session().from") == FRAK)

-- /reload: the raider passes only after the answer, the master looter goes on
C(KIM, "NS.GroupLoot.Loaded(AmisiaDB)")
loot(16, 30000, "Brustplatte", 4)
assert(C(KIM, "ROLLS(16)") == -1, "not known yet whether it still runs")
C(KIM, "STUB.fire('PLAYER_ENTERING_WORLD', false, true)")
BUS.tick(12)
loot(17, 30000, "Brustplatte", 4)
assert(C(KIM, "ROLLS(17)") == 0 and C(KIM, "ASKED()") == false, "on again without a question")
C(FRAK, "NS.GroupLoot.Loaded(AmisiaDB); STUB.fire('PLAYER_ENTERING_WORLD', false, true)")
BUS.tick(12)
loot(18, 30000, "Brustplatte", 4)
expect(18, "-1 1 0 0 -1", "goes on after the master looter's /reload")

-- silence: five minutes without a word end it at the raider; the lockdown of a boss fight does not count
BUS.drop(function(m) return m.kind == "GL" end)
BUS.tick(330)
loot(19, 30000, "Brustplatte", 4)
assert(C(KIM, "ROLLS(19)") == -1, "silent: the raider rolls")
BUS.drop(nil)
BUS.tick(61)
loot(20, 30000, "Brustplatte", 4)
assert(C(KIM, "ROLLS(20)") == 0, "heard again")

BUS.lock(true)
BUS.tick(420)
BUS.lock(false)
loot(22, 30000, "Brustplatte", 4)
assert(C(KIM, "ROLLS(22)") == 0, "a boss fight of seven minutes is no silence")

-- a new start in the same raid: no second question
C(FRAK, "NS.GroupLoot.Stop()")
BUS.tick(2)
assert(C(KIM, "SAID('ist nicht mehr Plündermeister') and not NS.GroupLoot.sign:IsShown()") == true)
loot(21, 30000, "Brustplatte", 4)
expect(21, "-1 -1 -1 -1 -1", "ended")
C(FRAK, "PICK('Plündermeister starten')")
BUS.tick(2)
assert(C(KIM, "ASKED()") == false and C(KIM, "NS.GroupLoot.sign:IsShown()") == true, "asked once per raid")
-- the assist lost: it ends by itself
raid({ 2, 0, 0, 0, 0 })
BUS.tick(2)
assert(C(FRAK, "SAID('du bist kein Assistent mehr') and not NS.GroupLoot.Running()") == true)
assert(C(KIM, "NS.GroupLoot.Session() == nil") == true, "its end still reaches the raiders")
-- the raid left: the answer is forgotten
BUS.setRaid({})
C(KIM, "STUB.fire('GROUP_ROSTER_UPDATE')")
BUS.tick(1)
assert(C(KIM, "AmisiaDB.groupLoot == nil or AmisiaDB.groupLoot.said == nil") == true)

-- "always decline": no question, the master looter sees it
raid({ 2, 1, 0, 0, 0 })
BUS.tick(1)
C(KIM, "NS.Set('grouploot.ask', 'no')")
-- two start at the same moment: one stays, the raiders follow him
C(FRAK, "NS.GroupLoot.Start()")
C(VULO, "NS.GroupLoot.Start()")
BUS.tick(3)
assert(C(FRAK, "NS.GroupLoot.Running()") == true and C(VULO, "NS.GroupLoot.Running()") == false, "the first name of the same second")
assert(C(KIM, "ASKED()") == false and C(KIM, "NS.GroupLoot.Session().from") == FRAK)
assert(state(KIM) == "N")
-- the loot method changed: the end
for _, name in ipairs(CLIENTS) do C(name, "STUB.lootMethod = 0; STUB.fire('PARTY_LOOT_METHOD_CHANGED')") end
BUS.tick(2)
assert(C(FRAK, "NS.GroupLoot.Running()") == false and C(FRAK, "SAID('die Plünderart wurde geändert')") == true)

-- the saved part: the old test's list goes, a run of yesterday too
local kept = C(KIM, [[local root = { groupLoot = { test = { { t = 1, r = "ok" } }, run = { id = "ab12", at = 5, seen = 5, q = "34" }, said = { from = "X", a = "?", t = time() } } }
    NS.GroupLoot.Loaded(root)
    return root.groupLoot == nil and not NS.GroupLoot.Running()]])
assert(kept == true)
