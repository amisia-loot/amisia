-- The SR window opens another view at its top ("Beste Upgrades" too) and keeps the place of the same one; the pickers of hard reserves and own
-- items fill once per burst of item names. Raid IDs: the same progress in a new ID after a reset is a change.
STUB.class, STUB.level = "WARRIOR", 60
STUB.instance = { name = "Dalaran", type = "none", id = 0 }
STUB.roster = { { name = "Vuloo", class = "WARRIOR", rank = 2 }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("GROUP_ROSTER_UPDATE")
local R = NS.SRRound
local loot = R.Loot("barrow")
for i = 1, 2 do
    loot.bosses[i].items = {}
    for k = 1, 30 do STUB.item(900000 + i * 100 + k, "Item " .. i .. " " .. k, 4) loot.bosses[i].items[k] = 900000 + i * 100 + k end
end
assert(R.Start({ key = "barrow", max = 2 }))
R.Window.Show()
local F = R.Window.F
local function click(kind, i)
    for _, e in ipairs(F.cats.items) do
        if e.kind == kind and e.i == i then
            F.cats.rows[1].item = e
            return F.cats.rows[1]:GetScript("OnClick")(F.cats.rows[1])
        end
    end
    error("no view " .. kind)
end
local function scroll()
    for _ = 1, 3 do F.items:GetScript("OnMouseWheel")(F.items, -1) end
    assert(F.items.offset == 3)
end
click("boss", 1) scroll()
R.Window.Refresh()
assert(F.items.offset == 3, "a refresh keeps the place")
click("boss", 2)
assert(F.items.offset == 0, "another boss starts at its top")
scroll()
local list = {}
for k = 1, 30 do list[k] = { id = 900100 + k, item = 900100 + k, boss = "Boss", gain = 40 - k, rank = k <= 2 and k or nil } end
local rank = NS.RaidBest.Rank
NS.RaidBest.Rank = function() return { list = list, spec = "Furor", who = "Furor" } end
F.best:Click()
assert(F.items.offset == 0 and F.items.rows[1].item.id == 900101, "the best on top")
NS.RaidBest.Rank = rank

local function timers()
    local n, after = 0, C_Timer.After
    C_Timer.After = function(...) n = n + 1 return after(...) end
    for i = 1, 50 do STUB.fire("GET_ITEM_INFO_RECEIVED", 990000 + i, true) end
    C_Timer.After = after
    STUB.tick(1)
    return n
end
F:Hide()
R.Window.PickHard("barrow")
assert(timers() == 1 and timers() == 1, "one filling per burst, and again for the next")
AmisiaSRHardPicker:Hide()
R.Window.PickExtra("barrow", {}, nil)
assert(timers() == 1, "own items too")
AmisiaSRExtraPicker:Hide()

local reset = 3600
NS.RaidRead.SavedCount = function() return 1 end
NS.RaidRead.Saved = function() return { locked = true, reset = reset, mapID = 249, difficulty = 9, progress = 1, encounters = 1, isRaid = true, name = "Onyxia" } end
assert(NS.RaidIDsReadOwn() == true and NS.RaidIDsReadOwn() == false, "a new ID once")
STUB.tick(4000)
reset = 7 * 86400
assert(NS.RaidIDsReadOwn() == true, "killed again after the reset")
print("softres window ok")
