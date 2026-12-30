-- Audit 2026-12-30: the shopping tour. The merchant sells what the alts do not bring, no more, also after a part of it; a mailbox opened again at once still
-- counts what comes out; the line at the start comes also when a second look takes the place of the first.
local TR, R, Pr, N, A, LW = NS.ProfTour, NS.ProfRoute, NS.Prof, NS.ProfNeeds, NS.AhPrices, NS.LevelWindow
local function has(text, part) return type(text) == "string" and text:find(part, 1, true) ~= nil end
dofile(ADDON_DIR .. "/../tests/route_fixture.lua")
NS.PROFESSIONS.SVC = { A = "1453:6000:7000:A", B = "1453:6300:8000:A", M = "1453:3600:6900:A" }
NS.PROFESSIONS.IT = ""
Pr._reset()
R._reset()
local SKILL, LINEN, THREAD = 197, 2589, 2320
STUB.item(LINEN, "Leinenstoff", 1)
STUB.item(THREAD, "Grober Faden", 1)
local rank, max, known = 1, 75, { [2963] = true, [2393] = true }
Pr.Rank = function(skill) if skill == SKILL then return rank, max end end
Pr.Own = function() return { { skill = SKILL, rank = rank, max = max } } end
Pr.Known = function(spell, skill) if skill == SKILL then return known[spell] == true end end
local bags, bank, clock, now = {}, {}, 1000, 1800000000
C_Item.GetItemCount = function(item, withBank) return (bags[item] or 0) + (withBank and bank[item] or 0) end
Pr.Count = function(item) return (bags[item] or 0) + (bank[item] or 0) end
time = function() return now end
A.Price = function(item) if item == LINEN then return 40, 0 end end
A.Stamp = function() return 1 end
local points, target = {}, { map = 1429, x = 0.1, y = 0.2, label = "Davor" }
NS.MapTarget = function() return target end
NS.MapSetPoint = function(p, label) target = { map = p.map, x = p.x, y = p.y, label = label } points[#points + 1] = label return true end
NS.MapClearTarget = function() target = nil end
NS.MapNearest = function(list) return list[1] end
local function settle() STUB.fire("BAG_UPDATE_DELAYED") for _ = 1, 12 do clock = clock + 0.2 STUB.tick(0.2) end end
local function keys() local out = {} for _, s in ipairs(TR.Plan().stops) do out[#out + 1] = s.key end return table.concat(out, " ") end
-- the merchant
local gold, wares, spent, calls = 1000000, {}, 0, 0
GetMerchantNumItems = function() return #wares end
GetMerchantItemLink = function() return nil end
GetMerchantItemID = function(i) return wares[i] and wares[i][1] end
C_MerchantFrame = { GetItemInfo = function(i) return { price = wares[i][2], stackCount = 1, numAvailable = -1, hasExtendedCost = false, isPurchasable = true } end }
GetMerchantItemMaxStack = function() return 200 end
GetMoney = function() return gold end
BuyMerchantItem = function(i, n) calls = calls + 1 spent = spent + n * wares[i][2] bags[wares[i][1]] = (bags[wares[i][1]] or 0) + n end
local function merchant(list)
    wares, calls = list, 0
    STUB.fire("MERCHANT_SHOW")
    settle()
    STUB.fire("MERCHANT_CLOSED")
    settle()
end

local alt = 5
R.Twinks = function(item) return item == THREAD and alt or 0 end
bags[LINEN] = 5000
assert(TR.Start(SKILL))
settle()
local need = TR.Plan().need[THREAD]
assert(TR.Plan().buy[THREAD].n == need - 5)
-- two of them come from elsewhere, then the merchant: before the next look the amount goes by the bags
bags[THREAD] = 2
merchant({ { THREAD, 10 } })
assert(bags[THREAD] == need - 5, ("%d of %d"):format(bags[THREAD], need))
merchant({ { THREAD, 10 } })
assert(calls == 0 and bags[THREAD] == need - 5, "the rest is the alt's")
-- the alt sent it: on its way, still nothing to buy
alt = 0
settle()
assert(TR.Mail(THREAD) == 5 and TR.Current().key == "mail")
merchant({ { THREAD, 10 } })
assert(calls == 0)

-- the mailbox closed and opened again within the second
STUB.fire("MAIL_SHOW")
STUB.fire("MAIL_CLOSED")
STUB.tick(0.2)
STUB.fire("MAIL_SHOW")
settle()
bags[THREAD] = need
settle()
assert(TR.Mail(THREAD) == 0 and not TR.Active(), "taken out: " .. TR.Mail(THREAD))
STUB.fire("MAIL_CLOSED")
settle()
-- closed for good: a fuller bag is no mail
STUB.fire("AUCTION_HOUSE_SHOW")
STUB.fire("COMMODITY_PURCHASED", LINEN, 40)
STUB.fire("AUCTION_HOUSE_CLOSED")
STUB.fire("MAIL_SHOW")
STUB.fire("MAIL_CLOSED")
settle()
bags[LINEN] = bags[LINEN] + 40
settle()
assert(TR.Mail(LINEN) == 40)
AmisiaDB.prof.lists = nil

-- a look over several frames, and another one before it is done
bags = {}
settle()
local run, jobs = NS.Slices.Run, {}
NS.Slices.Run = function(name, id, work, done, alive)
    if name ~= "proftour" then return run(name, id, work, done, alive) end
    jobs[name] = { work, done }   -- as the real one: the later look's work and done take the place of the first's
    return false
end
STUB.messages = {}
assert(TR.Start(SKILL))
TR.Refresh()
jobs.proftour[1]()
jobs.proftour[2]()
NS.Slices.Run = run
local told = 0
for _, m in ipairs(STUB.messages) do if has(m, "Einkaufstour für") and has(m, "Halte") then told = told + 1 end end
assert(told == 1, "said once: " .. told)
TR.Refresh()
settle()
for _, m in ipairs(STUB.messages) do if has(m, "Halte") then told = told - 1 end end
assert(told == 0, "and not at the next look")
TR.Stop()
print("audit profroute tour ok")
