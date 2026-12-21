-- The quests page (Pages/Quests.lua): the head (zone pick, search, "Filter", "Aufräumen"), the box "Was
-- jetzt?" (ready, log, nearby, F-353), the help line of the first open, the groups "Im Log" > "Verfügbar in
-- <Zone>" > other zones that fold, quest rows with level, status or reason, chain progress, XP, the rewards'
-- icons, the arrow and the diamond, the menu "Filter", a click opening the quest view (F-349), the empty
-- texts, the layout at 602 x 478 and the command.
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local T = NS.Theme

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
local B = f.box
-- the menu "Filter": its shown entries, a click on the one whose word holds part
local function menuTexts()
    local out = {}
    for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() then out[#out + 1] = (b.label:GetText():gsub("|t ", "|t")) end end
    return out
end
local function pick(part)
    if not (AmisiaMenu and AmisiaMenu:IsShown() and AmisiaMenu.owner == f.filter) then f.filter:Click() end
    for _, b in ipairs(AmisiaMenu.buttons) do
        if b:IsShown() and has(plain(b.label:GetText()), part) then
            b:Click()
            return
        end
    end
    error("no menu entry " .. part)
end
local function checked(part)
    f.filter:Click()
    local on
    for _, t in ipairs(menuTexts()) do
        if has(plain(t), part) then on = has(t, "ReadyCheck-Ready") end
    end
    AmisiaMenu:Hide()
    return on
end
local function rowOf(part)
    for _, r in ipairs(f.list.rows) do
        if r:IsShown() and has(plain(r.title:GetText()), part) then return r end
    end
end

-- defaults: open and in the log, for me; the player's zone first ("Verfügbar in"), then the others by name
assert(checked("Annehmbar") and checked("Im Log") and not checked("Gesperrt") and not checked("Erledigt") and checked("Nur für mich"))
local t = texts()
assert(t[1] == "- Verfügbar in Wald von Elwynn (1)" and t[2] == "Kobold Camp Cleanup [0/3]", t[1] .. " / " .. tostring(t[2]))
assert(t[3] == "- Westfall (1)" and t[4] == "Found a Note", table.concat(t, " | "))
-- the first open: one line of help instead of the counts, until the page was hidden once
local HELP = "Hier findest du jede Quest für deine Figur: was als Nächstes dran ist, was du annehmen kannst und wohin du gehst."
assert(plain(f.counts:GetText()) == HELP and not AmisiaDB.settings.questsPage.helpSeen, plain(f.counts:GetText()))
NS.ShowPage("raid")
assert(AmisiaDB.settings.questsPage.helpSeen, "seen once the page was hidden")
NS.Dispatch("quests")
assert(plain(f.counts:GetText()) == "0 im Log · 2 annehmbar · 3 gesperrt · 0 erledigt", plain(f.counts:GetText()))
assert(plain(rowOf("Kobold").status:GetText()) == "annehmbar" and rowOf("Kobold").way:IsShown() and rowOf("Kobold").map:IsShown())
assert(not rowOf("Found a Note").way:IsShown() and not rowOf("Found a Note").map:IsShown(), "an item start has no waypoint")
assert(has(plain(f.data:GetText()), "06.10.2026") and has(plain(f.data:GetText()), "6 Quests"))
-- the box: nothing ready, nothing in the log, nothing to take near a level 12 (Kobold Camp Cleanup is too low)
assert(plain(B.title:GetText()) == "Was jetzt?" and plain(B.ready:GetText()) == "Abgabebereit: 0" and plain(B.log:GetText()) == "Im Log: 0")
assert(not B.ready:IsEnabled() and plain(B.nearHead:GetText()) == "Keine annehmbare Quest in deiner Nähe.", plain(B.nearHead:GetText()))
assert(not B.near[1]:IsShown())

-- the menu "Filter": the statuses and filters with a check mark, "Filter zurücksetzen" last
f.filter:Click()
local mt = menuTexts()
assert(#mt == 8 and plain(mt[1]) == "Annehmbar" and has(mt[1], "ReadyCheck-Ready") and plain(mt[3]) == "Gesperrt"
    and not has(mt[3], "ReadyCheck") and plain(mt[8]) == "Filter zurücksetzen", table.concat(mt, " | "))
AmisiaMenu:Hide()
-- locked: the reason in the row
pick("Gesperrt")
assert(AmisiaDB.settings.questsPage.show.locked and checked("Gesperrt"))
assert(plain(rowOf("Investigate").status:GetText()) == "Vorquest fehlt: Kobold Camp Cleanup")
assert(plain(rowOf("Westfall Stew").level:GetText()) == "14" and plain(rowOf("Westfall Stew").status:GetText()) == "ab Level 14")
-- the rewards' icons: the upgrade framed green, its tooltip the item
local sk = rowOf("Skirmish")
assert(sk.rw[1]:IsShown() and sk.rw[1].id == 5001 and not sk.rw[2]:IsShown(), "one reward icon")
local edge = sk.rw[1].edges[1].color
assert(edge[1] == T.QUESTPAGE.UP[1] and edge[2] == T.QUESTPAGE.UP[2] and edge[4] == 1, "an upgrade framed green")
sk.rw[1]:GetScript("OnEnter")(sk.rw[1])
GameTooltip:Hide()
-- the XP: as seen at this level, "~" when seen at another, nothing when never
assert(plain(sk.xp:GetText()) == "", plain(sk.xp:GetText()))
NS.QuestXP.Record(21, 650, 12)
NS.Refresh()
assert(plain(rowOf("Skirmish").xp:GetText()) == "650", plain(rowOf("Skirmish").xp:GetText()))
NS.QuestXP.Record(15, 400, 30)
NS.Refresh()
assert(plain(rowOf("Investigate").xp:GetText()) == "~400", plain(rowOf("Investigate").xp:GetText()))
assert(not rowOf("Horde Thing"), "only for me")
pick("Nur für mich")
assert(plain(rowOf("Horde Thing").status:GetText()) == "nur Horde" and not checked("Nur für mich"))
pick("Nur für mich")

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
assert(not qs0.open and f.listView:IsShown() and not f.view:IsShown() and f.zone:IsShown() and f.filter:IsShown(), "the list again")

-- the arrow: the waypoint to the quest giver; the diamond: that and the world map
rowOf("Kobold").way:Click()
assert(NS.MapTarget() and NS.MapTarget().label == "Questgeber Marshal McBride")
NS.MapClearTarget()
rowOf("Kobold").map:Click()
assert(NS.MapTarget() and NS.MapTarget().label == "Questgeber Marshal McBride")
NS.MapClearTarget()

-- a zone row folds
rowOf("Wald von Elwynn"):Click()
assert(AmisiaDB.settings.questsPage.collapsed[1429] and plain(texts()[1]) == "+ Verfügbar in Wald von Elwynn (3)" and not rowOf("Kobold"))
rowOf("Wald von Elwynn"):Click()
assert(rowOf("Kobold"))

-- in the log and ready (F-353): the group "Im Log" first, the box counts them, its links open the quest
-- and show the log alone
STUB.questsActive[21] = true
local keepDone2 = C_QuestLog.IsComplete
C_QuestLog.IsComplete = function(q) return q == 21 end
STUB.fire("QUEST_ACCEPTED", 21)
NS.Refresh()
t = texts()
assert(t[1] == "- Im Log (1)" and has(t[2], "Skirmish at Echo Ridge") and t[3] == "- Verfügbar in Wald von Elwynn (2)", table.concat(t, " | "))
assert(plain(rowOf("Skirmish").status:GetText()) == "abgabebereit", plain(rowOf("Skirmish").status:GetText()))
assert(plain(B.ready:GetText()) == "Abgabebereit: 1" and B.ready:IsEnabled() and plain(B.log:GetText()) == "Im Log: 1")
rowOf("Im Log"):Click()
assert(AmisiaDB.settings.questsPage.collapsed.log and texts()[1] == "+ Im Log (1)" and not rowOf("Skirmish"), "the log's head folds")
B.ready:Click()
assert(AmisiaDB.settings.questsPage.open == 21 and f.view:IsShown(), "ready: its quest view")
f.view.back:Click()
B.log:Click()
qs0 = AmisiaDB.settings.questsPage
assert(qs0.show.active and not qs0.show.open and not qs0.show.locked and not qs0.collapsed.log, "the log alone")
t = texts()
assert(#t == 2 and t[1] == "- Im Log (1)", table.concat(t, " | "))
C_QuestLog.IsComplete = keepDone2
STUB.questsActive[21] = nil
NS.Quests._reset()
pick("Filter zurücksetzen")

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
-- the filters are behind "Filter": the help names it, and "Filter zurücksetzen" brings every zone and
-- status back, clears the search and keeps "Nur für mich"
assert(has(f.empty:GetText(), "Unter \"Filter\" weitere Status einschalten") and not has(f.empty:GetText(), "Häkchen"), f.empty:GetText())
assert(f.reset:IsShown() and f.reset:GetText() == "Filter zurücksetzen")
pick("Reihen")
f.reset:Click()
local qs = AmisiaDB.settings.questsPage
assert(qs.search == "" and qs.zone == "all" and not qs.chains and qs.mine and qs.show.open and qs.show.locked and qs.show.done, "reset")
assert(f.search:GetText() == "" and #texts() > 0 and not f.empty:IsShown() and not f.reset:IsShown())
qs.show = { open = true, active = true, locked = false, done = false }
NS.Dispatch("quests")
assert(#texts() > 0 and not f.empty:IsShown())
-- a status starts the list at the top again, as the other filters do
-- (the list key: a new key sets the offset to 0; the few rows here clamp it anyway)
local key0 = f.listKey
pick("Gesperrt")
assert(f.listKey ~= key0 and f.list.offset == 0, "a status resets the scroll offset")
pick("Gesperrt")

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
L.row("head", f.zone, f.search, f.filter, f.clean)
L.row("columns", f.head.level, f.head.title, f.head.status, f.head.xp, f.head.reward)
L.row("row", r1.level, r1.title, r1.status, r1.xp, r1.rw[1], r1.rw[2], r1.rw[3], r1.way, r1.map)
L.row("list", f.list, f.list.bar)
L.inside("list bar", f.list.bar)
L.column("page", f.zone, f.box, f.counts, f.head.title, f.list)
L.inside("box", f.box)
L.row("box head", B.title, B.ready, B.log)
L.column("box rows", B.rows[1], B.rows[2], B.rows[3], B.rows[4])
for i = 1, 4 do L.inside("box row " .. i, B.rows[i]) end
L.row("nearby", B.near[1], B.near[2], B.near[3])
L.inside("nearby 3", B.near[3])
assert(f.hint.isHelp and f.data.isHelp)
for _, fs in ipairs({ f.counts, f.head.level, f.head.xp, f.head.reward }) do L.fits(fs) end
f.counts:SetText(HELP)
L.fits(f.counts)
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

-- "In deiner Nähe annehmbar" (F-353): the open quests for me from 8 levels below up to mine, nearest first (the
-- same continent), then by level, at most five; a click opens the quest view
STUB.maps[1429].world = { 0, 0, 0, 1000, 1000 }
STUB.maps[425].world = { 0, 400, 300, 200, 200 }
STUB.maps[1436].world = { 0, -1000, 0, 1000, 1000 }
STUB.maps[1411] = { name = "Durotar", mapType = 3, world = { 1, 0, 0, 1000, 1000 } }
STUB.place.map = 1429
STUB.map.pos = { x = 0.5, y = 0.5 }
STUB.level = 20
local keepData = NS.QUEST_DATA
NS.QUEST_DATA = { built = "2026-10-06", source = "test", count = 9, Z = {}, N = {},
    Q = {
        [901] = "1429;Near Low;14;A;0;0;0;0;1429:5000:5100;O;;;;",     -- 10 yd, level 14
        [902] = "1429;Near High;19;A;0;0;0;0;1429:5000:5100;O;;;;",    -- 10 yd, level 19: before Near Low
        [903] = "1429;Far;15;A;0;0;0;0;1429:9000:9000;O;;;;",
        [904] = "1429;Middle;16;A;0;0;0;0;1429:6000:5000;O;;;;",
        [905] = "1436;West;17;A;0;0;0;0;1436:5000:5000;O;;;;",
        [906] = "1411;Other Continent;18;A;0;0;0;0;1411:5000:5000;O;;;;",
        [907] = "1429;Too Low;11;A;0;0;0;0;1429:5000:5000;O;;;;",
        [908] = "1429;Too High;21;A;0;0;0;0;1429:5000:5000;O;;;;",
        [909] = "1429;Horde Near;18;H;0;0;0;0;1429:5000:5000;O;;;;",
        [910] = "1429;Sixth;12;A;0;0;0;0;1429:8000:8000;O;;;;",
    },
}
NS.Quests._reset()
NS.Dispatch("quests")
local now = NS.Quests.WhatNow()
local order = {}
for _, e in ipairs(now.near) do order[#order + 1] = e.qid end
assert(table.concat(order, ",") == "902,901,904,910,903", table.concat(order, ","))
assert(now.lo == 12 and now.hi == 19)
assert(plain(B.nearHead:GetText()) == "In deiner Nähe annehmbar: 5 (Stufe 12-19)", plain(B.nearHead:GetText()))
assert(plain(B.near[1]:GetText()) == "Near High (St. 19)" and B.near[5]:IsShown() and not B.near[6]:IsShown(), plain(B.near[1]:GetText()))
B.near[1]:GetScript("OnEnter")(B.near[1])
GameTooltip:Hide()
B.near[2]:Click()
assert(AmisiaDB.settings.questsPage.open == 901 and f.view:IsShown(), "a nearby quest opens its view")
f.view.back:Click()
-- kept: the same state and place ask nothing again
local parsed = 0
local keepParse = NS.Map.ParsePoints
NS.Map.ParsePoints = function(...) parsed = parsed + 1 return keepParse(...) end
NS.Quests.WhatNow()
assert(parsed == 0, "kept per state and place: " .. parsed)
NS.Map.ParsePoints = keepParse
-- without a position: those of the player's zone
STUB.map.pos = nil
NS.Quests._reset()
now = NS.Quests.WhatNow()
assert(#now.near == 5 and now.near[1].yards == nil, tostring(#now.near))
NS.QUEST_DATA = keepData
STUB.level, STUB.place.map = 12, 425
NS.Quests._reset()
NS.Dispatch("quests")

-- the switch takes the page away
NS.Set("quests.enabled", false); STUB.tick(0)
assert(NS.CurrentPage() ~= "quests", "the page closes")
NS.Set("quests.enabled", true)
print("quests page: box, groups, rows, filter menu, help, chain, waypoint, zones, search, layout")
