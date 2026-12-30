-- The main window's slow pages (F-335): each gets its look back however the others came between. And the small finds of
-- the same audit: module names and rows of the page Amisia-Versionen, greyed buttons with a tooltip, picker and settings search.
STUB.class, STUB.level, STUB.faction = "PRIEST", 60, "Horde"
local now = 0
_G.debugprofilestop = function() return now end
local frames, after = {}, C_Timer.After
C_Timer.After = function(s, fn) if s == 0 then frames[#frames + 1] = fn else after(s, fn) end end
local function frame() local l = frames; frames = {}; for _, fn in ipairs(l) do fn() end end
local function run() local n = 0; while #frames > 0 and n < 500 do frame(); n = n + 1 end end

---------------------------------------------------------------------------
-- Three slow pages, in every order, left after a few frames
---------------------------------------------------------------------------
local round = 0
for _, order in ipairs({ { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } }) do
    for wait = 0, 3 do
        round = round + 1
        local keys = {}
        for i = 1, 3 do
            local kept, key = 0, ("slow%d_%d"):format(round, i)
            keys[i] = key
            NS.RegisterPanel{ key = key, label = key, group = "raid", order = 98,
                create = function(parent) return CreateFrame("Frame", nil, parent) end,
                prepare = function() while kept < 2 do now = now + 10; kept = kept + 1; NS.Pause() end end,
                refresh = function() end }
        end
        for _, i in ipairs(order) do NS.ShowPage(keys[i]); for _ = 1, wait do frame() end end
        for _, i in ipairs(order) do
            NS.ShowPage(keys[i]); run()
            assert(NS.PageFrame(keys[i]):GetAlpha() == 1, keys[i] .. " is seen")
            assert(not (AmisiaFrame.wait and AmisiaFrame.wait:IsShown()), "no waiting line left")
        end
    end
end
-- the building of a page without prepare is not charged to the next slow one
NS.ShowPage("about"); run()
assert(not AmisiaFrame.began, "forgotten after its own refresh")

---------------------------------------------------------------------------
-- Amisia-Versionen
---------------------------------------------------------------------------
local function modules(m)
    local r = { name = "Kim Eisherz", v = NS.VERSION, m = m, flags = "-", where = "guild", at = time() }
    r.mods = NS.VersionModuleKeys(r)
    for _, l in ipairs(NS.VersionsTooltipLines(r)) do if l[1]:find("Modul", 1, true) then return l[1], #r.mods end end
end
local line, n = modules("rgdtqcpa")
assert(n == #NS.MODULE_ADDONS and select(2, line:gsub(", ", "")) == n - 1, "every module named: " .. line)
assert(modules("rpa"):find("Berufe, Auras", 1, true), "never \"keine\" for these two")

local me = NS.UnitFullName("player")
STUB.raid = true
STUB.roster = { { name = me, class = "PRIEST" }, { name = "Kim Eisherz", class = "MAGE" }, { name = "Lia Weide", class = "DRUID" } }
STUB.fire("GROUP_ROSTER_UPDATE")
assert(NS.VersionAsk("raid")); STUB.tick(12)
local function has(name) for _, r in ipairs(NS.VersionsPageRows()) do if r.name == name then return true end end return false end
assert(has("Lia Weide") and not has("Tom Berg"))
STUB.roster[3] = { name = "Tom Berg", class = "ROGUE" }
STUB.fire("GROUP_ROSTER_UPDATE"); STUB.tick(3)
assert(has("Tom Berg") and not has("Lia Weide"), "another raider in the same place")

---------------------------------------------------------------------------
-- Greyed links and buttons still say why
---------------------------------------------------------------------------
local on = {}
local create = CreateFrame
CreateFrame = function(...)
    local f = create(...)
    f.SetMotionScriptsWhileDisabled = function(self, v) on[self] = v end
    return f
end
local W = NS.W
for _, b in ipairs({ W.Link(UIParent, "x"), W.TabCheck(UIParent, "x"), W.FramedLink(UIParent, "x"), W.Button(UIParent, "x") }) do
    assert(on[b] == true, "tooltip while greyed")
end
CreateFrame = create

---------------------------------------------------------------------------
-- Umlauts: the picker's filter and the settings' search
---------------------------------------------------------------------------
local pick = W.Picker(UIParent, 100)
pick:SetValues({ { value = 1, text = "Öl der Magie" }, { value = 2, text = "Stoff" } })
pick:Open()
AmisiaPicker.filter:SetText("öl"); AmisiaPicker:Fill(false)
assert(#AmisiaPicker.shown == 1 and AmisiaPicker.shown[1].value == 1, "Ö and ö")
AmisiaPicker:Hide()
local it = { key = "x.y", label = "Würfel-Fenster", values = { { 1, "Größe" } } }
assert(NS.SettingHits(it, "wurfel") and NS.SettingHits(it, "würfel") and NS.SettingHits(it, "grosse"), "as the window's search")
assert(not NS.SettingHits(it, "raid"))

---------------------------------------------------------------------------
-- Duelle: the first click on "Siegrate" (the board's own order) turns it round
---------------------------------------------------------------------------
NS.ShowPage("duels"); run()
local d = AmisiaDB.settings.window.duels
d.sort, d.desc = nil, nil
NS.PageFrame("duels").boardHeads.rate:Click()
assert(d.sort == "rate" and d.desc == true or d.sort == nil and d.desc == true, "turned round")
