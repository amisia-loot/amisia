--[[preload
GetRealmName = function() return "Immerwacht" end
UnitGUID = function() return "Player-1-00000001" end
GetMoney = function() return 100 end
STUB.level = 60
STUB.bags = { [0] = { 6948 } }
local now = math.floor(time())
local function c(e) e.at, e.realm, e.faction, e.level = now, "Immerwacht", "A", 10; return e end
local far = {}
for i = 1, 9 do far[i] = (5000 + i) .. ":1" end
AmisiaDB = { chars = { v = 1, tipOther = "x", list = {
    ["Vulo Lager"] = c({ class = "WARRIOR", bank = "14047:40," .. table.concat(far, ",") }),
    ["Kim Eisherz"] = c({ class = "MAGE", bags = "14047:20" }),
} } }
]]
-- F-327 (user 2026-12-19: "nur wenn es kein Add-on macht"): another addon that names the owners of an item in its
-- tooltip goes first. Told by its lines, whichever addon it is and whether it writes before or after Amisia; remembered
-- over a login; Amisia's lines come back once the other says nothing any more.
local I = NS.CharItems
STUB.item(14047, "Runenstoff", 1)
for i = 5001, 5009 do STUB.item(i, "Ding " .. i, 1) end
STUB.fire("PLAYER_ENTERING_WORLD", true, false)
STUB.tick(8)
assert(AmisiaDB.chars.tipOther == nil, "a bad saved value goes")

-- a tooltip with real lines
local lines, owner = {}, nil
local tip = CreateFrame("GameTooltip", "ProbeTip")
tip.GetName = function() return "ProbeTip" end
tip.NumLines = function() return #lines end
tip.GetOwner = function() return owner end
local function put(a, b, ...)
    lines[#lines + 1] = { a, b, ... }
    for side, s in pairs({ Left = a, Right = b or "" }) do
        _G["ProbeTipText" .. side .. #lines] = { GetText = function() return s end, IsShown = function() return true end }
    end
end
tip.AddLine = function(_, s, ...) put(s, nil, ...) end
tip.AddDoubleLine = function(_, a, b, ...) put(a, b, ...) end
-- shows item; before and after: the lines { left, right } other addons write around Amisia's. Returns whether Amisia's
-- owner lines stand in it.
local function show(id, before, after)
    if tip.scripts.OnTooltipCleared then tip.scripts.OnTooltipCleared(tip) end
    lines = {}
    put("Item " .. id)
    put("Gegenstandsstufe 60")
    for _, l in ipairs(before or {}) do put(l[1], l[2]) end
    tip:Show()
    STUB.showTooltip(tip, STUB.items[id].link)
    for _, l in ipairs(after or {}) do put(l[1], l[2]) end
    STUB.tick(0.2)
    for _, l in ipairs(lines) do if l[1]:find("Deine Charaktere", 1, true) then return true end end
    return false
end

-- nobody else: Amisia's lines, also twice in a row; its own lines are nobody else's
for _ = 1, 3 do assert(show(14047), "Amisia shows the owners") end
assert(not I.OtherShows())
-- in blue, not grey (user 2026-12-19): the head line and the counts; the names keep their class colours
local blue = NS.Theme.CHARS.TIP
local head, row = lines[#lines - 2], lines[#lines - 1]
assert(head[1]:find("Deine Charaktere: 60", 1, true) and head[3] == blue[1] and head[5] == blue[3], "the head line is blue")
assert(row[1]:find("Vulo Lager", 1, true) and row[6] == blue[1] and row[8] == blue[3], "the counts are blue")
assert(blue[3] > blue[1] + 0.3, "a real blue")
-- lines that name a character but count nothing, or count something for nobody of ours
assert(show(14047, { { "<Hergestellt von Vulo Lager>" }, { "Verkaufspreis", "12 34" } }, { { "Anna Bergmann", "5" }, { "Kimono 3" } }))
assert(show(14047) and not I.OtherShows(), "no owner lines among them")

-- another addon writes after Amisia: both this once, then only the other
assert(show(14047, nil, { { "|cffc69b6dVulo Lager|r", "|cffffffffBank: 40|r" } }), "the first time both")
assert(I.OtherShows() and AmisiaDB.chars.tipOther == true, "remembered")
assert(not show(14047, nil, { { "|cffc69b6dVulo Lager|r", "Bank: 40" } }), "from then on only the other")
assert(not I.TipShows(14047), "and Amisia knows it says nothing")
assert(I.TipNames(14047)["Vulo Lager"], "the guild's line still leaves the own characters out")
-- kept over a login
NS.CharsLoaded(AmisiaDB)
assert(I.OtherShows(), "kept over a login")

-- the other is gone: after LIM.tipMisses different items in a row Amisia is back; one item again and again is one
for _ = 1, 10 do assert(not show(14047), "one item alone says too little") end
for i = 5001, 5000 + I.LIM.tipMisses - 2 do show(i) end
assert(I.OtherShows(), "not yet")
show(14047, nil, { { "Kim-Eisherz", "20" } })
for i = 5001, 5000 + I.LIM.tipMisses - 1 do show(i) end
assert(I.OtherShows(), "a line of the other starts the count again")
show(5009)
assert(not I.OtherShows() and show(14047), "back again")

-- an addon that writes before Amisia: never both. The first name alone counts too, with an icon and a colour
assert(not show(14047, { { "|TInterface\\Icons\\x:14:14|t |cnGREEN_FONT_COLOR:Vulo|r: 40" } }), "never both")
assert(I.OtherShows())
AmisiaDB.chars.tipOther = nil

-- a tooltip on Amisia's own pages: what the page writes under it is not another addon
owner = CreateFrame("Button", nil, CreateFrame("Frame", "AmisiaProbeFrame"))
owner.GetParent = function() return AmisiaProbeFrame end
AmisiaProbeFrame.GetName = function() return "AmisiaProbeFrame" end
assert(show(14047, nil, { { "Vulo Lager", "40 (Bank 40)" } }) and not I.OtherShows(), "the own pages teach nothing")
owner = nil

-- gone before every addon has written: no verdict
AmisiaDB.chars.tipOther = true
for i = 5001, 5009 do
    tip.scripts.OnTooltipCleared(tip)
    lines = {}; put("Item"); tip:Show()
    STUB.showTooltip(tip, STUB.items[i].link)
    tip:Hide()
    STUB.tick(0.2)
end
assert(I.OtherShows(), "a tooltip that closed at once says nothing")
AmisiaDB.chars.tipOther = nil

-- switched off: silent, whatever the others do
NS.Set("chars.tooltip", false)
assert(not show(14047))
NS.Set("chars.tooltip", true)
print("char tip other ok")
