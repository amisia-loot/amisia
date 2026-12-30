-- The lineup's match (Raid/Lineup.lua, the match view): a name being typed for an unknown sign-up survives a refresh and is never
-- remembered half typed, "Neu abgleichen" makes no second row of one character, a name ending in "ô" stays whole, a hand-added row
-- loses the calendar's "abgemeldet" with its calendar mark, the bench keeps a raider's own note and "Ersatz automatisch eintragen"
-- runs once per recording, a question acts on the night it was asked for.
STUB.officer = true
local GUILD = {
    { name = "Vuloo", rank = 2, class = "PRIEST" }, { name = "Bob Eisherz", rank = 3, class = "WARRIOR" },
    { name = "Kim Sturmwind", rank = 3, class = "ROGUE" }, { name = "Nicô", rank = 3, class = "MAGE" },
}
STUB.guild = GUILD
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
NS.Set("ui.view", "officer")
local tonight = NS.LineupTonight()
local function aliases() return NS.Count(AmisiaDB.srAliases) end

-- typing a name for an unknown sign-up
NS.ShowLineup("match")
NS.SetLineupText("Niemand Nirgends\nUnbekannt Zwei\nBob Eisherz")
NS.Refresh()
local f = NS.PageFrame("lineup")
local function rowOf(name)
    for _, r in ipairs(f.mlist.rows) do
        if r:IsShown() and r.item and r.item.e.n == name then return r end
    end
end
-- as in the client: a hidden edit box loses the focus, and is not visible in a hidden view
for _, r in ipairs(f.mlist.rows) do
    local hide = r.edit.Hide
    r.edit.Hide = function(self) if self:HasFocus() then self:ClearFocus() end hide(self) end
    r.edit.IsVisible = function(self) return self:IsShown() and r:IsShown() and f.match:IsShown() end
end
local r = rowOf("Niemand Nirgends")
r.edit:SetFocus()
r.edit:SetText("Kim St")
STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(3)
assert(rowOf("Niemand Nirgends") == r and r.edit:GetText() == "Kim St" and r.edit:HasFocus(), "the typed text stays: " .. tostring(r.edit:GetText()))
assert(aliases() == 0, "nothing remembered while typing")
-- the entry goes: its row shows the next one, nothing is taken from the box
NS.LineupRemove(tonight, 1); STUB.tick(1)
assert(aliases() == 0 and rowOf("Unbekannt Zwei") and rowOf("Unbekannt Zwei").edit:GetText() == "", "the reused row starts empty")
-- the view hidden while typing: not a commit
r = rowOf("Unbekannt Zwei")
r.edit:SetFocus()
r.edit:SetText("Kim St")
r.edit:ClearFocus()
f.match:Hide(); STUB.tick(1)
assert(aliases() == 0 and NS.LineupNight().list[1].n == "Unbekannt Zwei", "a hidden field takes nothing")
f.match:Show(); NS.Refresh()
-- left on purpose, and Enter: taken
r = rowOf("Unbekannt Zwei")
r.edit:SetFocus()
r.edit:SetText("Kim Sturmwind")
r.edit:ClearFocus(); STUB.tick(1)
assert(rowOf("Kim Sturmwind") and AmisiaDB.srAliases["unbekannt zwei"] == "Kim Sturmwind", "leaving the field takes the name")

-- "ô": its last byte is the last one of "´"
local list = NS.ParseLineup("Renô\nNicô Heiler").list
assert(list[1].n == "Renô" and list[2].n == "Nicô", list[1].n .. " / " .. list[2].n)

-- "Neu abgleichen": "Bob" stays unclear while Bob Eisherz has a row
NS.LineupEmpty(tonight)
NS.SetLineupText("Bob Eisherz")
-- as pasted before the guild list was read
table.insert(NS.LineupNight().list, 1, { n = "Bob", x = "u", d = "A", st = "A" })
NS.LineupRematch(tonight)
local n = NS.LineupNight()
assert(#n.list == 2 and n.list[1].n == "Bob" and n.list[1].x == "u" and n.list[2].n == "Bob Eisherz" and n.list[2].x == nil, "one row per character")

-- a hand-added row: the calendar's status goes with its mark
NS.LineupEmpty(tonight)
NS.LineupAdd(nil, "Kim Sturmwind")
local ev = { id = "5", at = time(), night = tonight, title = "MC" }
NS.LineupCalendar(ev, { { name = "Kim Sturmwind", class = "ROGUE", code = "X" } }, true)
assert(NS.LineupNight().list[1].a, "signed off in the calendar")
NS.LineupCalendar(ev, {}, true)
local e = NS.LineupNight().list[1]
assert(not e.a and e.st == nil and NS.LineupMove(tonight, 1, 1), "off the event: free again")

-- the bench: the raider's own note stays, another gets "Aufstellung"
NS.LineupEmpty(tonight)
NS.SetLineupText("Ersatz\nBob Eisherz\nKim Sturmwind")
NS.BenchAdd(nil, "Kim Sturmwind", { self = true, note = "ab 21 Uhr" })
local added, left = NS.LineupBench()
local s = NS.BenchTarget()
assert(#added == 2 and left == 0, "both count as benched")
assert(s.list["Kim Sturmwind"].note == "ab 21 Uhr" and s.list["Bob Eisherz"].note == "Aufstellung", tostring(s.list["Kim Sturmwind"].note))

-- a question acts on the night it was asked for
local other = NS.NightOf(time() + 3 * 86400)
NS.LineupAdd(other, "Nicô")
NS.ShowLineup("match", tonight)
local asked
local confirm = NS.W.Confirm
NS.W.Confirm = function(_, _, _, ok) asked = ok end
local menu
local open = NS.W.Menu
NS.W.Menu = function(_, entries) menu = entries end
f.moreBtn:Click()
NS.W.Menu = open
for _, m in ipairs(menu) do if m[1] == "Liste leeren" then m[2]() end end
NS.W.Confirm = confirm
f.night.onPick(other)
asked()
assert(#NS.LineupNight(other).list == 1 and #NS.LineupNight(tonight).list == 0, "the night of the question was emptied")

-- "Ersatz automatisch eintragen": once per recording, also after a /reload
NS.Set("lineup.autoBench", true)
NS.SetLineupText("Ersatz\nBob Eisherz\nKim Sturmwind", tonight)
_G.IsInRaid = function() return true end
_G.IsInGroup = function() return true end
_G.GetNumGroupMembers = function() return 1 end
_G.GetRaidRosterInfo = function(i) if i == 1 then return "Vuloo", 2, 1, 60, "Priester", "PRIEST", "Molten Core", true end end
local function go(where) STUB.instance = where STUB.fire("ZONE_CHANGED_NEW_AREA") STUB.tick(3) end
go({ name = "Molten Core", type = "raid", id = 409 })
local raid = NS.Active()
assert(raid.bench["Bob Eisherz"] and raid.autoBench == true, "benched at the start")
NS.BenchRemove(raid, "Bob Eisherz")
go({ name = "Brennende Steppe", type = "none", id = 0 })
go({ name = "Molten Core", type = "raid", id = 409 })
assert(NS.Active() == raid and not raid.bench["Bob Eisherz"], "whom the officer took off stays off")
