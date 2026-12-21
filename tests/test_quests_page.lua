-- The quests page (Pages/Quests.lua): the head (zone pick, search), the status and filter chips,
-- zone rows that fold, quest rows with level, status or reason, chain progress and the best
-- reward's mark, a click opening the chain and the rewards, the waypoint button, the empty texts,
-- the layout at 602 x 478 and the command.
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

STUB.class, STUB.level, STUB.faction = "WARRIOR", 12, "Alliance"
_G.UnitRace = function() return "Mensch", "Human", 1 end
STUB.maps[1429] = { name = "Wald von Elwynn", mapType = 3 }
STUB.maps[425] = { name = "Nordhain", parent = 1429, mapType = 5 }
STUB.maps[1436] = { name = "Westfall", mapType = 3 }
STUB.place.map = 425
STUB.instance = { name = "Wald von Elwynn", type = "none", id = 0 }

NS.QUEST_DATA = { built = "2026-10-06", source = "test", count = 6,
    Z = { [1429] = "Elwynn Forest" },
    N = { [197] = "Marshal McBride;425:4810:4180", [234] = "Gryan Stoutmantle;1436:5630:4760" },
    Q = {
        [7] = "425;Kobold Camp Cleanup;0;A;0;0;0;197;;O;;;;",
        [15] = "425;Investigate Echo Ridge;0;A;0;0;0;197;;O;7;;;",
        [21] = "425;Skirmish at Echo Ridge;5;A;0;0;0;197;;O;15;;5001;",
        [100] = "1436;Westfall Stew;14;A;0;0;0;234;;O;;;;",
        [200] = "1436;Horde Thing;1;H;0;0;0;234;;O;;;;",
        [600] = "1436;Found a Note;8;;0;0;0;0;;X;;;;C",
    },
    -- the quest path (F-349): finisher and goals, the mobs, the items' droppers
    S = { [15] = "n197;e1429:3000:4000", [21] = "n234;k99,i5002,s5003" },
    M = { [99] = "Kobold Vermin;1429:4500:3000 1429:5000:3500;0" },
    O = {},
    I = { [5002] = "Kobold Candle;99;", [5003] = "Echo Note;;" },
}
NS.Quests._reset()
NS.GEAR = { game = "forever", cap = 60, built = "test-quests-page", I = {}, Z = {}, S = {} }
NS.Gear._reset()
local link = STUB.item(5001, "Echohelm", 2)
STUB.items[5001].equipLoc, STUB.items[5001].classID, STUB.items[5001].subclassID = "INVTYPE_HEAD", 4, 3
STUB.items[5001].minLevel, STUB.items[5001].stats = 5, { ITEM_MOD_STRENGTH_SHORT = 20 }
assert(link)

NS.Dispatch("quests")
assert(NS.CurrentPage() == "quests")
local f = assert(NS.PageFrame("quests"))
local function texts()
    local out = {}
    for _, r in ipairs(f.list.rows) do
        if r:IsShown() then out[#out + 1] = plain(r.title:GetText()) end
    end
    return out
end
local function rowOf(part)
    for _, r in ipairs(f.list.rows) do
        if r:IsShown() and has(plain(r.title:GetText()), part) then return r end
    end
end

-- defaults: open and in the log, for me; zones by name
assert(f.show.open.on and f.show.active.on and not f.show.locked.on and not f.show.done.on and f.mine.on)
local t = texts()
assert(t[1] == "- Wald von Elwynn (1)" and t[2] == "  Kobold Camp Cleanup [0/3]", t[1] .. " / " .. tostring(t[2]))
assert(t[3] == "- Westfall (1)" and t[4] == "  Found a Note", table.concat(t, " | "))
assert(plain(f.counts:GetText()) == "0 im Log · 2 annehmbar · 3 gesperrt · 0 erledigt", plain(f.counts:GetText()))
assert(plain(rowOf("Kobold").status:GetText()) == "annehmbar" and rowOf("Kobold").go:IsShown())
assert(not rowOf("Found a Note").go:IsShown(), "an item start has no waypoint")
assert(has(plain(f.data:GetText()), "06.10.2026") and has(plain(f.data:GetText()), "6 Quests"))

-- the locked chip: the reason in the row
f.show.locked:Click()
assert(f.show.locked.on and AmisiaDB.settings.questsPage.show.locked)
assert(plain(rowOf("Investigate").status:GetText()) == "Vorquest fehlt: Kobold Camp Cleanup")
assert(plain(rowOf("Westfall Stew").level:GetText()) == "14" and plain(rowOf("Westfall Stew").status:GetText()) == "ab Level 14")
-- an empty slot: the whole output's percent (D-54)
assert(plain(rowOf("Skirmish").reward:GetText()):find("^%+[%d,]+%%$"), "the best reward's mark: " .. plain(rowOf("Skirmish").reward:GetText()))
assert(not rowOf("Horde Thing"), "only for me")
f.mine:Click()
assert(plain(rowOf("Horde Thing").status:GetText()) == "nur Horde")
f.mine:Click()

-- a click opens the quest view (F-349): the whole path of the open pre-quests, then rewards and needs
rowOf("Skirmish"):Click()
local qs0 = AmisiaDB.settings.questsPage
assert(qs0.open == 21 and f.view:IsShown() and not f.listView:IsShown() and not f.zone:IsShown(), "the view")
local D = f.view
local function viewSteps()
    local kinds, steps = {}, {}
    for _, e in ipairs(D.list.items) do
        kinds[#kinds + 1] = e.kind
        if e.kind == "step" then steps[#steps + 1] = e.st end
    end
    return table.concat(kinds, ","), steps
end
local kinds, steps = viewSteps()
assert(kinds == "qhead,step,step,step,qhead,step,step,step,qhead,step,step,step,step,step,sect,reward,sect", kinds)
assert(steps[1].text == "Nimm die Quest bei Marshal McBride an" and steps[1].now and has(steps[1].where, "Nordhain"), steps[1].where)
assert(steps[2].text == "Das Ziel siehst du im Questlog, sobald du die Quest hast." and steps[3].text == "Gib die Quest ab")
assert(steps[5].text == "Erkunde den Ort" and has(steps[5].where, "Wald von Elwynn 30, 40"), tostring(steps[5].where))
assert(steps[6].text == "Gib die Quest bei Marshal McBride ab", steps[6].text)
assert(steps[8].text == "Töte Kobold Vermin" and has(steps[8].where, "(+1 Ort)"), steps[8].where)
assert(steps[9].text == "Besorge Kobold Candle" and has(steps[9].where, "fällt von Kobold Vermin · Wald von Elwynn"), steps[9].where)
assert(steps[10].text == "Hab Echo Note dabei" and steps[10].where == "bekommst du für die Quest", steps[10].where)
assert(steps[11].text == "Gib die Quest bei Gryan Stoutmantle ab" and has(steps[11].where, "Westfall 56, 48"), steps[11].where)
-- the head: back, the status, the title with level, zone and chain; the next step with "Hinführen"
assert(plain(D.status:GetText()):find("^Gesperrt: Vorquest fehlt"), plain(D.status:GetText()))
assert(has(plain(D.title:GetText()), "Skirmish at Echo Ridge") and has(plain(D.title:GetText()), "ab Stufe 5")
    and has(plain(D.title:GetText()), "nur Allianz") and has(plain(D.title:GetText()), "Reihe 0/3"), plain(D.title:GetText()))
assert(has(plain(D.next:GetText()), "Nächster Schritt: Nimm die Quest bei Marshal McBride an"), plain(D.next:GetText()))
D.go:Click()
assert(NS.MapTarget() and NS.MapTarget().label == "Questgeber Marshal McBride", tostring(NS.MapTarget() and NS.MapTarget().label))
NS.MapClearTarget()
-- the rows as drawn: the quest heads, the now mark, the step's buttons
local function drawn(kind, n)
    local k = 0
    for _, r in ipairs(D.list.rows) do
        if r:IsShown() and r.item and r.item.kind == kind then
            k = k + 1
            if k == (n or 1) then return r end
        end
    end
end
assert(has(plain(drawn("qhead").l1:GetText()), "Quest 1 von 3: Kobold Camp Cleanup"), plain(drawn("qhead").l1:GetText()))
assert(has(plain(drawn("step").l1:GetText()), "« Jetzt") and drawn("step").way:IsShown(), plain(drawn("step").l1:GetText()))
-- the first pre-quest done: folded into one line, the next quest's steps come next
STUB.questsDone[7] = true
STUB.fire("QUEST_TURNED_IN", 7)
NS.Refresh()
local items = D.list.items
assert(items[1].kind == "fold" and items[1].n == 1 and items[2].kind == "qhead" and items[2].q.qid == 15, items[1].kind)
assert(has(plain(D.title:GetText()), "Reihe 1/3"), plain(D.title:GetText()))
drawn("fold"):Click()
assert(qs0.openPre and D.list.items[2].kind == "doneq" and D.list.items[2].qid == 7, "unfolded")
drawn("fold"):Click()
-- in the log: the log's lines with their counts, the places of the data; ready: the hand-in is next
STUB.questsDone[15], STUB.questsActive[21] = true, true
local keepObj, keepDone = C_QuestLog.GetQuestObjectives, C_QuestLog.IsComplete
C_QuestLog.GetQuestObjectives = function(q)
    if q ~= 21 then return {} end
    return { { type = "monster", text = "Koboldgezücht getötet: 3/8", finished = false },
             { type = "item", text = "Koboldkerze: 1/1", finished = true } }
end
STUB.fire("QUEST_ACCEPTED", 21)
NS.Refresh()
kinds, steps = viewSteps()
assert(steps[1].done and steps[2].text == "Koboldgezücht getötet: 3/8" and not steps[2].done and steps[2].now, steps[2].text)
assert(has(steps[2].where, "Wald von Elwynn") and steps[3].text == "Koboldkerze: 1/1" and steps[3].done, steps[3].text)
assert(has(plain(D.status:GetText()), "Im Log"), plain(D.status:GetText()))
C_QuestLog.IsComplete = function(q) return q == 21 end
STUB.fire("QUEST_LOG_UPDATE")
NS.Refresh()
kinds, steps = viewSteps()
assert(steps[2].done and steps[#steps].kind == "turnin" and steps[#steps].now, "the hand-in is next")
assert(has(plain(D.status:GetText()), "Abgabebereit"), plain(D.status:GetText()))
C_QuestLog.GetQuestObjectives, C_QuestLog.IsComplete = keepObj, keepDone
STUB.questsDone[7], STUB.questsDone[15], STUB.questsActive[21] = nil, nil, nil
NS.Quests._reset()   -- forgets the turn-ins of this session too
-- what it needs, unfolded
qs0.openNeeds = true
NS.Refresh()
local needs = {}
for _, e in ipairs(D.list.items) do if e.kind == "need" then needs[#needs + 1] = e end end
assert(#needs >= 1 and needs[1].text == "ab Stufe 5" and needs[1].ok, tostring(needs[1] and needs[1].text))
qs0.openNeeds = nil
-- back to the list
D.back:Click()
assert(not qs0.open and f.listView:IsShown() and not f.view:IsShown() and f.zone:IsShown(), "the list again")

-- the waypoint button
rowOf("Kobold").go:Click()
assert(NS.MapTarget() and NS.MapTarget().label == "Questgeber Marshal McBride")
NS.MapClearTarget()

-- a zone row folds
rowOf("Wald von Elwynn"):Click()
assert(AmisiaDB.settings.questsPage.collapsed[1429] and plain(texts()[1]) == "+ Wald von Elwynn (3)" and not rowOf("Kobold"))
rowOf("Wald von Elwynn"):Click()
assert(rowOf("Kobold"))

-- the zone pick: here (Northshire counts as Elwynn), then one zone
f.zone.onPick("here")
f.zone:SetValue("here")
assert(not rowOf("Westfall") and rowOf("Kobold") and has(plain(f.zone.label:GetText()), "Hier: Wald von Elwynn"), plain(f.zone.label:GetText()))
f.zone.onPick(1436)
assert(rowOf("Westfall") and not rowOf("Kobold"))
f.zone.onPick("all")

-- search
NS.Dispatch("quests echo")
t = texts()
assert(#t == 3 and has(t[2], "Investigate") and has(t[3], "Skirmish"), table.concat(t, " | "))
assert(f.search:GetText() == "echo")
NS.Dispatch("quests nichtsdergleichen")
assert(#texts() == 0 and f.empty:IsShown() and has(f.empty:GetText(), "Keine Quests"))
-- the filters are chips: the help says "Status einschalten", and "Filter zurücksetzen" brings
-- every zone and status back, clears the search and keeps "Nur für mich"
assert(has(f.empty:GetText(), "weitere Status einschalten") and not has(f.empty:GetText(), "Häkchen"), f.empty:GetText())
assert(f.reset:IsShown() and f.reset:GetText() == "Filter zurücksetzen")
f.chains:Click()
f.reset:Click()
local qs = AmisiaDB.settings.questsPage
assert(qs.search == "" and qs.zone == "all" and not qs.chains and qs.mine and qs.show.open and qs.show.locked and qs.show.done, "reset")
assert(f.search:GetText() == "" and #texts() > 0 and not f.empty:IsShown() and not f.reset:IsShown())
qs.show = { open = true, active = true, locked = false, done = false }
NS.Dispatch("quests")
assert(#texts() > 0 and not f.empty:IsShown())
-- a status chip starts the list at the top again, as the other filters do
-- (the list key: a new key sets the offset to 0; the few rows here clamp it anyway)
local key0 = f.listKey
f.show.locked:Click()
assert(f.listKey ~= key0 and f.list.offset == 0, "a status chip resets the scroll offset")
f.show.locked:Click()

-- F-348, F-349: ns.ShowQuest (a quest source clicked in the gear planner) opens its view, its reward marked
NS.ShowPage("raid")
assert(NS.ShowQuest(21, 5001) and NS.CurrentPage() == "quests")
qs = AmisiaDB.settings.questsPage
assert(qs.open == 21 and qs.openItem == 5001 and f.view:IsShown(), "the view of 21")
local mine
for _, e in ipairs(f.view.list.items) do if e.kind == "reward" then mine = e end end
assert(mine and mine.e.id == 5001 and mine.mine, "the planner's item marked")
assert(not NS.ShowQuest(999999), "a quest the data does not know")
f.view.back:Click()
assert(not qs.open)
f.reset:Click()
qs.show = { open = true, active = true, locked = false, done = false }
NS.Dispatch("quests")

-- the layout
local L = dofile(ADDON_DIR .. "/../tests/layout.lua")(f, 602, 478)
local r1 = f.list.rows[2]
L.row("head", f.zone, f.search)
L.row("chips", f.show.open, f.show.active, f.show.locked, f.show.done, f.chains, f.upgrades, f.mine)
L.row("columns", f.head.title, f.head.level, f.head.status, f.head.reward, f.head.go)
L.row("row", r1.title, r1.level, r1.status, r1.reward, r1.go)
L.row("list", f.list, f.list.bar)
L.inside("list bar", f.list.bar)
L.column("page", f.zone, f.show.open, f.counts, f.head.title, f.list)
assert(f.hint.isHelp and f.data.isHelp)
for _, fs in ipairs({ f.counts, f.head.reward, f.head.go }) do L.fits(fs) end
-- the goals as lines for the dungeon quests' cards (F-349 decision 4)
local gl = NS.QuestSteps.GoalLines(21)
assert(gl[1] == "Töte Kobold Vermin · Wald von Elwynn 45, 30 (+1 Ort)" and #gl == 3, tostring(gl[1]))
-- the quest view (F-349): back and status in the head row, the next step with "Hinführen", the rows under it
NS.ShowQuest(21)
local V = f.view
L.row("view head", V.back, V.status)
L.row("next step", V.next, V.go)
L.column("view", V.back, V.title, V.next, V.list)
L.inside("view list bar", V.list.bar)

V.back:Click()

-- the switch takes the page away
NS.Set("quests.enabled", false); STUB.tick(0)
assert(NS.CurrentPage() ~= "quests", "the page closes")
NS.Set("quests.enabled", true)
print("quests page: rows, chips, chain, waypoint, zones, search, layout")
