--[[preload
-- the world's frame, as the client has it before the addons load
WORLD = {}
WorldFrame = CreateFrame("Frame", "WorldFrame")
WorldFrame.HookScript = function(_, script, fn) if script == "OnMouseDown" then WORLD[#WORLD + 1] = fn end end
]]
-- The levelling window beside the profession window (UI/LevelWindow.lua, F-376): it opens with an own profession that has a way, right of the client
-- window's outer tabs, follows the rank and the bags, goes with the window, the client's overview, a profession without a way, somebody else's window
-- and the switch; its x keeps it away until the profession window opens anew; place and folded are kept; the button crafts one series per click (F-379).
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
local LW, R, Pr = NS.LevelWindow, NS.ProfRoute, NS.Prof
local me = NS.UnitFullName("player")
local ranks, open, linked, opened = { [197] = { 1, 75 }, [182] = { 1, 75 } }, 0, false, {}
local crafted, recasts, casting, anvil = {}, 0, false, true
GetProfessions = function() return 1, 2 end
GetProfessionInfo = function(i) local s = i == 1 and 197 or 182 return "x", 1, ranks[s][1], ranks[s][2], 0, 0, s end
C_TradeSkillUI = { GetBaseProfessionInfo = function() return { professionID = open, skillLevel = 1, maxSkillLevel = 75 } end,
    IsTradeSkillLinked = function() return linked end, GetAllRecipeIDs = function() return { 2963, 2393 } end,
    GetRecipeInfo = function(id) return { recipeID = id, learned = true } end, OpenRecipe = function(id) opened[#opened + 1] = id end,
    CraftRecipe = function(id, n) crafted[#crafted + 1] = { id, n } end, GetRemainingRecasts = function() return recasts end,
    GetRecipeRequirements = function() return { { name = "Amboss", met = anvil, type = 0 } } end }
UnitCastingInfo = function() if casting then return "x", "x", 1, 0, 0, true, "id", false, 1 end end
local bags = {}
C_Item.GetItemCount = function(item) return bags[item] or 0 end
STUB.item(2589, "Leinenstoff", 1)
STUB.item(2320, "Grober Faden", 1)
-- the client's window: 700 wide at 100, a tab of 40 over its right edge
local host = CreateFrame("Frame", "ProfessionsFrame", UIParent)
host.GetRight = function() return 800 end
local tab = CreateFrame("Frame", nil, host)
tab.GetRight = function() return 840 end
tab:Show()
host.ProfessionsOverviewTab, host.rightProfessionTabs = tab, {}
local function show(skill)
    open = skill
    host:Show()
    STUB.fire("TRADE_SKILL_SHOW")
    STUB.tick(1)
    STUB.tick(1)
end
local function close(keepHost)
    open = 0
    if not keepHost then host:Hide() end
    STUB.fire("TRADE_SKILL_CLOSE")
    STUB.tick(1)
end
AmisiaDB.settings.levelWindow = nil

show(197)
local F = LW.Frame()
assert(F and F:IsShown() and has(F:GetTitleText():GetText(), "Schneiderei leveln"), "it opens with tailoring")
assert(F.rank:GetText() == "Rang 1 / 75" and has(F.label:GetText(), "Es fehlt Material"), F.label:GetText())
local p = F.points.TOPLEFT
assert(p and p.rel == host and p.relPoint == "TOPRIGHT" and p.x == 40 + NS.Theme.LEVELWIN.GAP, "beside the outer tab, not on it")
assert(F.rows[1]:IsShown() and has(F.rows[1].name:GetText(), "Leinenstoff") and has(F.rows[1].have:GetText(), "0 / "), F.rows[1].have:GetText())
-- the bags fill: the step follows, the button shows the recipe in the client's window and nothing else
bags[2589], bags[2320] = 500, 500
STUB.fire("BAG_UPDATE_DELAYED")
STUB.tick(1)
assert(has(F.label:GetText(), "Zuerst") and F.act:IsShown() and has(F.act:GetText(), " herstellen") and F.act:IsEnabled(), F.act:GetText())
-- nothing is crafted before the click; the click crafts the whole series, its number is the button's
assert(#crafted == 0, "crafted by itself")
local many = NS.LevelStep.Crafts(LW.StateNow())
assert(many > 1 and F.act:GetText() == many .. " herstellen", F.act:GetText())
F.act:Click()
assert(#opened == 0 and #crafted == 1 and crafted[1][1] == 2963 and crafted[1][2] == many, "one series")
F.act:Click()
assert(#crafted == 1, "a second click at once starts nothing")
casting, recasts = true, many - 1
STUB.fire("TRADE_SKILL_CRAFT_BEGIN", 2963)
STUB.tick(0.5)
assert(F.act:GetText() == "Stellt her, noch " .. many and not F.act:IsEnabled(), F.act:GetText())
casting, recasts = true, 1
STUB.tick(0.6)
STUB.tick(0.6)
assert(F.act:GetText() == "Stellt her, noch 2", F.act:GetText())
-- between two pieces it stays; the end of the series gives the button back, with no click of its own nothing goes on
casting = false
STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
STUB.tick(0.4)
assert(not F.act:IsEnabled(), "still crafting")
recasts = 0
STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
STUB.tick(0.5)
assert(F.act:IsEnabled() and has(F.act:GetText(), " herstellen") and #crafted == 1, F.act:GetText())
-- the end nobody told of
casting = true
STUB.tick(0.6)
STUB.tick(0.6)
assert(not F.act:IsEnabled())
casting = false
for _ = 1, 5 do STUB.tick(0.6) end
assert(F.act:IsEnabled(), "given back by itself")
-- no anvil near: said, nothing to click; there again once one stands at it, without an event
anvil = false
for _ = 1, 3 do STUB.tick(0.6) end
assert(has(F.note:GetText(), "Dir fehlt noch: Amboss") and not F.act:IsEnabled(), F.note:GetText())
anvil = true
for _ = 1, 3 do STUB.tick(0.6) end
assert(F.act:IsEnabled() and not has(F.note:GetText(), "Amboss"))
-- not in a fight; fewer pieces in the bags than a moment ago: as many as are there
_G.InCombatLockdown = function() return true end
F.act:Click()
assert(#crafted == 1, "in a fight")
_G.InCombatLockdown = function() return false end
bags[2589] = 6
F.act:Click()
assert(#crafted == 2 and crafted[2][2] == 3, "counted at the click: " .. crafted[2][2])
bags[2589] = 500
STUB.fire("PLAYER_STARTED_MOVING")
for _ = 1, 3 do STUB.tick(0.6) end
-- a click into the world goes on, but only after the button, never while something is cast, and no more once one moved, fought or switched it off
local function world(button) for _, fn in ipairs(WORLD) do fn(WorldFrame, button or "LeftButton") end end
world()
assert(#crafted == 2 and not F.note:IsShown(), "not before the button")
F.act:Click()
assert(#crafted == 3)
world()
assert(#crafted == 3, "still crafting")
STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
world()
assert(#crafted == 3, "the step on show is still the last one")
STUB.tick(0.5)
assert(has(F.note:GetText(), "Klick in die Spielwelt"), F.note:GetText())
world("RightButton")
assert(#crafted == 3, "the right button turns the camera")
world()
assert(#crafted == 4, "it goes on")
STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
STUB.tick(0.5)
NS.Set("prof.levelGo", false)
world()
assert(#crafted == 4, "switched off")
NS.Set("prof.levelGo", true)
STUB.fire("UNIT_SPELLCAST_INTERRUPTED", "target")
world()
assert(#crafted == 5, "somebody else's cast")
for _, event in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_REGEN_DISABLED", "UNIT_SPELLCAST_INTERRUPTED" }) do
    STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
    STUB.tick(0.5)
    local n = #crafted
    if n > 5 then world() end
    STUB.fire(event, "player")
    STUB.tick(0.5)
    n = #crafted
    world()
    assert(#crafted == n and not F.note:IsShown(), event)
    for _ = 1, 3 do STUB.tick(0.6) end
    F.act:Click()
    assert(#crafted == n + 1)
end
STUB.fire("PLAYER_STARTED_MOVING")
STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
STUB.tick(0.5)
-- where the client can end a series, it is longer and ended at the rank; a client that refuses is asked once
do
    local C, LS = C_TradeSkillUI, NS.LevelStep
    local keep, stops, refuse = LS.State, 0, false
    C.StopRecipeRepeat = function() stops = stops + 1 if not refuse then recasts = 0 end end
    LS.State = function(...)
        local s = keep(...)
        s.recipe = { spell = 2963, item = 2996, yellow = 0, grey = 100 }
        s.kind, s.to, s.times, s.parts, s.action = "craft", ranks[197][1] + 3, 4, { { item = 2589, n = 1 } }, { kind = "craft", spell = 2963 }
        return s
    end
    local function series()
        STUB.fire("BAG_UPDATE_DELAYED")
        for _ = 1, 3 do STUB.tick(0.6) end
        local n = #crafted
        F.act:Click()
        assert(#crafted == n + 1, "a series")
        recasts = crafted[n + 1][2] - 1
        for _ = 1, 3 do
            ranks[197][1] = ranks[197][1] + 1
            STUB.fire("SKILL_LINES_CHANGED")
            STUB.tick(0.2)
        end
        local many = crafted[n + 1][2]
        recasts = 0
        STUB.fire("UPDATE_TRADESKILL_CAST_STOPPED", false)
        STUB.tick(0.5)
        return many
    end
    local long = series()
    assert(stops == 1, "ended at the rank: " .. stops)
    assert(long > 3, "long enough for bad luck: " .. long)
    ranks[197][1], refuse = 1, true
    series()
    assert(stops == 2, "tried again: " .. stops)
    ranks[197][1] = 1
    local short = series()
    assert(stops == 2 and short < long, "refused once: short series, no more asking " .. short .. " " .. long)
    LS.State, C.StopRecipeRepeat = keep, nil
    ranks[197][1] = 1
    STUB.fire("SKILL_LINES_CHANGED")
    for _ = 1, 3 do STUB.tick(0.6) end
end
-- many changes at once: at most every third of a second
local runs, get = 0, R.Get
R.Get = function(...) runs = runs + 1 return get(...) end
for _ = 1, 20 do STUB.fire("BAG_UPDATE_DELAYED") end
STUB.tick(0.4)
assert(runs <= 2, "one refresh for twenty changes: " .. runs)
R.Get = get
-- a skill point
ranks[197][1] = 2
STUB.fire("SKILL_LINES_CHANGED")
STUB.tick(1)
assert(F.rank:GetText() == "Rang 2 / 75", F.rank:GetText())
-- the way counts at the merchant while the window shows it, no more after the x
assert(#R.Opened() == 1, "counts")
F.CloseButton:Click()
assert(not F:IsShown() and #R.Opened() == 0, "closed by hand")
STUB.fire("BAG_UPDATE_DELAYED")
STUB.tick(1)
assert(not F:IsShown(), "it stays away")
-- another profession and back in the same window: still away; the window closed and opened: there again
close(true)
show(197)
assert(not F:IsShown(), "the client's window never closed")
close()
show(197)
assert(F:IsShown(), "a new visit")
-- the overview (the same client window without an open profession), a profession without a way, a linked one
close(true)
assert(host:IsShown() and not F:IsShown(), "not on the overview")
show(182)
assert(not F:IsShown(), "gathering has no way")
linked = true
show(197)
assert(not F:IsShown(), "somebody else's")
linked = false
close()
-- the overview while the client keeps the trade skill open behind it: gone, and back with the profession; closed by its x and the
-- client's window closed from the overview (no event tells it): the next visit shows it again
local page = CreateFrame("Frame", nil, host)
host.BookPage = page
page:Hide()
show(197)
assert(F:IsShown())
page:Show()
STUB.tick(1)
STUB.tick(1)
assert(not F:IsShown(), "over the overview")
page:Hide()
STUB.tick(1)
STUB.tick(1)
assert(F:IsShown(), "back")
F.CloseButton:Click()
page:Show()
close(true)
host:Hide()
STUB.tick(1)
STUB.tick(1)
page:Hide()
show(197)
assert(F:IsShown(), "a new visit after closing from the overview")
close()
-- no flicker: the client closes one and opens the next at once
show(197)
local hides = 0
F:HookScript("OnHide", function() hides = hides + 1 end)
STUB.fire("TRADE_SKILL_CLOSE")
STUB.fire("TRADE_SKILL_SHOW")
STUB.tick(1)
assert(F:IsShown() and hides == 0, "hidden " .. hides)
-- the place after a drag, and folded, are kept; the x of the bar as the window's
F:ClearAllPoints()
F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 50, -60)
F.scripts.OnDragStop(F)
local st = AmisiaDB.settings.levelWindow
assert(st.point == "TOPLEFT" and st.x == 50 and st.y == -60, tostring(st.point))
F.minBtn:Click()
assert(st.folded and not F:IsShown() and F.mini:IsShown() and has(F.mini.page:GetText(), "2 / 75"), F.mini.page:GetText())
close()
assert(not F.mini:IsShown(), "the bar goes with the window")
show(197)
assert(F.mini:IsShown() and not F:IsShown(), "still folded")
F.mini:Click()
assert(F:IsShown() and not st.folded and not F.mini:IsShown())
close()
show(197)
assert(F.points.TOPLEFT.rel == UIParent and F.points.TOPLEFT.x == 50, "at its place")
NS.ResetLevelWindowPosition()
assert(st.point == nil and F.points.TOPLEFT.rel == host, "back beside the window")
-- in a fight it stays with the last state and says so
_G.InCombatLockdown = function() return true end
ranks[197][1] = 3
STUB.fire("SKILL_LINES_CHANGED")
STUB.tick(1)
assert(F:IsShown() and has(F.note:GetText(), "Rechnet nach dem Kampf weiter"), F.note:GetText())
_G.InCombatLockdown = function() return false end
STUB.fire("PLAYER_REGEN_ENABLED")
STUB.tick(1)
assert(F.rank:GetText() == "Rang 3 / 75" and not F.note:IsShown())
-- another recipe, the whole way
local first = LW.StateNow().recipe.spell
F.other:Click()
STUB.tick(1)
assert(Pr.RouteSkip()[first] and (not LW.StateNow().recipe or LW.StateNow().recipe.spell ~= first), "planned without it")
Pr.SetRouteSkip(first, false)
F.whole:Click()
assert(NS.CurrentPage() == "professions" and NS.PageFrame("professions").routeView:IsShown(), "Berufe > Leveln")
-- the switch
NS.Set("prof.levelWindow", false)
STUB.tick(1)
assert(not F:IsShown(), "off")
NS.Set("prof.levelWindow", true)
STUB.tick(1)
assert(F:IsShown())
-- the top reached while it is open is said, a profession already there opens nothing
ranks[197] = { 300, 300 }
STUB.fire("SKILL_LINES_CHANGED")
STUB.tick(1)
assert(F:IsShown() and has(F.label:GetText(), "Geschafft"), F.label:GetText())
close()
AmisiaDB.prof.chars[me][197] = nil   -- its list never read: not even "Amisia rechnet ..."
local shows = 0
F:HookScript("OnShow", function() shows = shows + 1 end)
show(197)
assert(not F:IsShown() and shows == 0, "nothing to level")
close()
-- without the client's window under that name: in the middle, working all the same
ranks[197] = { 1, 75 }
_G.ProfessionsFrame = nil
show(197)
assert(F:IsShown() and F.points.CENTER, "without the window's name")
print("level window ok")
