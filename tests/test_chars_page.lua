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
assert(table.concat(keys, ",") == "Übersicht,Gegenstände,IDs & Abklingzeiten,Accounts", table.concat(keys, ","))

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
assert(plain(v.money:GetText()) == "Gold gesamt: 2.626 10 43", plain(v.money:GetText()))
local vx, pala, klinge, lager = row("Vulo Vultrox"), row("Vulo Pala"), row("Vulo Klinge"), row("Vulo Lager")
assert(plain(vx.name:GetText()):match("Vulo Vultrox$") and plain(vx.sub:GetText()):find("Eisenschmiede", 1, true))
assert(plain(vx.level:GetText()) == "60" and plain(vx.rest:GetText()) == "-" and vx.il:GetText() == "62" and plain(vx.gold:GetText()) == "1.873")
assert(vx.dur:GetText():find(T.RED, 1, true) and not pala.dur:GetText():find(T.RED, 1, true), "red below 30 %")
assert(plain(pala.level:GetText()) == "52 (41 %)" and plain(pala.rest:GetText()):find("etwa ", 1, true))
assert(vx.profs[1]:IsShown() and vx.profs[1].rank:GetText() == "290" and vx.profs[2].rank:GetText() == "300", "the primary professions by name")
for _, k in ipairs({ "rest", "gold", "free", "dur" }) do assert(plain(klinge[k]:GetText()) == "-", "unknown: " .. k) end
assert(plain(klinge.level:GetText()) == "37" and klinge.il:GetText() == "34", "what the core knows")
assert(tooltip(function() klinge:GetScript("OnEnter")(klinge) end):find("Einmal einloggen, dann kennt Amisia es.", 1, true))
-- marks: a raid ID; mail that expires
assert(vx.marks[1]:IsShown() and not vx.marks[2]:IsShown() and vx.marks[1].texture == T.CHARS.MARKS.lock.file)
assert(lager.marks[1]:IsShown() and lager.marks[1].texture == T.CHARS.MARKS.mail.file)
local tip = tooltip(function() lager:GetScript("OnEnter")(lager) end)
assert(tip:find("Post läuft ab: 2 Briefe, der erste in ", 1, true) and tip:find("Freie Taschenplätze: 0 von 80", 1, true), tip)
tip = tooltip(function() v.money:GetScript("OnEnter")(v.money) end)
assert(tip:find("Zephras: 7 33", 1, true), "the gold per realm: " .. tip)

-- the heads sort, the pinned one stays first; a second click turns the order round
v.heads.gold:Click()
assert(names():find("^Vulo Vultrox,Vulo Frost,Vulo Lager,Vulo Pala,"), names())
v.heads.gold:Click()
assert(names():find("^Vulo Vultrox,Vulo Klinge,Vulo Kraut,"), names())
v.heads.name:Click()
assert(names():find("^Vulo Vultrox,Vulo Frost,Vulo Klinge,Vulo Kraut,Vulo Lager,"), names())
v.heads.last:Click()
assert(names():find("^Vulo Vultrox,Vuloo,Vulo Lager,"), names())
local before = names()
v.heads.marks:Click()
assert(names() == before, "the marks do not sort")
v.heads.level:Click()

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
local facts = {}
for _, l in ipairs(d.lines) do if l.label:GetText() ~= "" then facts[plain(l.label:GetText())] = plain(l.value:GetText()) end end
assert(facts.Stufe == "60 Krieger" and facts.Gasthaus == "ja, oder Hauptstadt" and facts.Haltbarkeit == "61 %, niedrigste 24 %" and facts.Ort == "Eisenschmiede")
assert(facts["Taschen frei"] == "2 von 80" and facts.Bank:find("gelesen", 1, true) and not facts.Ausgeruht, "no rest at 60")
local text = plain(d.text.fs:GetText())
assert(text:find("Schmiedekunst 300/300", 1, true) and text:find("Hyjalgipfel 4/10, Reset", 1, true) and text:find("Erste Hilfe 225/225", 1, true), text)
assert(d.worn[1]:IsShown() and d.worn[1].itemID == 17182 and not d.worn[8]:IsShown())
d.back:Click()
assert(v:IsShown() and not d:IsShown())
row("Vulo Lager"):Click()
text = plain(d.text.fs:GetText())
assert(text:find("Runenstoff x60, Erheblicher Manatrank x20", 1, true) and text:find("und weitere im Briefkasten", 1, true), text)
NS.ShowTab("characters")
assert(v:IsShown(), "a click on the tab shows the list again")
row("Vulo Klinge"):Click()
text = plain(d.text.fs:GetText())
assert(text:find("noch nicht bekannt", 1, true) and text:find("Briefkasten noch nie geöffnet", 1, true) and not d.items:IsShown(), text)

-- from the details to the items of a character
row = nil
NS.ShowCharacter("Vulo Lager")
d.items:Click()
assert(NS.CurrentPage() == "charitems")
local p = assert(NS.PageFrame("charitems"))
assert(#p.list.items > 5 and p.counts:IsShown())
for _, e in ipairs(p.list.items) do assert(#e.owners == 1 and e.owners[1].row.name == "Vulo Lager") end
p.places.mail:Click()
assert(#p.list.items == 3, "its mail: " .. #p.list.items)
p.places.all:Click()
-- typing searches at once, over everyone
NS.ShowCharItems()
p.search:SetText("runen")
p.search:GetScript("OnTextChanged")(p.search, true)
-- (the second one: the guild bank's cloth of the scene)
assert(#p.list.items == 2 and p.list.rows[1].n:GetText() == "823", p.list.rows[1].n:GetText())
assert(plain(p.list.rows[1].who:GetText()):find("^Vulo Lager 660 %(Taschen 200, Bank 400, Post 60%), Vulo Stoffe 100 %(Bank%)"), plain(p.list.rows[1].who:GetText()))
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
for _, page in ipairs({ "characters", "charitems", "charlocks" }) do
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
