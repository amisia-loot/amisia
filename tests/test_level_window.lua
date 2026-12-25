-- The levelling window beside the profession window (UI/LevelWindow.lua, F-376): it opens with an own profession that has a way, right of the client
-- window's outer tabs, follows the rank and the bags, goes with the window, the client's overview, a profession without a way, somebody else's window
-- and the switch; its x keeps it away until the profession window opens anew; place and folded are kept; the button only shows the recipe.
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
local LW, R, Pr = NS.LevelWindow, NS.ProfRoute, NS.Prof
local me = NS.UnitFullName("player")
local ranks, open, linked, opened = { [197] = { 1, 75 }, [182] = { 1, 75 } }, 0, false, {}
GetProfessions = function() return 1, 2 end
GetProfessionInfo = function(i) local s = i == 1 and 197 or 182 return "x", 1, ranks[s][1], ranks[s][2], 0, 0, s end
C_TradeSkillUI = { GetBaseProfessionInfo = function() return { professionID = open, skillLevel = 1, maxSkillLevel = 75 } end,
    IsTradeSkillLinked = function() return linked end, GetAllRecipeIDs = function() return { 2963, 2393 } end,
    GetRecipeInfo = function(id) return { recipeID = id, learned = true } end, OpenRecipe = function(id) opened[#opened + 1] = id end,
    CraftRecipe = function() error("Amisia never crafts") end }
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
assert(has(F.label:GetText(), "Zuerst") and F.act:IsShown() and F.act:GetText() == "Im Berufsfenster zeigen", F.label:GetText())
F.act:Click()
assert(#opened == 1 and opened[1] == 2963, "the recipe chosen")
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
