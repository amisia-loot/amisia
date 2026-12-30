-- The SR window's try-on (F-427): a click on an item's icon or a Ctrl-click on its row opens the client's dressing room, beside the window and
-- in its layer; closed, the window goes back. Shift still links, a set token still unfolds, what cannot be worn opens nothing.
STUB.instance = { name = "Dalaran", type = "none", id = 0 }
STUB.roster = { { name = "Vuloo", class = "PRIEST", rank = 2 }, { name = "Fraktur", class = "SHAMAN" } }
STUB.leader = true
STUB.fire("GROUP_ROSTER_UPDATE")
STUB.item(900001, "Robe des Frostes", 4)
STUB.item(900002, "Ring des Frostes", 4)
local tried, undress = {}, {}
C_Item.IsDressableItemByID = function(id) return id ~= 900002 and not undress[id] end
local d = CreateFrame("Frame", "DressUpFrame", UIParent)
d:SetFrameStrata("MEDIUM"); d:SetSize(450, 545); d:Hide()
DressUpLink = function(link) tried[#tried + 1] = link; d:Show(); return true end

local R = NS.SRRound
R.Window.ShowStart()
AmisiaSRRoundStart.raid:SetValue("barrow")
AmisiaSRRoundStart.go:Click()
local F = AmisiaSRRoundFrame
F.search:SetText("900001")
F.search:GetScript("OnEnterPressed")(F.search)
local function row(id)
    F.search:SetText(("|cffa335ee|Hitem:%d::::::::60:::::|h[x]|h|r"):format(id))
    F.search:ClearFocus()
    F.search:GetScript("OnEnterPressed")(F.search)
    local r = F.items.rows[1]
    assert(r.item and r.item.id == id, "the item's row")
    return r
end
local r = row(900001)

-- the icon: the dressing room, in the window's layer, the window beside it
d._left, d._top, F._left, F._top = 16, 650, 300, 640
UIParent._top = 768
local home = F:GetPoint(1)
r.icon:Click()
assert(#tried == 1 and tried[1]:find("900001", 1, true), "tried on")
assert(d:IsShown() and d:GetFrameStrata() == F:GetFrameStrata(), "not under the window")
local p, _, _, x = F:GetPoint(1)
local room = 16 + 450 + 8
if room + F:GetWidth() <= UIParent:GetWidth() then
    assert(p == "TOPLEFT" and x == room, "beside it: " .. tostring(x))
end
assert(NS.ReservedBy(900001)[1] == nil, "trying on reserves nothing")
-- hidden with the interface: nothing changes; closed: its own layer, the window at its place
d.scripts.OnHide(d)
assert(d:GetFrameStrata() == F:GetFrameStrata())
d:Hide()
assert(d:GetFrameStrata() == "MEDIUM" and F:GetPoint(1) == home, "all back")

-- Ctrl-click on the row; a plain click there does nothing, the action still reserves
r:Click()
assert(#tried == 1, "a plain click on the row")
IsControlKeyDown = function() return true end
r:Click()
assert(#tried == 2, "Ctrl-click")
IsControlKeyDown = function() return false end
r.act:Click()
assert(NS.ReservedBy(900001)[1] == "Vuloo")

-- Shift on the icon links as on the row
IsShiftKeyDown = function() return true end
STUB.inserted = nil
r.icon:Click()
assert(#tried == 2 and STUB.inserted, "Shift links")
IsShiftKeyDown = function() return false end

-- the tooltip names it, not for a ring, which opens nothing
local lines = {}
local add = GameTooltip.AddLine
GameTooltip.AddLine = function(self, text, ...) lines[#lines + 1] = text; return add(self, text, ...) end
r.icon:GetScript("OnEnter")(r.icon)
assert(table.concat(lines, "\n"):find("Anprobe", 1, true), "the hint")
r = row(900002)
lines = {}
r.icon:GetScript("OnEnter")(r.icon)
assert(not table.concat(lines, "\n"):find("Anprobe", 1, true), "no hint for a ring")
r.icon:Click()
assert(#tried == 2, "a ring opens nothing")
print("sr try on ok")
