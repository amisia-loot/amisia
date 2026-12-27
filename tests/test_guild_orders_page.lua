-- The tab Aufträge and the window "Auftrag stellen" (F-231, UI/Pages/Professions.lua): /amisia auftraege opens the
-- tab after Herstellliste; "Meine Aufträge" with "Zurückziehen" (and "Erhalten" when done), "Für mich herstellbar"
-- with "Annehmen" (grey while the requester is offline, "Angefragt" after the click), "Alle offenen"; the recipe's
-- guild box has "Auftrag stellen", whose window places the order with count, material and note; off: a note only.
local GO = NS.GuildOrders
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
STUB.player = "Vulo Sturmwind"
STUB.instance = { name = "Durotar", type = "none", id = 0 }
STUB.officer = false
STUB.guild = { { name = "Vulo Sturmwind", rank = 5, online = true }, { name = "Anna Amboss", rank = 3, online = true, class = "MAGE" },
    { name = "Bob Hammer", rank = 3, online = true }, { name = "Cleo Kessel", rank = 3, online = false } }
STUB.fire("GUILD_ROSTER_UPDATE")
local D = NS.DropsToday()
AmisiaDB.prof = { chars = { ["Vulo Sturmwind"] = { [171] = { rank = 300, max = 300, day = D, known = { [2330] = true } } } } }
local function recv(sender, ...)
    STUB.tick(4)
    STUB.fire("CHAT_MSG_ADDON", "Amisia", "1OA\t" .. table.concat({ ... }, "\t"), "GUILD", sender, "", 0, 0, "", 0)
    STUB.tick(0.1)
end
local mine = GO.Create(3321, 2, "B", "zahle 5g")
recv("Anna Amboss", "a001", "1", "2330", "4", "H", "O", "-", "3600", "Stoff hab ich", "118")
recv("Cleo Kessel", "c001", "1", "2330", "1", "B", "O", "-", "0", "-", "118")
recv("Bob Hammer", "b001", "1", "1234001", "1", "A", "T", "Anna Amboss", "0", "-")

NS.Dispatch("auftraege")
local f = NS.PageFrame("professions")
assert(f and f:IsShown(), "the page opened")
assert(f.orView:IsShown() and f.tabOrders.on and not f.tabQueue.on and not f.cdView:IsShown(), "the tab Aufträge")
assert(not f.list:IsShown() and not f.headBlock:IsShown(), "nothing of a profession's view")
-- F-374: the row holds the views of no profession; a profession's own tabs stand only with a profession
assert(f.tabOrders:IsShown() and f.tabCd:IsShown() and not f.tabAll:IsShown() and not f.tabQueue:IsShown(), "the tabs beside Aufträge")
local function text(e) return e.head or e.note or (e.order.sender or "me") .. "|" .. e.order.id end
local got = {}
for i, e in ipairs(f.orList.items) do got[i] = text(e) end
local want = { "Meine Aufträge", "me|" .. mine, "Für mich herstellbar", "Anna Amboss|a001", "Cleo Kessel|c001", "Alle offenen",
    "Bob Hammer|b001" }
assert(table.concat(got, ", ") == table.concat(want, ", "), table.concat(got, ", "))
assert(has(f.orCounts:GetText(), "1 eigene · 2 für dich · 1 weitere"), f.orCounts:GetText())
local rows = f.orList.rows
-- the own order: offen, its note, "Zurückziehen"
assert(has(rows[2].line:GetText(), "offen") and has(rows[2].line:GetText(), 'Notiz: "zahle 5g"') and has(rows[2].line:GetText(), "Material: bringe ich mit"))
assert(rows[2].a2:IsShown() and rows[2].a2:GetText() == "Zurückziehen" and not rows[2].a1:IsShown())
-- Anna's: online, "Annehmen" on; Cleo's: offline, grey
assert(has(rows[4].what:GetText(), "4x") and has(rows[4].line:GetText(), "Anna Amboss") and has(rows[4].line:GetText(), "Stoff hab ich"))
assert(rows[4].a2:GetText() == "Annehmen" and rows[4].a2:IsEnabled(), "Annehmen")
assert(rows[5].a2:GetText() == "Annehmen" and not rows[5].a2:IsEnabled(), "grey while Cleo is offline")
assert(has(rows[5].line:GetText(), "offline, zuletzt gehört"), rows[5].line:GetText())
-- who brings the material is said from the reader's side
assert(has(rows[4].line:GetText(), "Material: vom Hersteller") and has(rows[5].line:GetText(), "Material: bringt der Auftraggeber"), rows[5].line:GetText())
-- Bob's: accepted by Anna, no button
assert(has(rows[7].line:GetText(), "angenommen von Anna Amboss") and not rows[7].a2:IsShown())
-- the heads have no button
assert(not rows[1].a2:IsShown() and not rows[3].a1:IsShown())
-- "Annehmen": the whisper to Anna, then "Angefragt" (grey)
STUB.addon = {}
rows[4].a2:Click()
STUB.tick(1.1)
local ot = 0
for _, m in ipairs(STUB.addon) do if m.text == "1OT\ta001\tT" and m.target == "Anna Amboss" then ot = ot + 1 end end
assert(ot == 1, "the OT")
assert(rows[4].a2:GetText() == "Angefragt" and not rows[4].a2:IsEnabled())
-- Anna's answer: at the own character, "Fertig" and "Abgeben"
recv("Anna Amboss", "a001", "2", "2330", "4", "H", "T", "Vulo Sturmwind", "3600", "Stoff hab ich", "118")
NS.Refresh()
assert(rows[4].item.order.id == "a001" and rows[4].a1:GetText() == "Fertig" and rows[4].a2:GetText() == "Abgeben", "Fertig, Abgeben")
-- the own order done: "Erhalten" and "Zurückziehen"; Erhalten closes it
AmisiaDB.orders.own[mine].state, AmisiaDB.orders.own[mine].by = "D", "Bob Hammer"
NS.Refresh()
assert(rows[2].a1:GetText() == "Erhalten" and rows[2].a2:GetText() == "Zurückziehen" and has(rows[2].line:GetText(), "fertig: Bob Hammer"))
rows[2].a1:Click()
assert(AmisiaDB.orders.own[mine].state == "X" and f.orList.items[2].note ~= nil, "closed, the note under Meine Aufträge")

---------------------------------------------------------------------------
-- "Auftrag stellen" in the recipe's guild box and its window
---------------------------------------------------------------------------
NS.ShowRecipe(164, 3321)
local rd = f.rd
assert(rd:IsShown() and rd.order:IsShown(), "Auftrag stellen in the guild box")
rd.order:Click()
local d = _G.AmisiaOrderDialog
assert(d and d:IsShown() and d.count.current == 1 and d.mats.current == "B" and d.note:GetText() == "", "the window")
assert(d.announce:GetChecked() == false, "the guild chat off by default")
d.count:SetValue(20)
d.mats:SetValue("A")
d.note:SetText("bis Freitag")
STUB.chat = {}
d.ok:Click()
assert(not d:IsShown(), "placed: the window closes")
local found
for _, o in ipairs(GO.Mine()) do if o.spell == 3321 and o.n == 20 then found = o end end
assert(found and found.mats == "A" and found.note == "bis Freitag", "the order with the window's values")
assert(#STUB.chat == 0, "no guild chat line")
-- the switch on: the guild chat line; a refused order says why and stays open
NS.Set("orders.announce", true)
rd.order:Click()
assert(d.announce:GetChecked() == true, "the setting is the default")
d.ok:Click()
assert(#STUB.chat == 1 and STUB.chat[1].chan == "GUILD" and has(STUB.chat[1].text, "Suche Hersteller: 1x"), "the guild chat line")
for _ = 1, 3 do GO.Create(3321, 1, "B") end
rd.order:Click()
d.ok:Click()
assert(d:IsShown() and has(d.hint:GetText(), "schon 5 offene"), d.hint:GetText())
d:Hide()

---------------------------------------------------------------------------
-- F-381: over an order the tooltip names who can make it, whoever ordered it
---------------------------------------------------------------------------
NS.ShowProfessions("auftraege")
AmisiaDB.crafters = { v = 1, src = {}, c = {
    ["Anna Amboss"] = { via = "Anna Amboss", seen = D, p = { [171] = { r = 80, m = 150, l = "2330" } } },
    ["Cleo Kessel"] = { via = "Cleo Kessel", seen = D, p = { [171] = { r = 90, m = 150, l = "2330" } } } } }
NS.Crafters.Changed()
local function tipOf(id)
    local tip, keep = {}, GameTooltip.AddLine
    GameTooltip.AddLine = function(_, t) tip[#tip + 1] = t end
    for _, r in ipairs(rows) do
        if r.item and r.item.order and r.item.order.id == id then r.scripts.OnEnter(r) end
    end
    GameTooltip.AddLine = keep
    return table.concat(tip, "\n")
end
local tip = tipOf("c001")
assert(has(tip, "Du kannst es herstellen.") and has(tip, "In der Gilde kann es: ") and not has(tip, "Vulo Sturmwind (") and has(tip, "Anna Amboss (80)") and has(tip, "Cleo Kessel (90)"), tip)
assert(tip:find("Anna Amboss", 1, true) < tip:find("Cleo Kessel (90)", 1, true), "online first")
assert(has(tipOf("b001"), "Du kannst es nicht herstellen.") and has(tipOf("b001"), "Niemand aus der Gilde kann es"), tipOf("b001"))
AmisiaDB.prof.chars["Vulo Sturmwind"][171].known[1234001] = true
NS.Crafters.Changed()
assert(has(tipOf("b001"), "Du kannst es herstellen.") and has(tipOf("b001"), "Sonst kann es niemand"), tipOf("b001"))
AmisiaDB.prof.chars["Vulo Sturmwind"][171].known[1234001] = nil
NS.Crafters.Changed()

---------------------------------------------------------------------------
-- F-381: the chat line's link opens the tab at its order and marks it; another view ends the mark
---------------------------------------------------------------------------
local function marked()
    local out = {}
    for _, r in ipairs(rows) do
        if r:IsShown() and r.sel:IsShown() then out[#out + 1] = r.item.order and r.item.order.id or "?" end
    end
    return table.concat(out, ",")
end
assert(marked() == "", "nothing marked before")
NS.ShowProfessions("schmied")
GO.OnLink(nil, "addon:Amisia:order:c001:Cleo Kessel")
assert(f.orView:IsShown() and marked() == "c001", "the order marked: " .. marked())
NS.Refresh()
assert(marked() == "c001", "a refresh keeps it")
NS.ShowProfessions("schmied")
GO.OnLink(nil, "addon:Other:order:c001:Cleo Kessel")
GO.OnLink(nil, "item:118")
assert(not f.orView:IsShown(), "other links do nothing")
GO.OnLink(nil, "addon:Amisia:order:")
assert(f.orView:IsShown() and marked() == "", "the login line's link: the tab alone")
STUB.messages = {}
GO.OnLink(nil, "addon:Amisia:order:beef:Cleo Kessel")
assert(f.orView:IsShown() and marked() == "" and has(table.concat(STUB.messages, "\n"), "Den Auftrag gibt es nicht mehr."), "an order that is gone")
-- the last of a long list is scrolled into view
for i = 1, 5 do recv("Anna Amboss", "a10" .. i, "1", "2330", "1", "B", "O", "-", "0", "-", "118") end
for i = 1, 5 do recv("Bob Hammer", "b10" .. i, "1", "1234001", "1", "A", "O", "-", tostring(100 - i), "-") end
local last
for _, o in ipairs(select(2, GO.Others())) do last = o end
f.orList:Fit(4)
NS.ShowProfessions("schmied")
GO.OnLink(nil, "addon:Amisia:order:" .. last.id .. ":" .. last.sender)
assert(marked() == last.id, "scrolled to it: " .. marked())

---------------------------------------------------------------------------
-- F-384: "Löschen" on every order of others, for officers only, with a question before
---------------------------------------------------------------------------
recv("Cleo Kessel", "c0ff", "1", "2330", "1", "B", "O", "-", "0", "-", "118")
recv("Bob Hammer", "b0ff", "1", "1234001", "1", "A", "T", "Anna Amboss", "0", "-")
NS.ShowProfessions("auftraege")
f.orList:Fit(20)
local function row(id)
    for _, r in ipairs(f.orList.rows) do if r:IsShown() and r.item and r.item.order and r.item.order.id == id then return r end end
end
local function labels(r)
    local out = {}
    for _, b in ipairs(r.links) do if b:IsShown() then out[#out + 1] = b:GetText() end end
    return table.concat(out, ",")
end
assert(not labels(row("c0ff")):find("Löschen", 1, true), "no officer, no button: " .. labels(row("c0ff")))
local isOfficer = NS.SelfIsOfficer
NS.SelfIsOfficer = function() return true end
NS.Refresh()
assert(labels(row("c0ff")) == "Löschen,Annehmen" and labels(row("b0ff")) == "Löschen", labels(row("c0ff")) .. " / " .. labels(row("b0ff")))
assert(row("c0ff").a1:IsEnabled() and not row("c0ff").a2:IsEnabled(), "while its requester is offline too")
local c0ff = row("c0ff")
c0ff.a1:Click()
local ask = _G.AmisiaConfirmFrame
assert(ask and ask:IsShown() and has(ask.text:GetText(), "Cleo Kessel") and has(ask.text:GetText(), "bei allen in der Gilde"), "the question")
ask.cancel:Click()
assert(not ask:IsShown() and GO.Heard("Cleo Kessel", "c0ff"), "Abbrechen changes nothing")
c0ff.a1:Click()
STUB.addon = {}
ask.ok:Click()
assert(not GO.Heard("Cleo Kessel", "c0ff") and not row("c0ff"), "gone here at once")
STUB.tick(2)
local ox = 0
for _, m in ipairs(STUB.addon) do if m.text == "1OX\tCleo Kessel\tc0ff" and m.chan == "GUILD" then ox = ox + 1 end end
assert(ox == 1, "one OX to the guild")
row("b0ff").a2:Click()
assert(has(ask.text:GetText(), "Angenommen hat ihn Anna Amboss."), ask.text:GetText())
ask.cancel:Click()
NS.SelfIsOfficer = isOfficer
local ok, why = GO.Delete("Bob Hammer", "b0ff")
assert(not ok and has(why, "nur ein Offizier"))

---------------------------------------------------------------------------
-- off: the tab says so, no button
---------------------------------------------------------------------------
NS.Set("orders.on", false)
NS.ShowRecipe(164, 3321)
assert(not rd.order:IsShown(), "no button while off")
NS.ShowProfessions("auftraege")
assert(#f.orList.items == 1 and has(f.orList.items[1].note, "Gildenaufträge sind aus"))
NS.Set("orders.on", true)
-- a profession leaves it
NS.ShowProfessions("schmied")
assert(f.tabAll:IsShown() and not f.tabOrders:IsShown(), "a profession's own tabs")
assert(not f.orView:IsShown() and not f.tabOrders.on)
