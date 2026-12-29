-- The page "Ausrüstungsplaner" (UI/Pages/Planner.lua, F-149, D-77): first in the tab Ausrüstung; the
-- doll of the goals window's builder in the page's sizes (8 slots left with shirt and tabard, 8 right,
-- the weapons under the model), the slots' quality frames and the green frame of a worn target, the
-- enchant squares (an icon for the enchantment on it, "+" where one fits, the menu, none where nothing
-- fits); the list: the chosen slot's suggestions with level and source, gain, source symbol and star;
-- an Alt-click makes a row the own pick (again: lifts it; a plain click does not, D-310), the star toggles the wish; the wish list tab; the
-- search; the level range (boxes, Meine Stufe, Alle above the own level); the side bar's set marks
-- with their counts, a mark shows that category's sets, a set opens its pieces, back to the
-- suggestions; Zurücksetzen asks first; the warning while an own pick is not used; 602 x 478. Since D-80
-- also the goals window's parts: the tab Ziele, "Deine Wahl", a link or id in the search box, Optionen,
-- Ziele | Angelegt, the score, every way to the window opening the page, no window rows, the migration.
local Gear = NS.Gear
local PL = NS.Theme.PLANNER
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
-- a row is chosen with Alt held (D-310)
local function alt(row) STUB.alt = true; row:Click(); STUB.alt = false end
-- the lines a tooltip got (the stub keeps none)
local function tipOf(fn)
    local out, keep = {}, GameTooltip.AddLine
    GameTooltip.AddLine = function(_, t) out[#out + 1] = tostring(t) end
    fn()
    GameTooltip.AddLine = keep
    return table.concat(out, "\n")
end
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

STUB.class, STUB.level = "WARRIOR", 58
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.GEAR = { game = "forever", cap = 60, built = "test-planner", I = {}, Z = {}, S = {
    { "X", "Geschmolzener Kern", "Ragnaros", 409, 2717, 1, 0 },   -- 1
    { "D", "Stratholme", "Baron Totenschwur", nil, 329, 2017 },   -- 2
    { "C", "leatherworking", 300 },                                -- 3
    { "Q", "Endlich frei", 30, 25, "", 1429, 5000, 0 },            -- 4
} }
STUB.areas[2717], STUB.areas[2017] = "Geschmolzener Kern", "Stratholme"
Gear._reset()
local LINKS = {}
local function gear(id, name, loc, strength, level, sources, quality)
    LINKS[id] = STUB.item(id, name, quality or 4)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID = "INVTYPE_" .. loc, 4, 4
    it.stats, it.minLevel = { ITEM_MOD_STRENGTH_SHORT = strength }, level
    if sources then
        NS.GEAR.I[id] = { loc, 4, 4, level, quality or 4, 1, 60, 0, 0, 0 }
        for _, n in ipairs(sources) do NS.GEAR.I[id][#NS.GEAR.I[id] + 1] = n end
    end
end
gear(401, "Helm des Kerns", "HEAD", 40, 60, { 1 })
gear(402, "Helm der Pest", "HEAD", 30, 58, { 2 }, 3)
gear(403, "Brust der Pest", "CHEST", 35, 58, { 2 })
gear(404, "Teufelssaurier-Stulpen", "HAND", 20, 53, { 3 })
gear(405, "Teufelssaurier-Gamaschen", "LEGS", 25, 53, { 3 })
gear(406, "Anfängerhelm", "HEAD", 5, 10, { 2 }, 2)
gear(407, "Armschiene", "WRIST", 5, 40, { 2 })
gear(410, "Alter Helm", "HEAD", 2, 1)
gear(408, "Queststiefel", "FEET", 10, 25, { 4 })
NS.BIS = { SET = {
    [1] = { name = "Pestset", items = { 402, 403 }, b = { { 2, "STRENGTH=10" } } },
    [2] = { name = "Teufelssaurier", items = { 404, 405 }, b = { { 2, "" } } },
} }
NS.Catalog._reset()
-- the enchantments: intellect on the chest now, strength for chest and wrist
NS.ENCHANT = { build = "test", built = "test", E = {
    [24] = "INTELLECT=2|0|0|Intellect +2", [41] = "STRENGTH=5|0|0|Strength +5", [60] = "STRENGTH=9|0|0|Strength +9",
}, S = { "r:100:24:333:1:4:CHEST,ROBE:", "r:101:41:333:150:4:CHEST,ROBE:", "r:103:60:333:150:4:WRIST:" } }
STUB.worn[1] = LINKS[410]
STUB.worn[5] = "|cffa335ee|Hitem:403:24::::::::58:::::|h[Brust der Pest]|h|r"
STUB.worn[9] = LINKS[407]
STUB.fire("PLAYER_EQUIPMENT_CHANGED")
assert(Gear.Available())
NS.BisSetSpec("dps")

---------------------------------------------------------------------------
-- the tab Ausrüstung: the planner first, then the gear page and its windows
---------------------------------------------------------------------------
NS.ShowTab("gear")
assert(NS.CurrentPage() == "planner", "the tab opens the planner first: " .. tostring(NS.CurrentPage()))
local F = AmisiaFrame
local function navKeys(kind)
    local out = {}
    for _, e in ipairs(F.navOrder) do
        if not kind or e.entry.kind == kind then out[#out + 1] = e.entry.key end
    end
    return table.concat(out, " ")
end
-- no side windows in the tab any more (D-80): the goals are the planner, the table opens from the page Ausrüstung
assert(navKeys("page") .. " | " .. navKeys("win") == "planner gear | ", navKeys())
-- the marks: the simulation's sets, the set categories, Ruf in a block of its own, counts on the level range (1 to 58)
assert(navKeys("jump") == "sim raid dungeon pvp craft world rep", navKeys("jump"))
local function mark(key)
    for _, e in ipairs(F.navOrder) do if e.entry.kind == "jump" and e.entry.key == key then return e end end
end
assert(mark("sim").button.rule:IsShown() and mark("raid").button.rule:IsShown() and mark("rep").button.rule:IsShown() and not mark("dungeon").button.rule:IsShown(), "three blocks")
assert(mark("dungeon").button.count:GetText() == "1" and mark("craft").button.count:GetText() == "1", "the counts")
assert(mark("dungeon").button.symbol:IsShown() and mark("dungeon").entry.icon.atlas == "Dungeon", "the client's mark")
for _, key in ipairs(PL.MARKS) do
    local def = PL.MARK_ICONS[key]
    assert(def.atlas or not def.file:lower():find("^interface\\icons\\"), "no item icon for the mark " .. key)
end

local f = NS.PageFrame("planner")
local d = f.doll
local P = PL.DOLL

---------------------------------------------------------------------------
-- the doll: 19 slots (17 and the shirt and the tabard), the model between, the weapons under it
---------------------------------------------------------------------------
local n = 0
for _ in pairs(d.slots) do n = n + 1 end
assert(n == 19, "19 slots: " .. n)
assert(#P.LEFT == 8 and #P.RIGHT == 8 and P.LEFT[6] == "SHIRT" and P.LEFT[7] == "TABARD", "8 and 8 as on the character frame")
assert(d.slots.HEAD.points.TOPLEFT.x == 0 and d.slots.HEAD.points.TOPLEFT.y == 0, "the left column from the top")
-- the panel: 40 % of the page (240 of 602), the doll as wide as the panel less its pads
local LW = math.max(PL.LEFT_MIN, math.min(PL.LEFT_MAX, math.floor(NS.Theme.PAGE_W * PL.LEFT_RATIO)))
assert(LW == 240 and f.panel:GetWidth() == LW and d.dollW == LW - 2 * PL.PAD, "the split at 602: " .. LW)
assert(d.slots.HANDS.points.TOPLEFT.x == d.dollW - P.SLOT, "the right column")
assert(d.slots.HEAD:GetWidth() == P.SLOT and P.SLOT == 38, "slots 38 px")
assert(d.slots.MAINHAND.points.TOPLEFT.y == -(P.MODEL_H + P.WEAPON_GAP), "the weapons under the model")
assert(d.model and d.model.unit == "player" and d.model.undressed, "the model wears the targets")
assert(d.parent == f.panel or d:GetParent() == f.panel, "the doll on the dark panel")
assert(d.points.TOPLEFT.x == PL.PAD and d.points.TOPLEFT.y == -PL.DOLL_Y)
-- the chosen slot: the first with an upgrade (the head), gold; the target's icon in its quality's frame
assert(d.slots.HEAD.item and d.slots.HEAD.item.id == 402, "the head's target: " .. tostring(d.slots.HEAD.item and d.slots.HEAD.item.id))
local function edge(b) return b.ringColor end
-- the slot's thin rounded ring (Amisia's own art) and the rounded icon
assert(d.slots.HEAD.ring.texture:find("slot_ring", 1, true) and d.slots.HEAD.edges == nil, "the rounded ring, no square edges")
local GOLD, DONE = NS.Theme.GOLD, PL.STATE_COLOR.done
assert(edge(d.slots.HEAD)[1] == GOLD[1] and edge(d.slots.HEAD)[2] == GOLD[2], "the chosen slot gold")
assert(d.slots.CHEST.item.id == 403 and edge(d.slots.CHEST)[1] == DONE[1] and edge(d.slots.CHEST)[2] == DONE[2],
    "the worn target in a green frame")
-- the shirt: what is worn (nothing here), the slot's art, no square, not chosen by a click
assert(not d.slots.SHIRT.item and d.slots.SHIRT.art:IsShown() and d.slots.SHIRT.ench == nil, "the shirt: empty, no enchant square")
d.slots.SHIRT:Click()
assert(AmisiaDB.settings.bis.planSlot == nil, "the shirt is not chosen")

---------------------------------------------------------------------------
-- the enchant squares: the one on the chest, "+" on the wrist, none on the head (nothing fits)
---------------------------------------------------------------------------
local chestQ, wristQ, headQ = d.slots.CHEST.ench, d.slots.WRIST.ench, d.slots.HEAD.ench
assert(chestQ:IsShown() and chestQ.icon:IsShown() and not chestQ.plus:IsShown(), "the chest's enchantment as an icon")
assert(wristQ:IsShown() and not wristQ.icon:IsShown() and wristQ.plus:IsShown() and wristQ.plus:GetText() == "+", "a + on the wrist")
assert(not headQ:IsShown(), "nothing fits the helm: no square")
assert(chestQ.points.TOPLEFT.rel == d.slots.CHEST and chestQ.points.TOPLEFT.x == PL.ENCH_GAP, "beside its slot, towards the model")
local mhQ = d.slots.MAINHAND.ench
assert(mhQ.points.BOTTOM and mhQ.points.BOTTOM.rel == d.slots.MAINHAND and mhQ.points.BOTTOM.y == PL.ENCH_GAP, "a weapon's square above it")
local handsQ = d.slots.HANDS.ench
assert(handsQ.points.TOPRIGHT.rel == d.slots.HANDS and handsQ.points.TOPRIGHT.x == -PL.ENCH_GAP, "the right column's square left of it")
-- a click on it: the list shows the slot's enchantments, the best first; a second click the items again
wristQ:Click()
local list = NS.PageFrame("planner").list
assert(list.items[1].enchItem and list.items[2].enchPick and list.items[3].enchHead and list.items[4].enchRow.id, "the worn item, the choice, a head, the best one")
assert(has(plain(list.rows[4].name:GetText()), "Strength +9"), "the wrist's enchantment: " .. tostring(list.rows[4].name:GetText()))
wristQ:Click()
assert(not list.items[1].enchItem and list.items[1].pickRow and f.title:GetText() == "Handgelenke", "items again, of that slot")
d.slots.HEAD:Click()
local tip = tipOf(function() chestQ.scripts.OnEnter(chestQ) end)
assert(has(tip, "Intellect +2") and has(tip, "Strength +5"), "the tooltip names the one on it and the better one: " .. tip)

---------------------------------------------------------------------------
-- the head row: name, level, the spec picker in the panel; the tabs, the search
---------------------------------------------------------------------------
assert(has(plain(f.who:GetText()), "Stufe 58"), plain(f.who:GetText()))
assert(f.spec:GetWidth() == PL.SPEC_W and f.spec.points.LEFT.rel == f.who, "the spec picker after the name")
assert(f.tabSuggest.on and not f.tabWish.on and not f.warn:IsShown(), "Vorschläge chosen, no warning")
assert(f.title:GetText() == "Kopf", "the chosen slot's name: " .. tostring(f.title:GetText()))

---------------------------------------------------------------------------
-- the list: the head's suggestions on 1 to 58
---------------------------------------------------------------------------
local function ids()
    local out = {}
    for _, e in ipairs(f.list.items) do
        out[#out + 1] = tostring(e.id or (e.set and ("set" .. e.set.id)) or (e.pickRow and "pick") or (e.header and e.header.key)
            or (e.goal and e.key) or (e.wishHead and ("@" .. e.label)) or "note")
    end
    return table.concat(out, ",")
end
-- the shown row of an item
local function rowOf(id)
    for _, r in ipairs(f.list.rows) do if r:IsShown() and r.item and r.item.id == id then return r end end
end
-- Vorschläge: "Deine Wahl" first, then the ranking
assert(ids() == "pick,402,406", "the head's ranking at 58: " .. ids())
assert(has(plain(f.list.rows[1].name:GetText()), "Keine eigene Wahl") and not f.list.rows[1].del:IsShown(), "no own pick yet")
assert(f.lo:GetText() == "1" and f.hi:GetText() == "58" and f.mine.on and not f.all.on, "Meine Stufe")
local row = rowOf(402)
assert(has(plain(row.name:GetText()), "Helm der Pest"), "the name")
assert(has(row.name:GetText(), "ff0070dd"), "in its quality's colour")
assert(has(plain(row.sub:GetText()), "Stufe 58") and (has(row.sub:GetText(), "Stratholme") or has(row.sub:GetText(), "Baron")),
    "level and source: " .. plain(row.sub:GetText()))
-- the slot's best on the range: "BiS" first in its line (F-252), the second without
assert(plain(row.sub:GetText()):find("^BiS · Stufe 58") and not has(plain(rowOf(406).sub:GetText()), "BiS"), plain(row.sub:GetText()))
assert(has(plain(row.gain:GetText()), "%"), "the gain in percent: " .. plain(row.gain:GetText()))
assert(row.src:IsShown() and row.src.atlas == "Dungeon", "the source's symbol: the dungeon mark")
-- the symbol's tooltip says where a click goes; the click opens Stratholme at the Baron (F-157)
local srcTip = tipOf(function() row.srcBtn:GetScript("OnEnter")(row.srcBtn) end)
assert(has(srcTip, "Stratholme") and has(srcTip, "beim Boss mit diesem Item"), "the symbol's tooltip: " .. srcTip)
do
    local shown
    local keep = NS.ShowDungeonItem
    NS.ShowDungeonItem = function(key, id) shown = key .. ":" .. id end
    row.srcBtn:Click()
    NS.ShowDungeonItem = keep
    assert(shown == NS.Dungeons.SourceKey(NS.GEAR.S[2]) .. ":402", "the click opens the dungeon at the item: " .. tostring(shown))
end
assert(row.star:IsShown() and not row.star.on, "the star grey")
assert(row:GetHeight() == PL.ROW_H - 1 and row.frame._w == PL.ROW_ICON, "rows " .. PL.ROW_H .. " high, the icon " .. PL.ROW_ICON)
-- the list fills the right half down to the page's bottom
local x0 = LW + PL.GAP
assert(f.list.points.TOPLEFT.x == x0 and f.list:GetWidth() == NS.Theme.PAGE_W - x0 - NS.Theme.SCROLL_ROOM, "the right half")
-- the class row over it (F-257, D-190): a row and a gap lower, the rows to the page's bottom
local LAY = NS.Theme.LAYOUT
assert(f.list.points.TOPLEFT.y == f.top - LAY.ROW_H - LAY.GAP, "under the class row")
assert(f.list.rowCount == math.floor((NS.Theme.PAGE_H - 52 - LAY.ROW_H - LAY.GAP) / PL.ROW_H), "rows to the bottom: " .. f.list.rowCount)

---------------------------------------------------------------------------
-- the class crests (the own first, framed) and "Alle Plätze" at the right end (F-252): every slot by slot
---------------------------------------------------------------------------
assert(f.slotAll:IsShown() and not f.slotAll.on and #f.classIcons == 9, "Alle Plätze and 9 crests")
assert(f.classIcons[1].class == "WARRIOR" and f.classIcons[1].on and f.classIcons[1].edges[1]:IsShown()
    and not f.classIcons[2].on, "the own class first, framed")
assert(f.classIcons[9].points.TOPLEFT.x + f.classIcons[9]:GetWidth() <= f.slotAll.points.TOPRIGHT.x - f.slotAll:GetWidth(),
    "the crests left of Alle Plätze")
f.slotAll:Click()
assert(AmisiaDB.settings.bis.slotFilter == "all" and f.slotAll.on and f.title:GetText() == "Alle Plätze", "every slot")
local heads, firstHead = 0, nil
for _, e in ipairs(f.list.items) do
    if e.slotHead then heads = heads + 1 firstHead = firstHead or e end
end
assert(heads == 15 and firstHead.slotHead == "HEAD" and f.list.items[2].id == 402 and f.list.items[2].pickSlot == "HEAD"
    and f.list.items[3].id == 406, "the head's group first, its best under it: " .. ids())
assert(plain(f.list.rows[1].name:GetText()) == "Kopf", "the group's head: " .. plain(f.list.rows[1].name:GetText()))
f.list.rows[1]:Click()
assert(AmisiaDB.settings.bis.slotFilter == nil and AmisiaDB.settings.bis.planSlot == "HEAD" and ids() == "pick,402,406", "the head alone again")
f.slotAll:Click()
f.slotAll:Click()
assert(AmisiaDB.settings.bis.slotFilter == nil and ids() == "pick,402,406", "a second click: the chosen slot again")
d.slots.FINGER1:Click()
assert(AmisiaDB.settings.bis.planSlot == "FINGER1", "a slot on the model: the ring")
d.slots.HEAD:Click()
assert(AmisiaDB.settings.bis.planSlot == "HEAD" and ids() == "pick,402,406", "back to the head")

---------------------------------------------------------------------------
-- an Alt-click: the own pick of the slot, shown on the doll; again: lifted. A plain click chooses nothing and says so once;
-- the menu's first entry chooses too (D-310)
---------------------------------------------------------------------------
do
    local said, msg = {}, NS.msg
    NS.msg = function(t) said[#said + 1] = t end
    rowOf(406):Click()
    rowOf(402):Click()
    NS.msg = msg
    assert(NS.BisPick("HEAD") == nil, "a plain click chooses nothing")
    assert(#said == 1 and has(said[1], "Alt-Klick"), "said once: " .. table.concat(said, "|"))
    rowOf(406):GetScript("OnClick")(rowOf(406), "RightButton")
    local first = AmisiaMenu.buttons[1]
    assert(plain(first.label:GetText()) == "Als deine Wahl nehmen", plain(first.label:GetText()))
    first:Click()
    assert(NS.BisPick("HEAD") == 406, "the menu chooses")
    rowOf(406):GetScript("OnClick")(rowOf(406), "RightButton")
    first = AmisiaMenu.buttons[1]
    assert(plain(first.label:GetText()) == "Wahl entfernen", plain(first.label:GetText()))
    first:Click()
    assert(NS.BisPick("HEAD") == nil, "and lifts")
    AmisiaMenu:Hide()
    local lines = {}
    local addLine = GameTooltip.AddLine
    GameTooltip.AddLine = function(self, text, ...) lines[#lines + 1] = text; return addLine(self, text, ...) end
    rowOf(406):GetScript("OnEnter")(rowOf(406))
    GameTooltip.AddLine = addLine
    assert(has(table.concat(lines, "|"), "Alt-Klick: deine Wahl für Kopf"), table.concat(lines, "|"))
end
-- the chip "Nach Stufe" left of "Alle Plätze" (F-409): the level an item needs, highest first, lowest first, by gain again; kept
do
    assert(f.sortLvl:IsShown() and not f.sortLvl.on and plain(f.sortLvl.label:GetText()) == "Nach Stufe", plain(f.sortLvl.label:GetText()))
    assert(ids() == "pick,402,406", "by gain: " .. ids())
    f.sortLvl:Click()
    assert(AmisiaDB.settings.bis.planSort == "down" and f.sortLvl.on and plain(f.sortLvl.label:GetText()) == "Stufe absteigend")
    assert(ids() == "pick,402,406", "the highest level first: " .. ids())
    f.sortLvl:Click()
    assert(AmisiaDB.settings.bis.planSort == "up" and f.sortLvl.on and plain(f.sortLvl.label:GetText()) == "Stufe aufsteigend")
    assert(ids() == "pick,406,402", "the lowest level first: " .. ids())
    f.slotAll:Click()
    local at402, at406
    for i, e in ipairs(f.list.items) do
        if e.id == 402 then at402 = i elseif e.id == 406 then at406 = i end
    end
    assert(at402 and at406 and at406 < at402, "in every slot of Alle Plätze too")
    f.slotAll:Click()
    f.sortLvl:Click()
    assert(AmisiaDB.settings.bis.planSort == nil and not f.sortLvl.on and ids() == "pick,402,406", "by gain again: " .. ids())
    AmisiaDB.settings.bis.planSort = "nonsense"
    NS.Refresh()
    assert(not f.sortLvl.on and ids() == "pick,402,406", "a broken save is no order")
    AmisiaDB.settings.bis.planSort = nil
    local right = f.slotAll:GetLeft() or 0
    assert((f.sortLvl:GetRight() or 0) <= right, "left of Alle Plätze")
end
alt(rowOf(406))
assert(NS.BisPick("HEAD") == 406, "the beginner's helm is the own pick")
assert(d.slots.HEAD.item.id == 406, "and on the doll")
assert(rowOf(406).sel:IsShown() and has(rowOf(406).name:GetText(), "auctionhouse-icon-favorite"), "marked with the star")
-- the menu of the button "Vorlagen" (F-239; "Zurücksetzen" is its last entry): its last entry
local function resetEntry()
    f.tpl:Click()
    local last
    for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() then last = b end end
    AmisiaMenu:Hide()
    return last
end
local re = resetEntry()
assert(plain(re.label:GetText()) == "Zurücksetzen" and re:GetScript("OnClick") ~= nil, "Zurücksetzen while a pick is there")
-- "Deine Wahl": the pick, overtaken by the better helm: Übernehmen; the red X lifts it
local pr = f.list.rows[1]
assert(has(plain(pr.name:GetText()), "Deine Wahl: Anfängerhelm") and pr.del:IsShown(), plain(pr.name:GetText()))
if pr.take:IsShown() then
    assert(has(plain(pr.sub:GetText()), "Überholt"), plain(pr.sub:GetText()))
    pr.take:Click()
    assert(NS.BisPick("HEAD") == 402, "Übernehmen takes the better one")
    NS.BisSetPick("HEAD", 406)
end
f.list.rows[1].del:Click()
assert(NS.BisPick("HEAD") == nil, "the red X lifts it")
alt(rowOf(406))
alt(rowOf(406))
assert(NS.BisPick("HEAD") == nil and d.slots.HEAD.item.id == 402, "a second click lifts it")
assert(resetEntry():GetScript("OnClick") == nil, "nothing to reset: grey")

---------------------------------------------------------------------------
-- the star: on the wish list and off again; the wish list tab
---------------------------------------------------------------------------
rowOf(402).star:Click()
assert(NS.BisChar().wish[402], "the star puts it on the wish list")
assert(rowOf(402).star.on, "the star gold")
f.tabWish:Click()
assert(f.tabWish.on and not f.tabSuggest.on and ids() == "@Stratholme,402", "the wish list by source: " .. ids())
assert(has(f.title:GetText(), "Wunschliste (1)"), f.title:GetText())
assert(has(plain(f.list.rows[1].sub:GetText()), "1 Wunsch"), plain(f.list.rows[1].sub:GetText()))
assert(has(plain(f.list.rows[2].sub:GetText()), "Kopf"), "the wish's slot in its line")
f.list.rows[2].star:Click()
assert(not NS.BisChar().wish[402] and ids() == "note", "off the list: " .. ids())
assert(has(plain(f.list.rows[1].name:GetText()), "Noch keine Wünsche"), "the empty list says so")
f.tabSuggest:Click()
assert(ids() == "pick,402,406")

---------------------------------------------------------------------------
-- a slot click: its suggestions
---------------------------------------------------------------------------
d.slots.CHEST:Click()
assert(AmisiaDB.settings.bis.planSlot == "CHEST" and f.title:GetText() == "Brust" and ids() == "pick,403", ids())
assert(edge(d.slots.CHEST)[1] == GOLD[1], "the chosen slot gold, over the green")
local rare = NS.Theme.QUALITY_RGB[3]
assert(edge(d.slots.HEAD)[1] == rare[1] and edge(d.slots.HEAD)[3] == rare[3], "the head's target in its quality's frame (rare)")
d.slots.HEAD:Click()

---------------------------------------------------------------------------
-- the level range: the boxes, Alle (above the own level: the calculation at 60), Meine Stufe
---------------------------------------------------------------------------
f.lo:SetText("20")
f.lo:GetScript("OnEnterPressed")(f.lo)
assert(AmisiaDB.settings.bis.planLo == 20 and ids() == "pick,402", "from 20: " .. ids())
f.all:Click()
assert(f.all.on and f.hi:GetText() == "60" and ids() == "pick,401,402,406", "every level: " .. ids())
assert(rowOf(401).src.atlas == "Raid", "the raid's mark")
f.mine:Click()
assert(AmisiaDB.settings.bis.planLo == nil and ids() == "pick,402,406", "back to 1 to the own level")

---------------------------------------------------------------------------
-- the search over every item
---------------------------------------------------------------------------
f.search:SetText("teufel")
f.search:GetScript("OnEnterPressed")(f.search)
assert(ids() == "405,404" or ids() == "404,405", "the hits: " .. ids())
assert(has(f.title:GetText(), "2 Treffer") and not f.tabSuggest.on, f.title:GetText())
-- a hit's Alt-click is the own pick of its own slot
alt(f.list.rows[1])
assert(NS.BisPick(f.list.items[1].slotKey) == f.list.items[1].id, "the hit is the own pick of its slot")
NS.BisSetPick(f.list.items[1].slotKey, nil)
-- an item link or id: that item, a click makes it the own pick (the field "Item-Link oder ID")
f.search:SetText(LINKS[406])
f.search:GetScript("OnEnterPressed")(f.search)
assert(ids() == "406" and f.title:GetText() == "Item-Link oder ID", ids())
alt(f.list.rows[1])
assert(NS.BisPick("HEAD") == 406 and ids() == "pick,402,406", "taken; the box is free again: " .. ids())
NS.BisSetPick("HEAD", nil)
f.search:SetText(" 406 ")
f.search:GetScript("OnEnterPressed")(f.search)
assert(ids() == "406", "a number")
-- a link Shift-clicked while the box has the focus goes into it
f.search:SetFocus()
f.takeLink(LINKS[402])
assert(ids() == "402", "a shift-clicked link: " .. ids())
f.search:ClearFocus()
f.search:SetText("")
f.search:GetScript("OnEnterPressed")(f.search)
assert(ids() == "pick,402,406", "the search cleared: " .. ids())

---------------------------------------------------------------------------
-- a set mark: the sets of the category, a set's pieces, back
---------------------------------------------------------------------------
mark("dungeon").button:Click()
assert(mark("dungeon").entry.on and f.title:GetText() == "Dungeon-Sets" and ids() == "set1", ids())
assert(not f.tabSuggest.on and not f.tabWish.on, "neither tab while the sets show")
f.list.rows[1]:Click()
assert(ids() == "set1,402,403", "the set's pieces: " .. ids())
assert(has(plain(f.list.rows[1].sub:GetText()), "1 von 2 Teilen"), plain(f.list.rows[1].sub:GetText()))
alt(f.list.rows[3])
assert(NS.BisPick("CHEST") == 403, "a piece is the own pick of its slot")
NS.BisSetPick("CHEST", nil)
f.tabSuggest:Click()
assert(f.tabSuggest.on and not mark("dungeon").entry.on and ids() == "pick,402,406", "the tab Vorschläge leads back")

---------------------------------------------------------------------------
-- the lines of the photo: a drop "Stufe 58 · iLvl 60 · Stratholme - Baron" (the item level, F-409), crafted "Lederverarbeitung 300" with
-- the profession's icon, a quest reward with "!" and "Quest: <title>" without the level, nothing
-- worn: "neu"
---------------------------------------------------------------------------
assert(has(plain(rowOf(402).sub:GetText()), "Stufe 58 · iLvl 60 · Stratholme - Baron Totenschwur"), plain(rowOf(402).sub:GetText()))
d.slots.LEGS:Click()
assert(ids() == "pick,405", ids())
assert(has(plain(rowOf(405).sub:GetText()), "Stufe 53 · iLvl 60 · Lederverarbeitung 300"), plain(rowOf(405).sub:GetText()))
assert(rowOf(405).src.texture == NS.Prof.ICONS.leatherworking, "the profession's icon: " .. tostring(rowOf(405).src.texture))
assert(plain(rowOf(405).gain:GetText()) == "neu", "nothing worn: " .. plain(rowOf(405).gain:GetText()))
d.slots.FEET:Click()
assert(ids() == "pick,408", ids())
assert(has(rowOf(408).name:GetText(), "!") and plain(rowOf(408).sub:GetText()) == "BiS · iLvl 60 · Quest: Endlich frei", plain(rowOf(408).sub:GetText()))
-- F-348: a click on the quest's symbol opens the quest on the page Quests; without the module it says how
do
    local qrow = rowOf(408)
    local keepShow, keepMsg = NS.ShowQuest, NS.msg
    local shown, said
    NS.ShowQuest = function(qid) shown = qid end
    local qtip = tipOf(function() qrow.srcBtn:GetScript("OnEnter")(qrow.srcBtn) end)
    assert(has(qtip, "unter Quests öffnen"), "the quest symbol's tooltip: " .. qtip)
    qrow.srcBtn:Click()
    assert(shown == 5000, "the click opens quest 5000: " .. tostring(shown))
    NS.ShowQuest = nil
    NS.msg = function(t) said = t end
    qrow.srcBtn:Click()
    assert(said and has(said, "Modul Quests"), "without the module: how to turn it on: " .. tostring(said))
    NS.ShowQuest, NS.msg = keepShow, keepMsg
end
-- the menu "Optionen": the weapon plan, the gear page's source switches, the play style; its tooltip why
local otip = tipOf(function() f.optLink.scripts.OnEnter(f.optLink) end)
assert(has(otip, "Waffen:") and has(otip, "Warum diese Gewichte") and has(otip, "Spielstil"), otip)
f.optLink:Click()
local entries = {}
for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() then entries[#entries + 1] = plain(b.label:GetText()) end end
assert(table.concat(entries, "|"):find("Quests", 1, true), table.concat(entries, "|"))
for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() and plain(b.label:GetText()):find("Quests") then b:Click() break end end
assert(NS.BisOpts().sources.Q == false or not NS.BisOpts().sources.Q, "quests off")
assert(ids() == "pick,note", "no quest reward without quests: " .. ids())
f.optLink:Click()
for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() and plain(b.label:GetText()):find("Quests") then b:Click() break end end
assert(NS.BisOpts().sources.Q and ids() == "pick,408", "back on")
-- the weapon plan from the menu
f.optLink:Click()
for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() and plain(b.label:GetText()):find("Zweihand") then b:Click() break end end
assert(NS.BisOpts().plan == "2H", "the weapon plan: " .. tostring(NS.BisOpts().plan))
NS.BisSetPlan("auto")
d.slots.HEAD:Click()

---------------------------------------------------------------------------
-- the tab Ziele (the goals window's list, D-80): "N/17 Ziele" over its bar, the filters, the slots
-- by section; a click shows the slot's suggestions
---------------------------------------------------------------------------
f.tabGoals:Click()
assert(f.tabGoals.on and AmisiaDB.settings.bis.planTab == "goals" and f.prog:IsShown() and not f.lo:IsShown(), "the tab Ziele")
local p = NS.BisProgress()
assert(f.prog.text:GetText() == ("%d/17 Ziele"):format(p.done), f.prog.text:GetText())
assert(#f.prog.parts == 17, "17 parts")
assert(ids():find("^armor,HEAD,") and ids():find(",jewel,") and ids():find(",weapon,"), ids())
assert(has(plain(f.list.rows[1].sub:GetText()), "von 9 hast du"), plain(f.list.rows[1].sub:GetText()))
local function goalRow(key)
    for _, r in ipairs(f.list.rows) do if r:IsShown() and r.item and r.item.goal and r.item.key == key then return r end end
end
assert(has(plain(goalRow("HEAD").name:GetText()), "Helm der Pest") and has(plain(goalRow("HEAD").sub:GetText()), "Kopf"), "the head's target")
assert(goalRow("HEAD").sel:IsShown(), "the chosen slot lit")
-- the filters: Zu holen, Tasche, Ohne Verz.
assert(has(plain(f.ftodo.label:GetText()), "Zu holen " .. p.todo), plain(f.ftodo.label:GetText()))
f.ftodo:Click()
assert(AmisiaDB.settings.bis.planFilter == "todo" and f.ftodo.on and not ids():find("CHEST"), "the worn chest is not to get: " .. ids())
f.fall:Click()
assert(AmisiaDB.settings.bis.planFilter == nil and ids():find("CHEST"))
goalRow("CHEST"):Click()
assert(f.tabSuggest.on and AmisiaDB.settings.bis.planSlot == "CHEST" and ids() == "pick,403", "a slot's click: its suggestions " .. ids())
d.slots.HEAD:Click()

---------------------------------------------------------------------------
-- under the model: Ziele | Angelegt, the score with its tooltip
---------------------------------------------------------------------------
assert(f.showGoals.on and not f.showWorn.on and d.model.undressed, "the targets on the model")
f.showWorn:Click()
assert(AmisiaDB.settings.bis.planDoll == "worn" and f.showWorn.on and not d.model.undressed and d.slots.HEAD.item.link == LINKS[410], "what is worn")
f.showGoals:Click()
assert(not AmisiaDB.settings.bis.planDoll and d.slots.HEAD.item.id == 402, "the targets again")
-- Wunsch: per slot the wish of the highest priority, else what is worn; a worn wish green
assert(NS.WishAdd(401, 1) and NS.WishAdd(406, 3) and NS.WishAdd(405) and NS.WishAdd(403) and NS.WishAdd(402, 1))
f.showWish:Click()
assert(AmisiaDB.settings.bis.planDoll == "wish" and f.showWish.on and not f.showGoals.on and not f.showWorn.on, "the wishes")
-- beside it the wish list by source: Stratholme has two open wishes, the Kern and the leather recipe
-- one each (by name), the worn chest is already yours
assert(f.tabWish.on and ids() == "@Stratholme,406,402,@Geschmolzener Kern,401,@Lederverarbeitung,405,@Schon da,403", ids())
assert(has(plain(f.list.rows[1].sub:GetText()), "2 Wünsche"), plain(f.list.rows[1].sub:GetText()))
assert(has(plain(f.list.rows[7].sub:GetText()), "Lederverarbeitung"), plain(f.list.rows[7].sub:GetText()))
assert(d.slots.HEAD.item.id == 406 and d.slots.HEAD.item.wish, "the head's first wish by priority: " .. tostring(d.slots.HEAD.item.id))
assert(d.slots.LEGS.item.id == 405 and d.slots.CHEST.item.id == 403 and d.slots.WRIST.item.link == LINKS[407], "wishes, and what is worn where none is")
assert(d.slots.CHEST.dot.vis ~= false and d.model.undressed, "the worn wish marked, the model dressed in the wishes")
for _, id in ipairs({ 401, 402, 405, 406, 403 }) do NS.WishRemove(id) end
assert(d.slots.HEAD.item.link == LINKS[410], "no wish: what is worn")
-- an older saved planWorn is Angelegt
AmisiaDB.settings.bis.planDoll, AmisiaDB.settings.bis.planWorn = nil, true
NS.Refresh()
assert(f.showWorn.on and not f.showWish.on, "planWorn of before")
f.showGoals:Click()
assert(AmisiaDB.settings.bis.planDoll == nil and AmisiaDB.settings.bis.planWorn == nil and f.showGoals.on, "the targets again")
assert(has(plain(f.score.text:GetText()), "Wertung "), plain(f.score.text:GetText()))
local stip = tipOf(function() f.score.scripts.OnEnter(f.score) end)
assert(has(stip, "jetzt ") and has(stip, "Bestes auf Stufe 58") and has(stip, "Wertänderungen"), stip)

---------------------------------------------------------------------------
-- every way to the goals window opens the planner
---------------------------------------------------------------------------
assert(NS.ShowGoalsFrame == nil and NS.ToggleGoalsFrame == nil and _G.AmisiaGoalsFrame == nil, "no goals window any more")
NS.ShowPage("gear")
NS.Dispatch("bis gross")
assert(NS.CurrentPage() == "planner" and f.tabGoals.on, "/amisia bis gross")
NS.ShowGear("goals")
NS.PageFrame("gear").goals.big:Click()
assert(NS.CurrentPage() == "planner" and f.tabGoals.on, "the gear page's button")
assert(AmisiaDB.settings.goalWindow == nil and NS.SettingItem("ui.goalScale") == nil, "the window's settings are gone")
-- an older file: the migration drops the window's place, choices and scale (step 3)
AmisiaDB.settings.goalWindow = { point = "CENTER", mode = "worn" }
AmisiaDB.settings.ui = AmisiaDB.settings.ui or {}
AmisiaDB.settings.ui.goalScale = 120
NS.MIGRATIONS[3](AmisiaDB)
assert(AmisiaDB.settings.goalWindow == nil and AmisiaDB.settings.ui.goalScale == nil, "migrated quietly")
f.tabSuggest:Click()

---------------------------------------------------------------------------
-- Zurücksetzen asks first
---------------------------------------------------------------------------
NS.BisSetPick("HEAD", 406)
NS.BisSetPick("CHEST", 403)
f.tpl:Click()
local last
for _, b in ipairs(AmisiaMenu.buttons) do if b:IsShown() then last = b end end
last:Click()
local ask = _G.AmisiaConfirmFrame
assert(ask and ask:IsShown() and NS.BisPick("HEAD") == 406, "a question first")
ask.ok:Click()
assert(NS.BisPick("HEAD") == nil and NS.BisPick("CHEST") == nil, "every own pick of the spec gone")

---------------------------------------------------------------------------
-- the warning: an own pick the character cannot use
---------------------------------------------------------------------------
NS.BisChar().pick = { dps = { HEAD = 404 } }   -- gloves in the head slot: kept, not used
NS.Fire("BIS_CHANGED", "pick")
assert(f.warn:IsShown(), "the warning while an own pick is not used")
assert(has(tipOf(function() f.warn.scripts.OnEnter(f.warn) end), "Kopf: Das kann dein Charakter nicht tragen."), "it names the slot")
NS.BisChar().pick = nil
NS.Fire("BIS_CHANGED", "pick")
assert(not f.warn:IsShown(), "gone again")

---------------------------------------------------------------------------
-- the page: 602 x 478, the head row at the top, nothing past the right edge
---------------------------------------------------------------------------
assert(f.bands[1]:GetHeight() == NS.Theme.LAYOUT.ROW_H and f.headLeft:GetWidth() == LW)
-- the window dragged wider (D-71): the panel, the doll and the list follow
NS.Theme.PAGE_W_NOW = 1000
NS.W.FitWidths()
local wide = math.floor(1000 * PL.LEFT_RATIO)
assert(wide > LW)
assert(f.panel:GetWidth() == wide and d.dollW == wide - 2 * PL.PAD and d.slots.HANDS.points.TOPLEFT.x == d.dollW - P.SLOT, "wider")
assert(f.list.points.TOPLEFT.x == wide + PL.GAP and f.list:GetWidth() == 1000 - wide - PL.GAP - NS.Theme.SCROLL_ROOM, "the list follows")
NS.Theme.PAGE_W_NOW = NS.Theme.PAGE_W
NS.W.FitWidths()
assert(f.panel:GetWidth() == LW)
assert(PL.DOLL_Y + P.MODEL_H + P.WEAPON_GAP + P.SLOT + PL.SWITCH_GAP + NS.Theme.CHIP_H <= NS.Theme.PAGE_H - PL.PAD - NS.Theme.BUTTON_H,
    "doll and switch above Vorlagen")
-- NS.ShowPlanner opens a view
NS.ShowPlanner("wish")
assert(NS.CurrentPage() == "planner" and f.tabWish.on)
NS.ShowPlanner("sets", "craft")
assert(f.title:GetText() == "Handwerks-Sets" and ids() == "set2", ids())
NS.ShowPlanner("suggest", nil, "CHEST")
assert(f.title:GetText() == "Brust" and ids() == "pick,403")
NS.ShowPlanner("goals")
assert(f.tabGoals.on)

---------------------------------------------------------------------------
-- epic world drops (D-59 Nachtrag 2026-11-20, setting bis.epicWorld): in the suggestions, marked
-- "Weltdrop", ranked as if 10 % weaker (their gain the real one); never a target
---------------------------------------------------------------------------
NS.GEAR.S[5] = { "W", nil, 50, 60, 1429 }
gear(421, "Armschiene des Kerns", "WRIST", 40, 58, { 1 })   -- 80
gear(420, "Weltarmschiene", "WRIST", 42, 57, { 5 })         -- an epic world drop: 84, ranked as 75.6
gear(422, "Grobe Armschiene", "WRIST", 30, 58, { 2 })       -- 60: more than 10 % below it
gear(423, "Blaue Weltarmschiene", "WRIST", 45, 57, { 5 }, 3)   -- a blue world drop: only with the switch Welt
gear(425, "Gürtel des Kerns", "WAIST", 40, 58, { 1 })       -- 80
gear(424, "Weltgürtel", "WAIST", 60, 57, { 5 })             -- 120, ranked as 108: first, still no target
Gear._reset()
NS.Fire("BIS_CHANGED")
assert(NS.Get("bis.epicWorld") == true and NS.BisOpts().worldEpic and not NS.BisOpts().sources.W,
    "on by default, with the switch Welt off")
assert(Gear.WORLD_EPIC_FACTOR == 0.9)
local wr = NS.BisRanking("WRIST", 10)
local wids = {}
for i, e in ipairs(wr) do wids[i] = e.id .. (e.world and "w" or "") end
assert(table.concat(wids, ",") == "421,420w,422,407", "below the item less than 10 % worse, above the one more: " .. table.concat(wids, ","))
assert(wr[2].score == 84 and math.abs(wr[2].gain - (84 - (wr[2].mine or 0))) < 1e-6, "its score and gain stay the real ones: " .. tostring(wr[2].score) .. " " .. tostring(wr[2].gain) .. " " .. tostring(wr[2].mine))
local tr = NS.BisTargets()
assert(tr.WRIST[1].id == 421 and tr.WAIST[1].id == 425, "the targets stay items you get on purpose")
for _, sl in ipairs(Gear.SLOTS) do
    for _, e in ipairs(tr[sl.key]) do assert(e.id ~= 420 and e.id ~= 424, "no world drop among the targets") end
end
assert(NS.BisRanking("WAIST", 10)[1].id == 424, "clearly better: first among the suggestions")
-- the page: the tag after the name, the tooltip line
NS.ShowPlanner("suggest", nil, "WRIST")
assert(ids() == "pick,421,420,422,407", "the wrist's suggestions: " .. ids())
assert(has(plain(rowOf(420).name:GetText()), "Weltarmschiene  Weltdrop"), plain(rowOf(420).name:GetText()))
assert(not has(plain(rowOf(421).name:GetText()), "Weltdrop"), "only the world drop is marked")
local wtip = tipOf(function() rowOf(420).scripts.OnEnter(rowOf(420)) end)
assert(has(wtip, "Epischer Weltdrop: fällt irgendwo zufällig, nicht gezielt zu farmen."), wtip)
-- "BiS" never on a world drop (F-252): the waist's first suggestion is one, "BiS" goes to the second
NS.ShowPlanner("suggest", nil, "WAIST")
assert(not has(plain(rowOf(424).sub:GetText()), "BiS") and plain(rowOf(425).sub:GetText()):find("^BiS"),
    plain(rowOf(424).sub:GetText()) .. " / " .. plain(rowOf(425).sub:GetText()))
NS.ShowPlanner("suggest", nil, "WRIST")
-- above the own level the same (ns.BisFor)
f.all:Click()
assert(ids() == "pick,421,420,422,407", "on 1 to 60: " .. ids())
assert(has(plain(rowOf(420).name:GetText()), "Weltdrop"), "marked there too")
f.mine:Click()
-- a hand-picked world drop is the own choice, as before
assert(NS.BisSetPick("WRIST", 420), "a world drop as the own pick")
assert(NS.BisTargets().WRIST[1].id == 420 and NS.BisTargets().WRIST[1].own, "the own choice is the target")
NS.BisSetPick("WRIST", nil)
-- off: from the menu "Optionen"
f.optLink:Click()
local found
for _, b in ipairs(AmisiaMenu.buttons) do
    if b:IsShown() and plain(b.label:GetText()):find("Epische Weltdrops vorschlagen", 1, true) then found = b end
end
assert(found and has(found.label:GetText(), "ReadyCheck-Ready"), "the menu's entry, checked")
found:Click()
assert(NS.Get("bis.epicWorld") == false and not NS.BisOpts().worldEpic, "switched off")
assert(ids() == "pick,421,422,407", "off: no world drop: " .. ids())
assert(NS.BisTargets().WRIST[1].id == 421, "the target the same")
NS.Set("bis.epicWorld", true)
NS.Refresh()
assert(ids() == "pick,421,420,422,407", "on again: " .. ids())
-- the merge never puts a world drop ahead of a BiS pick or an own pick
local merged = Gear.MergeWorld({ { 1, 50, pick = {} }, { 2, 40 } }, { { 9, 100, world = true } })
assert(merged[1][1] == 1 and merged[2][1] == 9 and merged[3][1] == 2, "behind the pick")
print("gear planner ok")
