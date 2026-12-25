-- Migration 14 (F-371, D-282): what the removed website had handed over stays as the addon's own data, its marks go: the pasted
-- standings become the carry (nothing counts twice), its loot prio own entries (a newer own one stays), the alt list as it is, the
-- pasted guild wishes and the export marks go; another guild's parked data too; no raid falls out of the archive with the update.
local step = NS.MIGRATIONS[14]
assert(type(step) == "function")
local function prio(name) return { { k = "p", name = name } } end
local sessions = {}
for i = 1, 73 do sessions[i] = { id = "s" .. i } end
local db = {
    sessions = sessions, exported = { s1 = { h = "x", at = 1 } }, exportedBank = 5, exportedNeeds = 6,
    alts = { date = "2026-10-06", n = 1, list = { { alt = "Bob", main = "Anna" } } },
    bis = { v = 1, chars = {}, guild = { game = "forever", list = {} } },
    points = { site = { sys = "dkp", asOf = 100, date = "2026-10-08", cfg = { pub = 1, decay = 10 }, list = { anna = { name = "Anna", a = 50, b = 0 } },
                        raids = { ["1-533"] = true }, keys = { ["2026-10-01:533"] = true }, ids = { aaaaaaaaaaaa = true } },
               adj = { { id = "bbbbbbbbbbbb", name = "Anna", n = 5, pool = "D", t = 200, reason = "x", by = "y" } } },
    prio = { site = { by = "Vuloo", list = { [1] = { at = 10, note = "", prio = prio("Anna") }, [2] = { at = 10, note = "", prio = prio("Bob") }, [3] = { at = 9, note = "", prio = {} }, [4] = { at = 9, note = "", prio = {} } } },
             shared = { from = "x", list = { [4] = { at = 5, note = "", prio = prio("Alt") } } },
             edits = { [2] = { at = 20, by = "z", note = "", prio = prio("Chorf") } } },
    guildData = { v = 1, cur = "A", parked = { B = { at = 1, data = { exportedBank = 1, points = { site = { sys = "epgp", asOf = 7, list = { kim = { name = "Kim", a = 9, b = 3 } } } } } } } },
    settings = { wishes = { award = false }, record = { exportWarn = false }, bis = { view = "guild" } },
}
step(db)
assert(db.exported == nil and db.exportedBank == nil and db.exportedNeeds == nil and db.bis.guild == nil and db.settings.wishes == nil)
assert(db.settings.record.exportWarn == nil and db.settings.bis.view == nil)
assert(db.settings.record.keepSessions == 80, "73 raids stay: " .. tostring(db.settings.record.keepSessions))
assert(db.settings.points.pub == true, "shown to all as before")
assert(db.points.site == nil and db.points.base.dkp.list.anna.a == 50 and db.points.base.dkp.raids["1-533"] and db.points.base.ids.aaaaaaaaaaaa)
assert(db.prio.site == nil and db.prio.edits[1].prio[1].name == "Anna" and db.prio.edits[1].by == "Vuloo", "taken over")
assert(db.prio.edits[2].prio[1].name == "Chorf" and db.prio.edits[3] == nil, "the newer own entry stays, a cleared one does not come back")
assert(db.prio.edits[4] and #db.prio.edits[4].prio == 0, "a cleared one still hides the raid's older entry")
assert(#db.alts.list == 1)
local b = db.guildData.parked.B.data
assert(b.exportedBank == nil and b.points.site == nil and b.points.base.epgp.list.kim.b == 3)
-- once more, and an empty file: nothing happens
step(db)
assert(db.points.base.dkp.list.anna.a == 50 and db.settings.record.keepSessions == 80)
step({}); step({ settings = {}, points = "x", prio = 3, guildData = { parked = "y" } })

-- the standings read the carry: the corrections come on top, the raid the site had does not count again
NS.Set("ui.view", "officer")
NS.Set("points.system", "dkp")
AmisiaDB.points = db.points
AmisiaDB.sessions = { { id = "1-533", date = "2026-10-01", instanceID = 533, start = 50, members = { Anna = { class = "PRIEST" } }, kills = {}, bench = {},
    awards = {}, gone = {}, loot = {}, items = {}, drops = {}, points = { sys = "dkp", cfg = { raid = 10, time = 0 }, charges = {} } } }
NS.Fire("DATA_CHANGED")
assert(NS.PointsOf("Anna").a == 55, "50 and the correction: " .. NS.PointsOf("Anna").a)
-- and that raid leaving the archive adds nothing either
NS.PointsKeepRaid(AmisiaDB.sessions[1])
AmisiaDB.sessions = {}
NS.Fire("DATA_CHANGED")
assert(NS.PointsOf("Anna").a == 55, tostring(NS.PointsOf("Anna").a))
