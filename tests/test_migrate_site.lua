-- Migration 14 (F-371, D-282): what the removed website had handed over stays as the addon's own data, its marks go: the pasted
-- standings become the start standing (nothing counts twice), its loot prio own entries (a newer own one stays), the alt list as it is, the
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
assert(db.points.site == nil and db.points.base.dkp.list.anna.a == 50 and db.points.base.dkp.asOf == 100 and db.points.adj[1].x == nil)
assert(db.prio.site == nil and db.prio.edits[1].prio[1].name == "Anna" and db.prio.edits[1].by == "Vuloo", "taken over")
assert(db.prio.edits[2].prio[1].name == "Chorf" and #db.prio.edits[3].prio == 0, "the newer own entry stays")
assert(db.prio.edits[4] and #db.prio.edits[4].prio == 0, "a cleared one still hides the raid's older entry")
assert(#db.alts.list == 1)
local b = db.guildData.parked.B.data
assert(b.exportedBank == nil and b.points.site == nil and b.points.base.epgp.list.kim.b == 3)
-- once more, and an empty file: nothing happens
step(db)
assert(db.points.base.dkp.list.anna.a == 50 and db.settings.record.keepSessions == 80)
step({}); step({ settings = {}, points = "x", prio = 3, guildData = { parked = "y" } })

-- the standings read the start standing: the corrections come on top, the raid the site had does not count again
NS.Set("ui.view", "officer")
NS.Set("points.system", "dkp")
AmisiaDB.points = db.points
AmisiaDB.sessions = { { id = "1-533", date = "2026-10-01", instanceID = 533, start = 50, members = { Anna = { class = "PRIEST" } }, kills = {}, bench = {},
    awards = {}, gone = {}, loot = {}, items = {}, drops = {}, points = { sys = "dkp", cfg = { raid = 10, time = 0 }, charges = {} } } }
NS.Fire("DATA_CHANGED")
assert(NS.PointsOf("Anna").a == 55, "50 and the correction: " .. NS.PointsOf("Anna").a)
-- and that raid leaving the archive adds nothing either
NS.PointsBook.Keep(AmisiaDB.sessions[1])
AmisiaDB.sessions = {}
NS.Fire("DATA_CHANGED")
assert(NS.PointsOf("Anna").a == 55, tostring(NS.PointsOf("Anna").a))

-- two guilds, each with a pasted standing: each one's raids stay its own; the settings and alts go to the guild in use, with the newest raid's time
do
    local function r(id, guild, start) return { id = id, guild = guild, date = "2026-10-0" .. id, instanceID = 533, start = start, members = {},
        awards = { { id = "aaaaaaaaaaa" .. id, name = "Anna", item = 1, t = start } }, points = { sys = "dkp", cfg = {}, charges = { ["aaaaaaaaaaa" .. id] = { p = "D", n = 50, at = start } } } } end
    local function site(asOf, held) return { site = { sys = "dkp", asOf = asOf, cfg = {}, list = { anna = { name = "Anna", a = 100, b = 0 } }, raids = held, keys = {}, ids = {} }, adj = {} } end
    local two = { sessions = { r("1", "A", 100), r("2", "B", 200) }, points = site(150, { ["2"] = true }), alts = { list = { { alt = "Bob", main = "Anna" } } },
        settings = { points = { system = "dkp", raid = 26 } }, guildData = { v = 1, cur = "A", parked = { B = { at = 1, data = { points = site(0, { ["1"] = true }) } } } } }
    two.guildData.parked.B.data.points.site.at = 250
    step(two)
    assert(two.points.base.dkp.asOf == 150 and two.points.base.dkp.list.anna.a == 100, "B's raid costs nothing in A")
    assert(two.sessions[1].points.x == 150 and two.sessions[2].points.x == 250, "each marked with its own guild's standing")
    assert(two.guildData.parked.B.data.points.base.dkp.asOf == 250, "a standing without a time: when it was pasted")
    assert(two.points.cfg.raid.v == 26 and two.points.cfg.raid.at == 100 and two.points.cfg.boss == nil and two.points.alts.bob.main == "Anna")
    assert(two.guildData.parked.B.data.points.cfg.system.v == "dkp" and two.guildData.parked.B.data.points.cfg.system.at == 200, "both guilds have points")
    -- points in B only, A was played last: nothing of it goes to A; a raid without a guild's name is the highest character's guild's
    local one = { sessions = { r("1", nil, 100) }, account = { chars = { X = { guild = "B", level = 60 }, Y = { guild = "A", level = 20 } } },
        alts = { list = { { alt = "Bob", main = "Anna" } } }, settings = { points = { system = "dkp", raid = 33, share = false } }, guildData = { v = 1, cur = "A", parked = {} } }
    step(one)
    assert(one.points.cfg == nil and one.settings.points.system == nil and one.settings.points.share == false, "A keeps rolling")
    assert(one.points.alts.bob.main == "Anna" and #one.alts.list == 1, "the alts stay: +1 counts by them")
    assert(one.guildData.parked.B.data.points.cfg.raid.v == 33 and one.guildData.parked.B.data.points.alts.bob and one.sessions[1].guild == "B")
    -- two characters of the same level: the smaller name decides, as for the other data of that time, whatever order the file has
    for i = 1, 30 do
        local x = { sessions = { r("1", nil, 100) }, account = { chars = { ["Zz" .. i] = { guild = "Z", level = 60 }, ["Aa" .. i] = { guild = "A", level = 60 } } },
            settings = {}, guildData = { v = 1, cur = "Z", parked = {} } }
        step(x)
        assert(x.sessions[1].guild == "A", "file " .. i .. ": " .. tostring(x.sessions[1].guild))
    end
    -- no raid yet, only the system chosen: the guild in use
    local new = { sessions = {}, settings = { points = { system = "epgp" } }, guildData = { v = 1, cur = "A", parked = {} } }
    step(new)
    assert(new.points.cfg.system.v == "epgp" and new.settings.points.system == "epgp")
end
