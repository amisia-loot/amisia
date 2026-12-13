--[[preload
_G.Menu = { ModifyMenu = function(tag, fn) STUB.menus = STUB.menus or {}; STUB.menus[tag] = fn end }
]]
-- Stage 1 of the group loot master looter (GroupLoot.lua, F-302): the test passes on this client only,
-- after a question, on uncommon to epic items; it says and keeps what became of each pass; the button,
-- the command, leaving the group end it; the own portrait's menu holds the entry.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local function said(part)
    for _, m in ipairs(STUB.messages) do if has(m, part) then return true end end
    return false
end
local GL = NS.GroupLoot
local info, rolled, answer = {}, {}, "close"
_G.GetLootRollItemInfo = function(id) local i = info[id]; if i then return 134, i.name, 1, i.q, true, false, true end end
_G.RollOnLoot = function(id, kind)
    rolled[#rolled + 1] = { id = id, kind = kind }
    if answer == "close" then STUB.fire("CANCEL_LOOT_ROLL", id) end
    if answer == "block" then STUB.fire("ADDON_ACTION_FORBIDDEN", "Amisia", "RollOnLoot()") end
    if answer == "error" then error("no") end
end
local function roll(id, item, name, q)
    STUB.rolls[id] = STUB.item(item, name, q)
    info[id] = { name = name, q = q }
    STUB.fire("START_LOOT_ROLL", id, 60000)
    STUB.tick(1)
end
local function log() return AmisiaDB.groupLoot and AmisiaDB.groupLoot.test or {} end

-- alone: no question; off: nobody passes
STUB.roster = {}
NS.Dispatch("beute test")
assert(not GL.Running() and said("nur in einer Gruppe"), "a group is needed")
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Anna", class = "PRIEST" } }
roll(1, 30000, "Brustplatte", 4)
assert(#rolled == 0, "off: the player rolls")
-- raiders have no way in
NS.Set("ui.view", "raider")
GL.Ask()
assert(not (AmisiaConfirmFrame and AmisiaConfirmFrame:IsShown()) and not GL.Running(), "officers only")
NS.Set("ui.view", "officer")

-- the question first
NS.Dispatch("beute test")
assert(AmisiaConfirmFrame:IsShown() and not GL.Running(), "asks first")
AmisiaConfirmFrame.ok:Click()
assert(GL.Running() and GL.sign:IsShown(), "runs, and shows it")

roll(2, 30000, "Brustplatte", 4)
assert(#rolled == 1 and rolled[1].id == 2 and rolled[1].kind == 0, "passes, nothing else")
assert(said("Automatisch gepasst: ") and #log() == 1 and log()[1].r == "ok" and log()[1].item == 30000 and log()[1].link == nil, "said and kept")
roll(3, 30001, "Legende", 5)
roll(4, 30002, "Stoff", 1)
assert(#rolled == 1, "legendary and white items stay the player's")
-- unreadable: no pass
STUB.rolls[5] = nil
STUB.fire("START_LOOT_ROLL", 5, 60000); STUB.tick(1)
assert(#rolled == 1 and log()[2].r == "secret" and said("nicht lesbar"), "never passes on what it cannot read")
answer = "block"; roll(6, 30003, "Ring", 3)
assert(log()[3].r == "blocked" and said("blockiert"), "blocked by the client")
answer = "none"; roll(7, 30003, "Ring", 3)
assert(#log() == 3, "waits for the answer")
STUB.tick(3)
assert(log()[4].r == "open", "no answer")
answer = "error"; roll(8, 30003, "Ring", 3)
assert(log()[5].r == "error", "an error")
answer = "close"
GL.sign:Click()
assert(not GL.Running() and not GL.sign:IsShown() and said("beendet: 1 gepasst, 1 blockiert, 3 unklar"), "the button ends it")
local n = #rolled
roll(9, 30000, "Brustplatte", 4)
assert(#rolled == n, "ended")
-- a roll that started before the end is left alone
GL.Ask(); AmisiaConfirmFrame.ok:Click()
STUB.rolls[10] = STUB.item(30000, "Brustplatte", 4); info[10] = { name = "Brustplatte", q = 4 }
STUB.fire("START_LOOT_ROLL", 10, 60000)
NS.Dispatch("beute stopp")
STUB.tick(1)
assert(#rolled == n, "not after the end")
-- leaving the group
GL.Ask(); AmisiaConfirmFrame.ok:Click()
assert(GL.Running())
STUB.roster = {}
STUB.fire("GROUP_ROSTER_UPDATE"); STUB.tick(1)
assert(not GL.Running(), "leaving the group ends it")

-- the saved list: checked and capped
local list = { "x", { t = 1, r = "bogus" } }
for i = 1, 70 do list[#list + 1] = { t = i, r = "ok", item = 1 } end
local root = { groupLoot = { test = list } }
GL.Loaded(root)
assert(#root.groupLoot.test == GL.MAX and root.groupLoot.test[GL.MAX].t == 70, "capped")
root = {}
GL.Loaded(root)
assert(root.groupLoot == nil, "nothing kept, no key")

-- the portrait's menu
local entries
local function open()
    entries = {}
    STUB.menus.MENU_UNIT_SELF(nil, { CreateDivider = function() end, CreateButton = function(_, text, fn)
        entries[#entries + 1] = { text = text, fn = fn }
        return {}
    end })
    return entries[1]
end
assert(not open(), "nothing alone")
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Anna", class = "PRIEST" } }
local e = open()
assert(has(e.text, "Automatisches Passen testen"), e.text)
e.fn()
assert(AmisiaConfirmFrame:IsShown(), "asks")
AmisiaConfirmFrame.ok:Click()
e = open()
assert(has(e.text, "beenden"), e.text)
e.fn()
assert(not GL.Running(), "ended from the menu")
NS.Set("ui.view", "raider")
assert(not open(), "not for raiders")
