-- The pages of the module Charaktere (F-292, F-293, D-219) with the scene's eight characters: the tab and its three
-- pages, the list (order, sort heads, pin, "-", the red durability, marks), the tooltip, the details and the way back,
-- hide, show again and forget with the question, the items page (search, character, place), IDs and cooldowns, the
-- card, the command, the settings.
local S = dofile(ADDON_DIR .. "/../tests/ui_scene.lua")
S.setup()
S.characters()
local C, T = NS.Chars, NS.Theme
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
-- the lines the game tooltip gets while fn runs
local function tooltip(fn)
    local out = {}
    local a, d = GameTooltip.AddLine, GameTooltip.AddDoubleLine
    GameTooltip.AddLine = function(_, s) out[#out + 1] = plain(s) end
    GameTooltip.AddDoubleLine = function(_, x, y) out[#out + 1] = plain(x) .. ": " .. plain(y) end
    fn()
    GameTooltip.AddLine, GameTooltip.AddDoubleLine = a, d
    return table.concat(out, "\n")
end

-- the tab
NS.ShowTab("characters")
assert(NS.CurrentPage() == "characters", "the tab opens its first page")
local keys = {}
for _, e in ipairs(AmisiaFrame.navOrder) do if e.entry.kind == "page" then keys[#keys + 1] = e.entry.label end end
assert(table.concat(keys, ",") == "Übersicht,Gegenstände,IDs & Abklingzeiten,Ruf & Währungen,Accounts", table.concat(keys, ","))

local f = assert(NS.PageFrame("characters"))
local v = f.main
local function names()
    local out = {}
    for i, r in ipairs(v.list.items) do out[i] = r.name end
    return table.concat(out, ",")
end
local function row(name)
    for i, r in ipairs(v.list.rows) do if r.item and r:IsShown() and r.item.name == name then return r, i end end
end
assert(names() == "Vulo Vultrox,Vulo Frost,Vulo Pala,Vulo Klinge,Vuloo,Vulo Stoffe,Vulo Kraut,Vulo Lager", names())
assert(plain(v.money:GetText()) == "2.626", plain(v.money:GetText()))
-- the cells of a row in the view that shows
local function cells(r) return r.views[AmisiaDB.settings.window.chars.view or "main"] end
local vx, pala, klinge, lager = row("Vulo Vultrox"), row("Vulo Pala"), row("Vulo Klinge"), row("Vulo Lager")
assert(plain(vx.name:GetText()):match("Vulo Vultrox$") and plain(vx.sub:GetText()) == "gestern", plain(vx.sub:GetText()))
local c = cells(vx)
assert(plain(c.level:GetText()) == "60" and plain(c.rest:GetText()) == "-" and c.il:GetText() == "62" and plain(c.gold:GetText()) == "1.873")
assert(plain(cells(pala).level:GetText()) == "52 (41 %)" and plain(cells(pala).rest:GetText()):find("etwa ", 1, true))
for _, k in ipairs({ "rest", "gold" }) do assert(plain(cells(klinge)[k]:GetText()) == "-", "unknown: " .. k) end
assert(plain(cells(klinge).level:GetText()) == "37" and cells(klinge).il:GetText() == "34", "what the core knows")
assert(tooltip(function() klinge:GetScript("OnEnter")(klinge) end):find("Einmal einloggen, dann kennt Amisia es.", 1, true))
-- marks: a raid ID; mail that expires
local mv, ml = cells(vx).marks, cells(lager).marks
assert(mv[1]:IsShown() and not mv[2]:IsShown() and mv[1].texture == T.CHARS.MARKS.lock.file)
assert(ml[1]:IsShown() and ml[1].texture == T.CHARS.MARKS.mail.file)
-- the pictures over the list: one view at a time, made when it first shows (F-398)
assert(v.tabs.buttons.main.on and v.tabs.name:GetText() == "Überblick" and vx.views.bags == nil)
v.tabs.buttons.bags:Click()
assert(v.tabs.name:GetText() == "Taschen & Post" and v.tabs.buttons.bags.on and not v.tabs.buttons.main.on)
assert(not vx.views.main:IsShown() and vx.views.bags:IsShown() and v.heads.bags:IsShown() and not v.heads.main:IsShown())
c = cells(vx)
assert(plain(c.free:GetText()) == "2 von 80" and plain(c.bank:GetText()) == "41 von 96" and plain(c.mail:GetText()) == "keine", plain(c.bank:GetText()))
assert(c.dur:GetText():find(T.RED, 1, true) and not cells(pala).dur:GetText():find(T.RED, 1, true), "red below 30 %")
assert(plain(cells(lager).mail:GetText()):find("^3 Briefe, in ") and cells(lager).mail:GetText():find(T.RED, 1, true), plain(cells(lager).mail:GetText()))
assert(plain(c.ah:GetText()) == "2" and c.ah:GetText():find(T.ORANGE, 1, true), "one ended since the mailbox was open: " .. c.ah:GetText())
assert(plain(cells(row("Vulo Frost")).ah:GetText()) == "0")
for _, k in ipairs({ "free", "bank", "dur", "mail", "ah" }) do assert(plain(cells(klinge)[k]:GetText()) == "-", "unknown: " .. k) end
v.heads.bags.cells.bank:Click()
assert(names():find("^Vulo Vultrox,Vulo Lager,"), "by the free places of the bank: " .. names())
v.heads.bags.cells.mail:Click()
assert(AmisiaDB.settings.window.chars.sort == "bank", "the mail does not sort")
v.tabs.buttons.profs:Click()
vx = row("Vulo Vultrox")
c = cells(vx)
assert(c.prof1.rank:GetText() == "290" and plain(c.prof2.rank:GetText()) == "300" and c.prof2.rank:GetText():find(T.GREEN, 1, true), "the primary professions by name")
assert(c.cooking:IsShown() and plain(c.cooking.rank:GetText()) == "150" and plain(c.firstaid.rank:GetText()) == "225" and not c.fishing:IsShown())
v.tabs.buttons.place:Click()
assert(plain(cells(vx).zone:GetText()) == "Eisenschmiede" and plain(cells(vx).home:GetText()) == "Eisenschmiede" and plain(cells(klinge).home:GetText()) == "-")
v.heads.place.cells.last:Click()
assert(names():find("^Vulo Vultrox,Vuloo,Vulo Lager,"), names())
v.tabs.buttons.main:Click()
AmisiaDB.settings.window.chars.sort = nil
NS.Refresh()
vx, pala, klinge, lager = row("Vulo Vultrox"), row("Vulo Pala"), row("Vulo Klinge"), row("Vulo Lager")
local tip = tooltip(function() lager:GetScript("OnEnter")(lager) end)
assert(tip:find("Post läuft ab: 2 Briefe, der erste in ", 1, true) and tip:find("Freie Taschenplätze: 0 von 80", 1, true), tip)
tip = tooltip(function() v.money:GetScript("OnEnter")(v.money) end)
assert(tip:find("Zephras: 7 33", 1, true), "the gold per realm: " .. tip)

-- the heads sort, the pinned one stays first; a second click turns the order round
v.heads.main.cells.gold:Click()
assert(names():find("^Vulo Vultrox,Vulo Frost,Vulo Lager,Vulo Pala,"), names())
v.heads.main.cells.gold:Click()
assert(names():find("^Vulo Vultrox,Vulo Klinge,Vulo Kraut,"), names())
v.heads.main.cells.name:Click()
assert(names():find("^Vulo Vultrox,Vulo Frost,Vulo Klinge,Vulo Kraut,Vulo Lager,"), names())
local before = names()
v.heads.main.cells.marks:Click()
assert(names() == before, "the marks do not sort")
v.heads.main.cells.level:Click()

-- the menu: pin, hide, forget; the played one cannot be forgotten
local function entry(name, text)
    for _, e in ipairs(C.Menu(C.Find(name))) do if e[1] == text then return e end end
end
assert(entry("Vulo Vultrox", "Nicht mehr oben anheften") and entry("Vulo Frost", "Als Hauptcharakter oben anheften"))
entry("Vulo Lager", "Als Hauptcharakter oben anheften")[2]()
assert(names():find("^Vulo Lager,Vulo Frost,Vulo Vultrox,"), names())
entry("Vulo Vultrox", "Als Hauptcharakter oben anheften")[2]()
assert(entry("Vuloo", "Vergessen ...") == nil and entry("Vulo Kraut", "Vergessen ..."))
assert(not v.hiddenChip:IsShown(), "nobody is hidden")
entry("Vulo Kraut", "Ausblenden")[2]()
assert(not names():find("Vulo Kraut", 1, true) and v.hiddenChip:IsShown() and v.hiddenChip.label:GetText() == "Ausgeblendete zeigen (1)")
v.hiddenChip:Click()
assert(names():find("Vulo Kraut", 1, true) and row("Vulo Kraut"):GetAlpha() < 1, "shown pale")
entry("Vulo Kraut", "Wieder einblenden")[2]()
assert(not v.hiddenChip:IsShown())
entry("Vulo Kraut", "Vergessen ...")[2]()
local Q = AmisiaConfirmFrame
assert(Q:IsShown() and Q.text:GetText():find("Vulo Kraut aus der Liste löschen?", 1, true) and C.Find("Vulo Kraut"), "asks first")
Q.cancel:Click()
assert(C.Find("Vulo Kraut"), "Abbrechen changes nothing")
entry("Vulo Kraut", "Vergessen ...")[2]()
Q.ok:Click()
assert(not C.Find("Vulo Kraut") and not names():find("Vulo Kraut", 1, true))

-- the details: a click on a row, the way back
row("Vulo Vultrox"):Click()
local d = f.detail
assert(d:IsShown() and not v:IsShown() and C.Chosen() == "Vulo Vultrox")
local function facts()
    local out = {}
    for _, t in ipairs(d.info.tiles) do if t:IsShown() then out[plain(t.label:GetText())] = plain(t.value:GetText()) end end
    return out
end
-- the lines of the part that shows, as one text
local function lines()
    local out = {}
    for _, r in ipairs(d.lines.rows) do
        if r.item and r:IsShown() then out[#out + 1] = plain(r.text:GetText()) .. "/" .. plain(r.sub:GetText()) .. "/" .. plain(r.right:GetText()) end
    end
    return table.concat(out, "\n")
end
local x = facts()
assert(x.Stufe == "60 Krieger" and x.Haltbarkeit == "24 %" and x.Ort == "Eisenschmiede" and x.Ruhestein == "Eisenschmiede")
assert(x["Taschen frei"] == "2 von 80" and x["Bank frei"] == "41 von 96" and not x.Ausgeruht and not x.Account, "no rest at 60")
assert(d.info.worn[1]:IsShown() and d.info.worn[1].itemID == 17182 and not d.info.worn[8]:IsShown() and not d.lines:IsShown())
local dt = tooltip(function() for _, t in ipairs(d.info.tiles) do if t.fact and t.fact[1] == "dur" then t:GetScript("OnEnter")(t) end end end)
assert(dt:find("61 % im Schnitt, niedrigste 24 %", 1, true), dt)
d.tabs.buttons.profs:Click()
assert(d.lines:IsShown() and not d.info:IsShown() and lines():find("Schmiedekunst//300/300", 1, true) and lines():find("Erste Hilfe//225/225", 1, true), lines())
d.tabs.buttons.mail:Click()
assert(lines():find("^Auktionen %(2%)//\nArkankristall x4/18/in 2 Std%.") and lines():find("Traumblatt x20/4 40/zu Ende", 1, true), lines())
d.tabs.buttons.ids:Click()
assert(lines():find("Hyjalgipfel/frei ab ", 1, true) and lines():find("/4/10", 1, true), lines())
d.back:Click()
assert(v:IsShown() and not d:IsShown())
row("Vulo Lager"):Click()
assert(d.tabs.buttons.ids.on and d.empty:IsShown() and d.empty.title:GetText() == "Noch nicht bekannt", "the part stays chosen from character to character")
d.tabs.buttons.mail:Click()
assert(lines():find("Runenstoff x60, Erheblicher Manatrank x20/", 1, true) and lines():find("und weitere im Briefkasten", 1, true), lines())
-- bags and bank as pictures, a click opens the item's menu
d.tabs.buttons.items:Click()
assert(d.grid:IsShown() and not d.lines:IsShown() and d.items:IsShown() and plain(d.grid.rows[1].head:GetText()) == "Taschen (4)")
local b = d.grid.rows[2].buttons
assert(b[1].itemID == 12360 and b[1].count:GetText() == "11" and b[4]:IsShown() and not (b[5] and b[5]:IsShown()), tostring(b[1].itemID))
b[1]:Click()
assert(AmisiaMenu:IsShown())
AmisiaMenu:Hide()
d.tabs.buttons.info:Click()
assert(facts().Ausgeruht == "150 %")
NS.ShowCharacter("Vulo Pala")
local rest = tooltip(function() for _, t in ipairs(d.info.tiles) do if t.fact and t.fact[1] == "rest" then t:GetScript("OnEnter")(t) end end end)
assert(rest:find("voll ausgeruht", 1, true) or rest:find("voll etwa in ", 1, true), rest)
NS.ShowTab("characters")
assert(v:IsShown(), "a click on the tab shows the list again")
row("Vulo Klinge"):Click()
assert(d.info.unknown:GetText():find("Einmal einloggen", 1, true) and not d.items:IsShown() and not d.info.worn[1]:IsShown())
d.tabs.buttons.mail:Click()
assert(d.empty:IsShown() and d.empty.title:GetText() == "Briefkasten noch nie geöffnet")
d.tabs.buttons.items:Click()
assert(d.empty:IsShown() and not d.grid:IsShown() and not d.items:IsShown())

-- from the details to the items of a character
row = nil
NS.ShowCharacter("Vulo Lager")
d.items:Click()
AmisiaDB.settings.window.chars.tab = nil
assert(NS.CurrentPage() == "charitems")
local p = assert(NS.PageFrame("charitems"))
-- (without a search text the items stand as icons, F-414: p.items is what is shown)
assert(p.icons:IsShown() and not p.list:IsShown() and #p.items > 5 and p.counts:IsShown())
for _, e in ipairs(p.items) do assert(#e.owners == 1 and e.owners[1].row.name == "Vulo Lager") end
p.places.mail:Click()
assert(#p.items == 3, "its mail: " .. #p.items)
p.places.all:Click()
-- typing searches at once, over everyone
NS.ShowCharItems()
p.search:SetText("runen")
p.search:GetScript("OnTextChanged")(p.search, true)
-- (the second one: the guild bank's cloth of the scene)
assert(#p.list.items == 2 and p.list.rows[1].n:GetText() == "823", p.list.rows[1].n:GetText())
assert(plain(p.list.rows[1].who:GetText()):find("^Vulo Lager 660, Vulo Stoffe 100"), plain(p.list.rows[1].who:GetText()))
-- quality and slot (F-398); a jump to the page starts without them
p.quality.onPick(4)
assert(#p.list.items == 0 and p.quality:GetValue() == 4)
p.quality.onPick("all")
p.slot.onPick("TRINKET")
assert(AmisiaDB.settings.window.chars.slot == "TRINKET" and #p.list.items == 0)
NS.ShowCharItems("runen")
assert(#p.list.items == 2 and p.slot:GetValue() == "all")
-- a click opens the item's menu, Shift the link
p.list.rows[1]:Click()
assert(AmisiaMenu and AmisiaMenu:IsShown(), "the menu")
AmisiaMenu:Hide()
p.search:SetText("gibtesnicht")
p.search:GetScript("OnTextChanged")(p.search, true)
assert(p.empty:IsShown() and #p.list.items == 0)
NS.ShowCharItems("", "Vulo Pala")
p.places.bank:Click()
assert(p.empty:IsShown() and p.empty.title:GetText() == "Bank noch nie geöffnet", p.empty.title:GetText())

-- IDs and cooldowns
NS.ShowPage("charlocks")
local q = assert(NS.PageFrame("charlocks"))
assert(plain(q.heads.c1.label:GetText()) == "Vulo Vultrox" and plain(q.heads.c2.label:GetText()) == "Vulo Frost" and not q.heads.c3:IsShown())
local inst = {}
for _, r in ipairs(q.locks.rows) do if r.item and r:IsShown() then inst[r.item.name] = r end end
assert(plain(inst["Hyjalgipfel"].cells[1].top:GetText()) == "4/10" and inst["Hyjalgipfel"].cells[1].sub:GetText() ~= "")
assert(plain(inst["Hyjalgipfel"].cells[2].top:GetText()) == "frei")
assert(#q.cds.list.items == 2 and q.cds.list.items[1].row.name == "Vulo Frost", "the ready one first")
assert(plain(q.cds.list.rows[2].when:GetText()):find("in 14 Std", 1, true), plain(q.cds.list.rows[2].when:GetText()))
assert(not q.next:IsShown(), "two characters fit")
q.heads.c2:Click()
assert(NS.CurrentPage() == "characters" and C.Chosen() == "Vulo Frost", "a head opens the character")
-- more characters than columns: the arrows turn
for i = 1, 9 do
    AmisiaDB.raidcheck.own["Raid " .. string.char(64 + i)] = { at = time(), c = "MAGE", l = 60, ids = {} }
end
NS.Fire("RAIDIDS")
NS.ShowPage("charlocks")
assert(q.next:IsShown() and q.next:IsEnabled() and not q.prev:IsEnabled(), "the next ones")
local first = plain(q.heads.c1.label:GetText())
q.next:Click()
assert(plain(q.heads.c1.label:GetText()) ~= first and q.prev:IsEnabled() and q.range:GetText():find("von 11 Charakteren", 1, true), q.range:GetText())
q.prev:Click()
assert(plain(q.heads.c1.label:GetText()) == first)

-- the card
NS.ShowPage("overview")
local card
for _, c in ipairs(NS.PageFrame("overview").cards) do if c:IsShown() and c.title:GetText() == "Charaktere" then card = c end end
assert(card and plain(card.line2:GetText()):find("2 Briefe laufen bald ab · Abklingzeit bereit: Vulo Frost", 1, true), card and plain(card.line2:GetText()))
card.button:Click()
assert(NS.CurrentPage() == "characters" and v:IsShown())
NS.Set("chars.card", false)
NS.ShowPage("overview")
for _, c in ipairs(NS.PageFrame("overview").cards) do assert(not c:IsShown() or c.title:GetText() ~= "Charaktere", "switched off") end

-- the command, with and without an item, also a link
NS.Dispatch("charaktere")
assert(NS.CurrentPage() == "characters")
NS.Dispatch("characters runen")
assert(NS.CurrentPage() == "charitems" and p.search:GetText() == "runen" and #p.list.items == 2)
NS.Dispatch("charaktere " .. STUB.link(12360, "Arkanitbarren", 2))
assert(p.search:GetText() == "Arkanitbarren" and #p.list.items == 1)

-- the settings, from the gear of each page; the menu of the minimap lists the tab
for _, page in ipairs({ "characters", "charitems", "charlocks", "charrep" }) do
    assert(NS.SettingsSectionsOf(page)[1].key == "chars", page)
end
local found
for _, e in ipairs(NS.MinimapMenuEntries()) do found = found or e[1] == "Charaktere ..." end
assert(found, "the minimap menu")

-- nobody at all: an explanation instead of an empty table
AmisiaDB.chars, AmisiaDB.account.chars, AmisiaDB.raidcheck.own, AmisiaDB.prof.cd = nil, {}, {}, {}
NS.Fire("RAIDIDS"); NS.Fire("PROF_COOLDOWNS"); NS.CharsLoaded(AmisiaDB)
STUB.tick(1)
NS.Fire("GUILD_CHARS")
C._idsRev = C._idsRev + 1
NS.ShowCharacter()
assert(#v.list.items == 0 and v.empty:IsShown())
NS.ShowPage("charlocks")
assert(q.noLocks:IsShown() and q.cds.none:IsShown() and not q.locks:IsShown())
print("chars page ok")
