-- A fresh list for every raid (user 2026-12-16): a soft-reserve list counts 14 hours after its import or its round's
-- start; then it goes aside (softresOld), nothing reads it, the page says so and can load it again.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
STUB.item(900001, "Kette des Frostes", 4)
local now = NS.ServerTime()
local function list(at)
    AmisiaDB.softres = { version = 3, date = "2026-12-15", byItem = { [900001] = { "Kim Eisherz" } }, times = {}, renamed = {},
        reminded = {}, raw = "", count = 1, src = "lines", notes = {}, classes = {}, plus = {}, hard = {}, at = at }
    NS.MigrateSoftRes(AmisiaDB)
end

-- 13 hours old: still the list
list(now - 13 * 3600)
assert(NS.SoftResExpireCheck() == false and AmisiaDB.softres ~= nil, "a raid over midnight keeps its list")
assert(NS.ReservedBy(900001)[1] == "Kim Eisherz")

-- 15 hours old: aside, nothing reads it
list(now - 15 * 3600)
assert(NS.SoftResExpireCheck() == true, "expired")
assert(AmisiaDB.softres == nil and AmisiaDB.softresOld and AmisiaDB.softresOld.count == 1, "set aside")
assert(#NS.ReservedBy(900001) == 0, "no SR from an old list")

-- the page says it and loads it again on purpose; then it counts from now
NS.ShowPage("softres")
local f = NS.PageFrame("softres")
NS.Refresh()
assert(has(f.state:GetText(), "ist abgelaufen") and f.restore:IsShown(), f.state:GetText())
f.restore:Click()
assert(AmisiaDB.softres and AmisiaDB.softresOld == nil and NS.ReservedBy(900001)[1] == "Kim Eisherz", "loaded again")
assert(NS.SoftResExpireCheck() == false, "it counts from now")
assert(not f.restore:IsShown(), "no link while a list is loaded")

-- a list without an import time: by its day
list(nil)
AmisiaDB.softres.at = nil
assert(NS.SoftResExpired(AmisiaDB.softres) == (date("%Y-%m-%d") ~= "2026-12-15"), "by the day")

-- an own running SR round is never set aside (it ends by itself after 12 h)
list(now - 20 * 3600)
AmisiaDB.softres.round = { id = now - 20 * 3600, key = "barrow", max = 2, open = true, none = {} }
assert(NS.SoftResExpired(AmisiaDB.softres) == false, "the own round stays")

-- a set-aside list older than a week goes for good at the next load
AmisiaDB.softres = nil
AmisiaDB.softresOld = { date = "2026-12-01", count = 1, list = { byItem = {}, at = now - 8 * 86400 } }
NS.MigrateSoftRes(AmisiaDB)
assert(AmisiaDB.softresOld == nil, "a week old: gone")
