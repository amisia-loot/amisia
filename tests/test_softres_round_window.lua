-- The SR window and its start window (F-309): the page's buttons, the start window's fields, the window's views and
-- bosses, a reservation by click, the state line and the host's buttons.
STUB.instance = { name = "Dalaran", type = "none", id = 0 }
STUB.roster = { { name = "Vuloo", class = "PRIEST", rank = 2 }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("GROUP_ROSTER_UPDATE")
STUB.item(900001, "Kette des Frostes", 4)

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
assert(cats[1].kind == "mine" and cats[2].kind == "all" and cats[3].kind == "head", "views first")
assert(cats[4].kind == "boss" and cats[4].label == "Chillhowl", "then the bosses")
-- a boss with loot: its items with "Reservieren"
F.cats.rows[4]:Click()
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

-- a linked item in the search
F.search:SetText("|cffa335ee|Hitem:900001::::::::60:::::|h[Kette des Frostes]|h|r")
F.search:ClearFocus()
F.search:GetScript("OnEnterPressed")(F.search)
assert(F.items.items[1] and F.items.items[1].id == 900001, "the linked item")

-- the page shows the window's button now, not the start
NS.ShowPage("softres")
assert(f.window:IsShown() and not f.round:IsShown(), "window, no second start")

-- closing and ending from the window
F.close:Click()
assert(has(F.state:GetText(), "Geschlossen") and F.reopen:IsShown() and not F.close:IsShown())
F.reopen:Click()
assert(F.close:IsShown())

-- a second start with a list: "keep" offered and on
R.Finish()
R.Window.ShowStart()
assert(s.keep:IsShown() and s.keep:GetChecked() == true and has(s.keepLabel:GetText(), "(1)"), "keep the loaded list")
s.go:Click()
assert(NS.ReservedBy(first)[1] == "Vuloo", "kept")
assert(has(F.state:GetText(), "Noch 1 von 2 frei"), "the kept SR counts: " .. F.state:GetText())
