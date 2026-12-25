-- F-373: guild orders help levelling and shopping: an order says what crafting it gives the crafter (a skill point for sure, often,
-- seldom), those stand first; the crafting list orders at once what no own character can craft (its recipes and the crafted
-- reagents they lack); and what the review of 2026-12-25 found: an order the requester no longer has is told as closed.
local GO, Pr = NS.GuildOrders, NS.Prof
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/prof_fixture.lua")
STUB.player = "Vulo Sturmwind"
STUB.instance = { name = "Durotar", type = "none", id = 0 }
STUB.guild = { { name = "Vulo Sturmwind", rank = 1, online = true }, { name = "Anna Amboss", rank = 3, online = true, class = "MAGE" },
    { name = "Bob Hammer", rank = 3, online = true } }
STUB.fire("GUILD_ROSTER_UPDATE")
local D = NS.DropsToday()
local r1, r2 = Pr.Recipe(2663), Pr.Recipe(3321)
local mine = { [164] = { rank = r2.yellow - 1, max = 300, day = D, known = { [2663] = true, [3321] = true } } }
AmisiaDB.prof = { chars = { ["Vulo Sturmwind"] = mine } }

---------------------------------------------------------------------------
-- the skill point
---------------------------------------------------------------------------
assert(GO.Gain(3321, "Vulo Sturmwind") == "orange", "below the yellow rank")
mine[164].rank = r2.green
assert(GO.Gain(3321, "Vulo Sturmwind") == "green")
mine[164].rank = 299
assert(GO.Gain(3321, "Vulo Sturmwind") == nil and GO.Gain(3321, "Niemand") == nil and GO.Gain(1, "Vulo Sturmwind") == nil, "grey, nobody, no recipe")
mine[164].rank = math.max(r1.grey, 1)
local t = math.floor(time())
local function o(spell, ago, by) return { rev = 1, spell = spell, n = 1, mats = "B", state = by and "T" or "O", by = by, at = t - ago, changed = t, seen = t } end
AmisiaDB.orders = { v = 1, own = {}, heard = { ["Anna Amboss"] = { a001 = o(2663, 900), a002 = o(3321, 10), a003 = o(2663, 5, "Vulo Sturmwind") } } }
if GO.Gain(3321, "Vulo Sturmwind") then
    local ids = {}
    for i, x in ipairs((GO.Others())) do ids[i] = x.id end
    assert(table.concat(ids, ",") == "a003,a002,a001", "at work first, then the skill point, then the oldest: " .. table.concat(ids, ","))
    NS.ShowProfessions("auftraege")
    local f, line = NS.PageFrame("professions"), nil
    for _, r in ipairs(f.orList.rows) do if r:IsShown() and r.item and r.item.order and r.item.order.id == "a002" then line = r.line:GetText() end end
    assert(has(line, "ein Skillpunkt"), line)
else
    error("the fixture's recipes: no rank where one is grey and the other is not")
end

---------------------------------------------------------------------------
-- ordering from the crafting list
---------------------------------------------------------------------------
AmisiaDB.orders = nil
mine[164].known = { [2663] = true }
Pr.QueueAdd(2663, 2)
assert(#GO.Wanted() == 0, "what the own character crafts is not ordered")
Pr.QueueAdd(3321, 30)
local want = GO.Wanted()
assert(#want == 1 and want[1].recipe.spell == 3321 and want[1].n == GO.LIM.nMax, "the unknown recipe, at most 20")
NS.ShowProfessions("schmied")
local f = NS.PageFrame("professions")
f.tabQueue:Click()
assert(f.orderQueue:IsShown(), "the button on the list")
f.orderQueue:Click()
local d = _G.AmisiaOrderDialog
assert(d and d:IsShown() and d.list:IsShown() and not d.count:IsShown() and has(d.list:GetText(), "20x "), "the list before it is sent")
NS.Set("orders.announce", false)
d.mats:SetValue("H")
d.note:SetText("danke")
STUB.chat = {}
d.ok:Click()
assert(not d:IsShown() and #STUB.chat == 0)
local own = GO.Mine()
assert(#own == 1 and own[1].spell == 3321 and own[1].n == 20 and own[1].mats == "H" and own[1].note == "danke", "the order")
assert(#GO.Wanted() == 0 and not f.orderQueue:IsShown(), "ordered once: the button goes")
-- the window for one recipe afterwards has its count again
d = NS.ShowOrderDialog(2663)
assert(d.count:IsShown() and not d.list:IsShown() and d.batch == nil and d:GetHeight() == NS.Theme.ORDERDLG.H, "one recipe again")
d:Hide()
-- one line in the guild chat for all of them; the cap of open orders ends the list
STUB.chat = {}
local n, why = GO.CreateAll({ { recipe = r1, n = 1 }, { recipe = r2, n = 2 }, { recipe = r1, n = 3 }, { recipe = r1, n = 4 }, { recipe = r1, n = 5 } }, "B", nil, true)
assert(n == 4 and has(why, "schon 5 offene"), tostring(n) .. " " .. tostring(why))
assert(#STUB.chat == 1 and has(STUB.chat[1].text, "Suche Hersteller: 1x") and #STUB.chat[1].text <= 255, "one chat line")

---------------------------------------------------------------------------
-- a step on an order that is long gone: told as closed, so it leaves the crafter's list
---------------------------------------------------------------------------
STUB.tick(5)
STUB.addon = {}
assert(GO.TakeStep("Bob Hammer", { "dead", "T" }) == false and GO.TakeStep("Bob Hammer", { "x", "T" }) == false)
STUB.tick(3)
local got
for _, m in ipairs(STUB.addon) do if m.target == "Bob Hammer" and has(m.text, "1OA\tdead\t") then got = m.text end end
assert(got and has(got, "\tX\t"), "the X by whisper: " .. tostring(got))
AmisiaDB.orders.heard["Anna Amboss"] = { dead = o(2663, 900) }
local fields = {}
for p in (got:gsub("^1OA\t", "") .. "\t"):gmatch("([^\t]*)\t") do fields[#fields + 1] = p end
assert(GO.Take("Anna Amboss", fields) == "closed" and AmisiaDB.orders.heard["Anna Amboss"] == nil, "a crafter's client drops it")
print("guild orders help ok")
