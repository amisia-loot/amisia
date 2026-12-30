-- The SR window and its start window (F-309): the page's buttons, the start window's fields, the window's views and
-- bosses, a reservation by click, the state line and the host's buttons.
STUB.instance = { name = "Dalaran", type = "none", id = 0 }
STUB.roster = { { name = "Vuloo", class = "PRIEST", rank = 2 }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("GROUP_ROSTER_UPDATE")
STUB.item(900001, "Kette des Frostes", 4)
-- a pattern and a trash drop the guild saw in Hyjal Summit (instance 2981) from an NPC that is no boss
STUB.item(900010, "Muster: Robe des Gipfels", 3)
STUB.items[900010].classID, STUB.items[900010].subclassID = 9, 2
STUB.item(900011, "Gürtel des Hains", 3)

local function has(s, part) return type(s) == "string" and s:find(part, 1, true) ~= nil end
local R = NS.SRRound
assert(R and R.Window, "the round and its window load on Forever")
assert(R.CanHost() == true, "the raid leader may host")

-- the page: "SR-Runde starten" for the host, no window button without a round
NS.ShowPage("softres")
local f = NS.PageFrame("softres")
assert(f.round:IsShown() and not f.window:IsShown(), "start, no window yet")

-- the start window: the raids, 2 SRs, no end; "Starten" starts and opens the window
R.Window.ShowStart()
local s = _G.AmisiaSRRoundStart
assert(s and s:IsShown(), "the start window")
assert(s.max.current == 2 and s.minutes.current == 0, "2 SRs, no end")
assert(not s.keep:IsShown(), "no loaded list: nothing to keep")
local key
for _, r in ipairs(R.Raids()) do if r.key == "barrow" then key = r.key end end
assert(key, "Barrow Deeps to choose")
s.raid:SetValue("barrow")
s.go:Click()
assert(not s:IsShown() and R.Hosted() ~= nil, "started")
local F = _G.AmisiaSRRoundFrame
assert(F and F:IsShown(), "the window opened")
assert(has(F.state:GetText(), "Barrow Deeps") and has(F.state:GetText(), "Noch 2 von 2 frei"), F.state:GetText())
assert(F.close:IsShown() and F.finish:IsShown() and not F.reopen:IsShown() and not F.none:IsShown(), "the host's buttons")

-- the left list: own SRs, all SRs, the raid's name, its bosses
local cats = F.cats.items
assert(cats[1].kind == "mine" and cats[2].kind == "all" and cats[3].kind == "best" and cats[4].kind == "head", "views first")
assert(cats[5].kind == "boss" and cats[5].label == "Chillhowl", "then the bosses")
-- a boss with loot: its items with "Reservieren"
F.cats.rows[5]:Click()
assert(#F.items.items > 0, "Chillhowl's loot")
local row = F.items.rows[1]
assert(row.act.label:GetText() == "Reservieren", row.act.label:GetText())
local first = row.item.id
row.act:Click()
assert(NS.ReservedBy(first)[1] == "Vuloo", "the host's own reservation")
assert(has(F.state:GetText(), "Noch 1 von 2 frei"), F.state:GetText())
assert(F.items.rows[1].act.label:GetText() == "Zurücknehmen")
-- the own SRs
F.cats.rows[1]:Click()
assert(#F.items.items == 1 and F.items.items[1].id == first, "Meine SRs")
assert(F.cats.items[2].count == 1, "Alle SRs counts the reservations")

-- a linked item in the search
F.search:SetText("|cffa335ee|Hitem:900001::::::::60:::::|h[Kette des Frostes]|h|r")
F.search:ClearFocus()
F.search:GetScript("OnEnterPressed")(F.search)
assert(F.items.items[1] and F.items.items[1].id == 900001, "the linked item")

-- the page shows the window's button now, not the start
NS.ShowPage("softres")
assert(f.window:IsShown() and not f.round:IsShown(), "window, no second start")
assert(f.window.isGreen and f.round.isGreen, "no red buttons")
assert(f.window.tint == NS.Theme.YELLOW_BUTTON and f.round.tint == NS.Theme.GREEN_BUTTON, "the window yellow, the start green")

-- closing and ending from the window
F.close:Click()
assert(has(F.state:GetText(), "Geschlossen") and F.reopen:IsShown() and not F.close:IsShown())
-- F-360: the button asks for whom; only the choice opens the round
F.reopen:Click()
assert(AmisiaMenu:IsShown() and F.reopen:IsShown(), "still closed")
assert(has(AmisiaMenu.buttons[2].label:GetText(), "Nur Nachzügler") and has(AmisiaMenu.buttons[3].label:GetText(), "Alle"), "for whom")
AmisiaMenu.buttons[3]:Click()
assert(F.close:IsShown() and not AmisiaDB.softres.round.late, "open for all")
F.close:Click()
F.reopen:Click()
AmisiaMenu.buttons[2]:Click()
assert(F.close:IsShown() and AmisiaDB.softres.round.late == true and has(F.state:GetText(), "Nachzügler"), "only late joiners")

-- a second start with a list: "keep" offered and on
R.Finish()
R.Window.ShowStart()
assert(s.keep:IsShown() and s.keep:GetChecked() == true and has(s.keepLabel:GetText(), "(1)"), "keep the loaded list")
s.go:Click()
assert(NS.ReservedBy(first)[1] == "Vuloo", "kept")
assert(has(F.state:GetText(), "Noch 1 von 2 frei"), "the kept SR counts: " .. F.state:GetText())

-- cancel (a wrong raid): with the kept list it stays, with the reservations; the start window opens again
F.cancel:Click()
local confirm = _G.AmisiaConfirmFrame
assert(confirm and confirm:IsShown(), "asked first: there are reservations")
confirm.ok:Click()
assert(R.Hosted() == nil and NS.ReservedBy(first)[1] == "Vuloo", "kept list stays")
assert(s:IsShown(), "the start window again")
-- a new list instead: cancelled without a reservation, the list before comes back at once
s.keep:SetChecked(false)
s.raid:SetValue("hyjal")
s.go:Click()
assert(#NS.ReservedBy(first) == 0, "a new list")
F.cancel:Click()
assert(not (confirm:IsShown()) and R.Hosted() == nil, "no question without reservations")
assert(NS.ReservedBy(first)[1] == "Vuloo", "the list before is back")
s:Hide()

-- Hyjal Summit: trash from the guild's drops and the recipes by profession
local dd = NS.DropsDB()
dd.k["0badf00d"] = { npc = 123456, inst = 2981, diff = 0, day = NS.DropsToday(), o = "00000001", it = { [900010] = 1, [900011] = 1 } }
NS.Fire("DROPS_CHANGED")
s.keep:SetChecked(true)
s.raid:SetValue("hyjal")
s.go:Click()
local kinds = {}
for _, e in ipairs(F.cats.items) do kinds[#kinds + 1] = e.kind .. ":" .. tostring(e.label) end
local list = table.concat(kinds, " | ")
assert(has(list, "trash:Trash") and has(list, "head:Rezepte") and has(list, "recipe:- Schneiderei"), list)
local trash, recipe
for i, e in ipairs(F.cats.items) do
    if e.kind == "trash" then trash = i elseif e.kind == "recipe" then recipe = i end
end
F.cats.offset = math.max(0, recipe - F.cats.rowCount)
F.cats:Redraw()
F.cats.rows[recipe - F.cats.offset]:Click()
assert(#F.items.items == 1 and F.items.items[1].id == 900010, "the pattern under Schneiderei")
F.cats.offset = math.max(0, trash - F.cats.rowCount)
F.cats:Redraw()
F.cats.rows[trash - F.cats.offset]:Click()
local ids = {}
for _, e in ipairs(F.items.items) do ids[e.id] = true end
assert(ids[900011] and ids[900010], "both in the trash")

-- the view "Raider": everyone in the group, the open ones first
assert(F.raiders:IsShown() and has(F.raiders:GetText(), "Raider ("), F.raiders:GetText())
F.raiders:Click()
local rr = F.items.items
assert(rr[1] and rr[1].raider and #rr == 2, "two raiders")
assert(rr[1].name == "Fraktur" and rr[1].state == "open", "the open one first: " .. tostring(rr[1].name))
assert(has(F.items.rows[1].who:GetText(), "noch nichts reserviert"), F.items.rows[1].who:GetText())
assert(not F.items.rows[1].act:IsShown(), "no action on a raider")
F.raiders:Click()
assert(not F.items.items[1] or not F.items.items[1].raider, "back to the items")

-- the window grows with the grip's size: more rows fit
local before = F.items.rowCount
F:SetSize(820, 760)
R.Window.Fit()
assert(F.items.rowCount > before and F.cats.rowCount > 18, "more rows in a bigger window")

-- F-323: the minimize button folds it to a bar with the round's state at its corner; a click opens it there again
local bar = F.mini
assert(F.minBtn.inherits.UIPanelHideButtonNoScripts and F.minBtn.points.TOPRIGHT.rel == F.CloseButton, "the red minus")
F._right, F._top = 1200, 900
F.minBtn:Click()
assert(not F:IsShown() and bar:IsShown() and bar.points.TOPRIGHT.x == 1200 and bar.points.TOPRIGHT.y == 900, "folded at its corner")
assert(bar.name:GetText() == "SR-Fenster" and has(bar.page:GetText(), "Hyjal Summit · Raider (0/2)"), bar.page:GetText())
R.Close()
assert(has(bar.page:GetText(), "Geschlossen"), "the bar follows the round: " .. bar.page:GetText())
R.Reopen()
bar._right, bar._top = 1100, 800
bar:Click()
assert(F:IsShown() and not bar:IsShown() and F.points.TOPLEFT.x == 1100 - F:GetWidth(), "the window again, where the bar was")
assert(AmisiaDB.settings.srWindow.point == "TOPLEFT" and AmisiaDB.settings.srWindow.x == 1100 - F:GetWidth(), "the place is kept")
-- fights, a boss and a roster change within one leave the window and the bar as they are
for _, folded in ipairs({ false, true }) do
    if folded then F.minBtn:Click() end
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "ENCOUNTER_START", "GROUP_ROSTER_UPDATE", "ENCOUNTER_END", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do
        if e == "PLAYER_REGEN_DISABLED" then STUB.combat = true elseif e == "PLAYER_REGEN_ENABLED" then STUB.combat = false end
        STUB.fire(e, 1, "Boss", 1, 40, 1)
        assert(F:IsShown() == not folded and bar:IsShown() == folded, e .. (folded and " folded" or " open"))
    end
end
R.Window.Toggle()   -- the page's button and the minimap menu
assert(F:IsShown() and not bar:IsShown(), "opened from the page")
F.minBtn:Click()
R.Window.Show()     -- a new round opens it
assert(F:IsShown() and not bar:IsShown(), "opened by a round")
F.minBtn:Click()
bar.close:Click()
assert(not F:IsShown() and not bar:IsShown(), "the bar's x closes both")
R.Window.Toggle()
assert(F:IsShown())
F.minBtn:Click()

-- hard reserves: chosen per raid in the start window, kept for next time, nobody reserves them
R.Finish()
assert(not bar:IsShown(), "the round is over: the bar goes")
R.Window.ShowStart()
s.raid:SetValue("barrow")
R.Window.StartHardText()
assert(has(s.hard:GetText(), "keine"), s.hard:GetText())
s.hard:Click()
local P = _G.AmisiaSRHardPicker
assert(P and P:IsShown(), "the picker")
assert(P.cats.items[1].label == "Chillhowl", "the raid's bosses")
local hrItem = P.items.items[1].id
P.items.rows[1].hr:Click()
assert(has(P.state:GetText(), "1 Hard-Reserves gewählt"), P.state:GetText())
P.done:Click()
assert(not P:IsShown() and AmisiaDB.settings.srHard.barrow[1] == hrItem, "kept for the raid")
assert(has(s.hard:GetText(), "1 Items"), s.hard:GetText())
s.keep:SetChecked(false)
s.go:Click()
assert(AmisiaDB.softres.hard[hrItem] ~= nil and NS.HardReserveText(hrItem) == "HR", "a hard reserve of the round")
local ok, why = R.Request("+", hrItem)
assert(ok == false and why == R.RESULT.HARD, "nobody reserves it, not even the host")
F.cats.rows[5]:Click()
for i, e in ipairs(F.items.items) do
    if e.id == hrItem then
        local row = F.items.rows[i]
        assert(row and row.act.label:GetText() == "Hard-Reserve" and not row.act:IsEnabled(), "shown as HR")
    end
end

-- cancelled over a kept list: the hard reserves the round added go again, the list stays with its reservations
R.Finish()
AmisiaDB.softres.hard = {}
R.Window.ShowStart()
s.raid:SetValue("barrow")
s.keep:SetChecked(true)
s.go:Click()
assert(AmisiaDB.softres.hard[hrItem] ~= nil, "added by the round")
assert(R.CanCancel() and F.cancel:IsShown())
R.Cancel()
assert(AmisiaDB.softres and AmisiaDB.softres.hard[hrItem] == nil and AmisiaDB.softres.round == nil, "the added HR went with the round")

-- F-311: own items, kept per raid. In the start window: added by id, as a link, dropped from the bags; a double and a
-- non-item are refused; "Entfernen" takes one out; "Fertig" keeps the list. The round shows them under "Eigene Items",
-- and the host changes them while it runs.
STUB.item(900020, "Muster: Teufelsding", 4)
STUB.item(900021, "Pläne: Eisending", 4)
STUB.item(900022, "Formel: Götzending", 4)
AmisiaDB.settings.srHard.barrow = nil
R.Window.ShowStart()
s.raid:SetValue("barrow")
R.Window.StartHardText()
assert(has(s.extra:GetText(), "keine"), s.extra:GetText())
s.extra:Click()
local X = _G.AmisiaSRExtraPicker
assert(X and X:IsShown() and X.empty:IsShown(), "the window, empty")
X.box:SetText("900020")
X.add:Click()
assert(X.items.items[1] and X.items.items[1].id == 900020, "added by its id")
X.box:SetText("|cffa335ee|Hitem:900021::::::::60:::::|h[Pläne: Eisending]|h|r")
X.add:Click()
assert(#X.items.items == 2, "added as a link")
X.box:SetText("900020")
X.add:Click()
assert(#X.items.items == 2 and has(X.note:GetText(), "schon in der Liste"), X.note:GetText())
X.box:SetText("kein item")
X.add:Click()
assert(#X.items.items == 2 and has(X.note:GetText(), "Kein Item"), X.note:GetText())
_G.GetCursorInfo = function() return "item", 900022 end
STUB.cursor = { item = 900022 }
X:GetScript("OnReceiveDrag")(X)
_G.GetCursorInfo = function() return nil end
assert(#X.items.items == 3 and STUB.cursor == nil, "dropped on the window")
X.items.rows[2].remove:Click()
assert(#X.items.items == 2 and X.items.items[2].id == 900022, "Entfernen")
X.box:SetFocus()
X.box:SetText("900021")
X.box:GetScript("OnEnterPressed")(X.box)
assert(#X.items.items == 3 and X.box:GetText() == "", "Enter adds it too")
X.items.rows[3].remove:Click()
X.done:Click()
assert(not X:IsShown() and AmisiaDB.settings.srExtra.barrow[1] == 900020 and AmisiaDB.settings.srExtra.barrow[2] == 900022,
    "kept for the raid")
assert(has(s.extra:GetText(), "2 Items"), s.extra:GetText())
s.keep:SetChecked(false)
s.go:Click()
assert(R.Hosted().extra[2] == 900022, "the round has them")
local catAt
for i, e in ipairs(F.cats.items) do if e.kind == "extra" then catAt = i end end
assert(catAt and F.cats.items[catAt].label == "Eigene Items" and F.cats.items[catAt].count == 2, "the category")
F.cats.rows[catAt]:Click()
assert(F.items.items[1].id == 900020 and F.items.items[2].id == 900022, "its items")
assert(R.Request("+", 900022) == true and NS.ReservedBy(900022)[1] ~= nil, "reservable")
-- the host's button "Eigene Items" while the round runs: a change goes into the round and is kept for the raid
assert(F.extra:IsShown(), "the host's button")
F.extra:Click()
assert(X:IsShown() and #X.items.items == 2, "the round's list")
X.items.rows[1].remove:Click()
X.done:Click()
assert(#R.Hosted().extra == 1 and R.Hosted().extra[1] == 900022 and AmisiaDB.settings.srExtra.barrow[2] == nil, "changed and kept")
R.Finish()

-- framed links, plainly buttons (user 2026-12-16); "Raider" filled while its list shows
for _, b in ipairs({ F.raiders, F.cancel, F.none, F.extra, s.hard, s.extra, X.add }) do
    assert(b.framed and b.edges and b:GetHeight() == NS.Theme.BUTTON_H, "a framed link")
end
assert(F.raiders.lit == nil, "not filled while the items show")

-- one who is no longer in the raid: grey "(nicht im Raid)" in the window; "SRs schließen" asks to take his SRs out
R.Window.ShowStart()
s.raid:SetValue("barrow")
s.keep:SetChecked(false)
s.go:Click()
assert(R.Hosted(), "a round")
R.Handle("Fremder", "+", 900001)
F.cats.rows[2]:Click()
R.Window.Refresh()
local greyed = false
for i, e in ipairs(F.items.items) do
    if e.id == 900001 and has(F.items.rows[i].who:GetText(), "(nicht im Raid)") then greyed = true end
end
assert(greyed, "marked as not in the raid")
F.close:Click()
local CF = _G.AmisiaConfirmFrame
assert(CF and CF:IsShown() and has(CF.text:GetText(), "Fremder"), "asked before closing")
CF.ok:Click()
assert(#NS.ReservedBy(900001) == 0 and not R.Hosted().open, "taken out, then closed")
R.Finish()

---------------------------------------------------------------------------
-- F-386: the class filter: what the class can wear and its tokens; own SRs, links and recipes stay
---------------------------------------------------------------------------
assert(R.Start({ key = "barrow", max = 2 }) == true)
R.Window.Show()
F.search:SetText("")
F.search:GetScript("OnEnterPressed")(F.search)
F.cats.rows[1]:Click()
assert(not F.filter:IsShown(), "no filter over the own SRs")
F.cats.rows[5]:Click()
assert(F.filter:IsShown() and F.filter:GetText() == "Klasse: alle", F.filter:GetText())
local loot = R.Loot("barrow")
local function count(class) local n = 0 for _, id in ipairs(loot.bosses[1].items) do if R.ForClass(id, class) then n = n + 1 end end return n end
local total, priest, warrior = #loot.bosses[1].items, count("PRIEST"), count("WARRIOR")
assert(priest > 0 and priest < total and warrior > 0 and warrior < total, ("%d: priest %d, warrior %d"):format(total, priest, warrior))
-- cloth for all, plate only for those who wear it
local Gear = NS.Gear
for _, b in ipairs(loot.bosses) do
    for _, id in ipairs(b.items) do
        local row = Gear.Item(id)
        local st = Gear.ScannedStats(id) or {}
        if row and row[2] == 4 and st.SPD and not (st.STR or st.AGI or st.AP or st.DEF) then assert(not R.ForClass(id, "WARRIOR"), "spell gear " .. id) end
        if row and row[2] == 4 and st.STR and st.HIT and row[3] == 4 and not st.INT and (row[8] or 0) == 0 then assert(R.ForClass(id, "WARRIOR"), "his " .. id) end
        if row and row[2] == 4 and row[3] == 4 and st.STR and (row[8] or 0) == 0 then
            assert(R.ForClass(id, "WARRIOR") and not R.ForClass(id, "PRIEST"), "plate " .. id)
        end
    end
end
assert(R.ForClass(900010, "PRIEST") and R.ForClass(1, "MAGE") and R.ForClass(first, nil), "recipes, unknown items and no filter")
-- through the menu's entries (W.Menu)
local menu, keep = nil, NS.W.Menu
NS.W.Menu = function(_, list) menu = list end
F.filter:Click()
NS.W.Menu = keep
assert(#menu == 10 and menu[1][1] == "Alle Klassen" and has(menu[2][1], "Meine Klasse"), "all, the own first, the others: " .. #menu)
local _, OWN = UnitClass("player")
menu[2][2]()
local lighter = 0
for _, id in ipairs(loot.bosses[1].items) do if R.ForClass(id, OWN) and R.IsLighter(id, OWN) then lighter = lighter + 1 end end
assert(lighter > 0 and #F.items.items == total and has(F.filter:GetText(), "Klasse: "), "nothing is hidden: " .. #F.items.items)
assert(F.cats.items[5].count == count(OWN) - lighter, "the boss counts what is for the class, without lighter armour")
-- F-389: first what is for the class, then its lighter armour, then the rest; the last two dimmed, all of it to reserve
F.items:Fit(40)
local dims, steps = NS.Theme.SRROUND.DIM, {}
for _, x in ipairs(F.items.rows) do
    if x:IsShown() and x.item then
        steps[#steps + 1] = x.item.fits
        assert(math.abs(x:GetAlpha() - dims[x.item.fits]) < 0.001 and x.act:IsShown(), "dimmed by its step")
        assert(#steps == 1 or steps[#steps] >= steps[#steps - 1], "in this order")
    end
end
local per = { 0, 0, 0 }
for _, x in ipairs(steps) do per[x] = per[x] + 1 end
assert(per[1] == count(OWN) - lighter and per[2] == lighter and per[3] == total - count(OWN) and per[3] > 0, table.concat(per, " "))
local far = F.items.rows[total]
far.scripts.OnEnter(far)
assert(far:GetAlpha() == 1, "in full under the mouse")
far.scripts.OnLeave(far)
assert(math.abs(far:GetAlpha() - dims[3]) < 0.001)
far.act:Click()
for _, x in ipairs(F.items.rows) do if x:IsShown() and x.item.mineN > 0 then assert(x:GetAlpha() == 1, "an own SR is never dimmed") x.act:Click() end end
-- the class icon: one click off, one click on; the own class is kept, another class not
assert(AmisiaDB.settings.srOwnClass == true, "kept")
F.own:Click()
assert(has(F.filter:GetText(), "alle") and #F.items.items == total and AmisiaDB.settings.srOwnClass == nil, "off")
F.own:Click()
assert(AmisiaDB.settings.srOwnClass == true and F.items.items[total].fits == 3, "on")
F.search:SetText("|cffa335ee|Hitem:900001::::::::60:::::|h[Kette des Frostes]|h|r")
F.search:GetScript("OnEnterPressed")(F.search)
assert(#F.items.items == 1, "a linked item shows whatever the class")
menu[1][2]()
F.cats.rows[6]:Click()
assert(#F.items.items == #loot.bosses[1].items, "all again")

---------------------------------------------------------------------------
-- F-387: a set token stands alone; its plus shows the piece of each class and spec
---------------------------------------------------------------------------
local bi
for i, b in ipairs(loot.bosses) do if b.name == "Torment of the Sayaad" then bi = i end end
local boss = loot.bosses[bi]
local tokens = {}
for _, id in ipairs(boss.items) do
    assert(not loot.piece[id], "no single set piece: " .. id)
    if #R.Pieces(id) > 0 then tokens[#tokens + 1] = id end
end
assert(#tokens == 3 and loot.all[280905] and loot.piece[280905] == 279036, "three tokens; a piece stays reservable")
F.items:Fit(40)
for _, r in ipairs(F.cats.rows) do if r.item and r.item.kind == "boss" and r.item.i == bi then r:Click() break end end
local shown = #F.items.items
assert(shown == #boss.items, "tokens only")
local function tokenRow(id) for _, r in ipairs(F.items.rows) do if r:IsShown() and r.item.id == id then return r end end end
local tr = tokenRow(279036)
assert(tr.fold:IsShown() and tr.act:IsShown(), "a plus, and the token to reserve")
tr.fold:Click()
local pieces = {}
for _, e in ipairs(F.items.items) do if e.piece then pieces[#pieces + 1] = e.piece.class .. ":" .. e.spec end end
assert(#F.items.items == shown + #R.Pieces(279036) and pieces[1]:find("^WARRIOR:"), table.concat(pieces, ", "))
local pr = tokenRow(280905)
assert(pr and has(pr.who:GetText(), "Schutz") and not pr.act:IsShown() and not pr.fold:IsShown(), "warrior tank: his piece, nothing to click")
menu = nil
NS.W.Menu = function(_, list) menu = list end
F.filter:Click()
NS.W.Menu = keep
for _, e in ipairs(menu) do if has(e[1], "WARRIOR") or has(e[1], "Krieger") then e[2]() end end
local other = 0
for _, e in ipairs(F.items.items) do if e.piece and e.piece.class ~= "WARRIOR" then other = other + 1 end end
assert(other == 0 and tokenRow(279036):GetAlpha() == 1 and tokenRow(279034):GetAlpha() < 0.5, "the filter: his token and pieces, the others dimmed")
assert(F.items.items[1].id == 279036, "his token first")
menu[1][2]()
tokenRow(279036):Click()
assert(#F.items.items == shown, "a click on the row folds it again")
R.Finish()
