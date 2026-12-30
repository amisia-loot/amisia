-- Findings of the audit 2026-12-30 in the module Berufe: a holder of bound reagents who is away says so, the way out of an instance is
-- spread, the crafters' tooltip keeps its index in a fight, the page works its progress out once, a scroll's late name redraws its row.
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
local Cr, B = NS.Crafters, NS.ProfBound
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
STUB.player = "Vulo Sturmwind"
STUB.guild = { { name = "Vulo Sturmwind", rank = 1 }, { name = "Anna Amboss", rank = 3, status = 1 }, { name = "Bob Hammer", rank = 3 } }
STUB.fire("GUILD_ROSTER_UPDATE")
local D = NS.DropsToday()

-- who holds a bound reagent: the one online first, the one away with the word
assert(NS.GuildMember("Anna Amboss").away == true and NS.GuildMember("Bob Hammer").away == nil)
local item = B.Items()[1]
B.Take("Anna Amboss", { "1", ("Anna Amboss:%d=3"):format(item) })
B.Take("Bob Hammer", { "1", ("Bob Hammer:%d=1"):format(item) })
local text = B.Text(item, 6)
assert(has(text, "Anna Amboss 3 (abwesend)") and text:find("Bob", 1, true) < text:find("Anna", 1, true), text)

-- the way out of an instance: 5 to 15 s, another moment for another player
local function wait(name)
    STUB.player = name
    STUB.instance = { name = "Barrow Deeps", type = "raid", id = 1 }
    STUB.fire("ZONE_CHANGED_NEW_AREA")
    STUB.instance = { name = "Durotar", type = "none", id = 0 }
    STUB.fire("ZONE_CHANGED_NEW_AREA")
    local n = 0
    while not B.CanTalk() and n < 40 do
        STUB.clock = STUB.clock + 0.5
        n = n + 1
    end
    return n / 2
end
local waits, distinct = {}, 0
for _, name in ipairs({ "Vulo Sturmwind", "Anna Amboss", "Bob Hammer" }) do
    local n = wait(name)
    assert(n >= 5 and n <= 15.5, name .. " " .. n)
    if not waits[n] then distinct = distinct + 1 end
    waits[n] = true
end
assert(distinct > 1, "not all at once")
STUB.player = "Vulo Sturmwind"

-- the crafters' tooltip: a new crafter shows after the fight, no new index in it
local function add(name) AmisiaDB.crafters.c[name] = { via = name, self = true, seen = D, p = { [164] = { r = 250, m = 300, l = "2663" } } } end
AmisiaDB.crafters = { v = 1, src = {}, c = {} }
add("Anna Amboss")
Cr.Changed()
STUB.combat = false
assert(has(Cr.TooltipLine(2853), "Anna") and not has(Cr.TooltipLine(2853), "Bob"))
STUB.combat = true
add("Bob Hammer")
Cr.Changed()
assert(has(Cr.TooltipLine(2853), "Anna") and not has(Cr.TooltipLine(2853), "Bob"), "the index of before the fight")
STUB.clock = STUB.clock + 31
assert(not has(Cr.TooltipLine(2853), "Bob"), "also once the kept line is old")
STUB.combat = false
assert(has(Cr.TooltipLine(2853), "Bob"), "after it the new one")

-- the page: the progress prepare worked out serves the refresh after it, and only that one
AmisiaDB.prof = { chars = { ["Vulo Sturmwind"] = { [164] = { rank = 45, max = 150, day = D, known = { [2663] = true } } } } }
NS.Fire("PROF_CHANGED")
local S, calls = NS.ProfStatus, 0
local real = S.Progress
S.Progress = function(...)
    calls = calls + 1
    return real(...)
end
AmisiaDB.settings.professions = { view = 164 }
NS.ShowProfessions("schmied")
local p = NS.Panel("professions")
local f = p.create(CreateFrame("Frame"))
calls = 0
p.prepare(f)
p.refresh(f)
assert(calls == 1, "worked out once: " .. calls)
p.refresh(f)
assert(calls == 2, "fresh without a prepare before it")
S.Progress = real

-- the scrolls' list: a row whose name the client has not loaded waits for it
local loaded, item0 = {}, C_Item
C_Item = setmetatable({ GetItemInfo = function(id) if loaded[id] then return "Deutsch " .. id, "l", 1 end end,
    RequestLoadItemDataByID = function() end }, { __index = item0 })
NS.ShowMageScrolls("rollen")
p = NS.Panel("scrolls")
f = p.create(CreateFrame("Frame"))
f.IsShown = function() return true end
p.refresh(f)
loaded[f.selected.key] = true      -- the chosen one came, its rows did not
p.refresh(f)
local page, refreshed = NS.CurrentPage, 0
local refresh = NS.Refresh
NS.CurrentPage = function() return "scrolls" end
NS.Refresh = function() refreshed = refreshed + 1 end
STUB.tick(2)       -- what the steps before left waiting
refreshed = 0
STUB.fire("GET_ITEM_INFO_RECEIVED", 1, true)
STUB.tick(1)
assert(refreshed == 1, "the page draws the rows again: " .. refreshed)
NS.CurrentPage, NS.Refresh, C_Item = page, refresh, item0
