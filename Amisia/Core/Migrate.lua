-- The version of the saved data (AmisiaDB.schema) and the ordered steps that bring an older file up to it (D-48). Core runs
-- ns.Migrate on ADDON_LOADED before the settings are checked (ns.ApplySettings), so a step can move a setting first. Only these
-- steps remove a stored key: the settings check keeps every key it does not know (a switched-off module's, F-202, D-130).
-- Each step runs once, in order; a failing step stops the chain (the next login retries from there) and is reported like any Lua
-- error. A file saved by a newer Amisia is left alone. Parts' own marks (settings.version, awardsVersion, softres.version, v
-- fields) stay theirs: a step here is for what crosses parts, first of all a setting moved to another section.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

-- Moves a stored setting from one path to another ("sync.shareUpgrades" -> "need.share"), when the new place holds nothing; the old value goes either way.
function ns.MigrateMoveSetting(db, from, to)
    local s = type(db.settings) == "table" and db.settings
    if not s then return end
    local fs, fk = from:match("^(%w+)%.(%w+)$")
    local ts, tk = to:match("^(%w+)%.(%w+)$")
    if type(s[fs]) ~= "table" or s[fs][fk] == nil then return end
    local old = s[fs][fk]
    s[fs][fk] = nil
    if type(s[ts]) ~= "table" then s[ts] = {} end
    if s[ts][tk] == nil then s[ts][tk] = old end
end

-- The keys of the dungeons of part (the client's name of a map of several dungeons) in the facts' order and their encounters (encounter id -> key); empty without the facts.
local function partKeys(part)
    local keys, byEnc = {}, {}
    local F = ns.DUNGEON_FACTS
    for _, e in ipairs(type(F) == "table" and type(F.list) == "table" and F.list or {}) do
        if type(e) == "table" and e.part == part and type(e.key) == "string" then
            keys[#keys + 1] = e.key
            for _, id in ipairs(type(e.enc) == "table" and e.enc or {}) do byEnc[id] = e.key end
        end
    end
    return keys, byEnc
end

-- The dungeon of part a saved run of the old key belongs to: the one of its last kill (its latest split).
local function runWing(run, byEnc)
    local key, at
    for enc, secs in pairs(type(run) == "table" and type(run.s) == "table" and run.s or {}) do
        local k = byEnc[enc]
        if k and type(secs) == "number" and (not at or secs > at) then key, at = k, secs end
    end
    return key
end

-- A copy of a saved run with only the splits of dungeon key; finished only when key's last boss is among them.
local function runOf(run, key, byEnc)
    local s, last = {}, nil
    local F = ns.DUNGEON_FACTS
    for _, e in ipairs(type(F) == "table" and type(F.list) == "table" and F.list or {}) do
        if e.key == key and type(e.enc) == "table" then last = e.final or e.enc[#e.enc] end
    end
    for enc, secs in pairs(run.s) do
        if byEnc[enc] == key then s[enc] = secs end
    end
    return { at = run.at, t = run.t, s = s, n = run.n, c = run.c, d = (run.d and last ~= nil and s[last] ~= nil) or nil,
             x = run.x, g = run.g, v = run.v, f = run.f }, last and s[last]
end

-- More of what a split dungeon's old key holds (F-328): a note's text goes to every wing, its boss lines and marked bosses (by encounter id) to the boss's wing, the currencies seen there to the first one.
local function splitMore(db, old, keys, byEnc)
    local notes = type(db.dungeonNotes) == "table" and type(db.dungeonNotes.list) == "table" and db.dungeonNotes.list or nil
    local note = notes and notes[old]
    if type(note) == "table" then
        notes[old] = nil
        for _, k in ipairs(keys) do
            local boss = {}
            for bk, text in pairs(type(note.boss) == "table" and note.boss or {}) do
                if (byEnc[tonumber(bk)] or keys[1]) == k then boss[bk] = text end
            end
            if not notes[k] and ((type(note.text) == "string" and note.text ~= "") or next(boss)) then
                notes[k] = { text = note.text, at = note.at, boss = boss }
            end
        end
    end
    local marks = type(db.bossMarks) == "table" and type(db.bossMarks.list) == "table" and db.bossMarks.list or {}
    for _, own in pairs(marks) do
        local set = type(own) == "table" and own[old]
        if type(set) == "table" then
            own[old] = nil
            for bk, on in pairs(set) do
                local k = (byEnc[tonumber(bk)] or keys[1])
                own[k] = own[k] or {}
                own[k][bk] = on
            end
        end
    end
    local coins = type(db.coins) == "table" and type(db.coins.list) == "table" and db.coins.list or nil
    if coins and coins[old] then
        coins[keys[1]], coins[old] = coins[keys[1]] or coins[old], nil
    end
end

-- What the file saved under the old key of a now split dungeon (D-106: "sm", the Scarlet Monastery, is four wings): run times go to the
-- wing of their last kill with only that wing's splits (a best only if that wing's last boss is among them); best time per boss to the
-- boss's wing; a run without a kill goes; a running clock to the wing of its last kill (else the first); the chosen dungeon and
-- marked quest givers to the first wing. Without the facts nothing changes. ended: no run of the old dungeon could end (its last
-- boss is a rare one: Dire Maul), so a run in which the wing's final boss died counts as finished.
function ns.MigrateSplitDungeon(db, old, part, ended)
    local keys, byEnc = partKeys(part)
    local first = keys[1]
    if not first then return end
    local rt = type(db.runTimes) == "table" and db.runTimes or nil
    local rec = rt and type(rt.inst) == "table" and rt.inst[old] or nil
    if type(rec) == "table" then
        rt.inst[old] = nil
        local function into(k)
            local x = rt.inst[k]
            if type(x) ~= "table" then x = {}; rt.inst[k] = x end
            if type(x.seg) ~= "table" then x.seg = {} end
            if type(x.runs) ~= "table" then x.runs = {} end
            return x
        end
        for _, run in ipairs(type(rec.runs) == "table" and rec.runs or {}) do
            local k = runWing(run, byEnc)
            if k then
                local x, r, at = into(k), runOf(run, k, byEnc)
                if ended and at and not r.d then
                    r.d, r.t = true, at
                    if type(x.best) ~= "table" or not tonumber(x.best.t) or at < x.best.t then x.best = r end
                end
                table.insert(x.runs, r)
            end
        end
        local k = runWing(rec.best, byEnc)
        local best = k and runOf(rec.best, k, byEnc)
        if best and best.d then
            local x = into(k)
            local had = type(x.best) == "table" and tonumber(x.best.t)
            if not had or (tonumber(best.t) or had) < had then x.best = best end
        end
        for enc, v in pairs(type(rec.seg) == "table" and rec.seg or {}) do
            local sk = byEnc[enc]
            if sk then into(sk).seg[enc] = v end
        end
    end
    for _, l in pairs(rt and type(rt.live) == "table" and rt.live or {}) do
        if type(l) == "table" and l.k == old then l.k, l.nm = runWing(l, byEnc) or first, nil end
    end
    local s = type(db.settings) == "table" and db.settings or nil
    if s and type(s.bis) == "table" and s.bis.dungeon == old then s.bis.dungeon = first end
    if type(db.map) == "table" and db.map.quests == old then db.map.quests = first end
    splitMore(db, old, keys, byEnc)
end

-- The site's standing s as the start standing of the points book (PointsBook.lua): it counts for everything up to its time. What it did not
-- hold yet, by its lists of raids and ids, is marked with that time (x) and counts beside it; a price set in a raid it held goes into it.
local function startStanding(p, s, sessions, guild)
    local asOf = tonumber(s.asOf) or 0
    if asOf < 1 then asOf = math.max(1, math.floor(tonumber(s.at) or 1)) end   -- a standing without a time: when it was pasted
    local raids, keys, ids = type(s.raids) == "table" and s.raids or {}, type(s.keys) == "table" and s.keys or {}, type(s.ids) == "table" and s.ids or {}
    local list = {}
    for low, e in pairs(s.list) do
        if type(e) == "table" and type(e.name) == "string" then list[low] = { name = e.name, a = tonumber(e.a) or 0, b = tonumber(e.b) or 0 } end
    end
    p.base = { [s.sys] = { asOf = asOf, by = "?", list = list } }
    for _, e in ipairs(type(p.adj) == "table" and p.adj or {}) do
        if type(e) == "table" and not ids[e.id] and (tonumber(e.t) or 0) <= asOf then e.x = asOf end
    end
    local pool = s.sys == "epgp" and "G" or "D"
    for _, r in ipairs(sessions) do
        local rp = type(r) == "table" and type(r.points) == "table" and r.points or nil
        if rp and rp.sys == s.sys and (guild == nil or r.guild == nil or r.guild == guild) then
            local held = raids[r.id] or keys[("%s:%d"):format(tostring(r.date), tonumber(r.instanceID) or 0)]
            if not held then
                if (tonumber(r.start) or 0) <= asOf then rp.x = asOf end
            else
                for _, a in ipairs(type(r.awards) == "table" and r.awards or {}) do
                    local c = type(rp.charges) == "table" and rp.charges[a.id]
                    if type(c) == "table" and c.p == pool and not ids[a.id] and type(a.name) == "string" and (a.to == nil or a.to == "player") then
                        local low = a.name:lower()
                        list[low] = list[low] or { name = a.name, a = 0, b = 0 }
                        if pool == "G" then list[low].b = list[low].b + (tonumber(c.n) or 0) else list[low].a = list[low].a - (tonumber(c.n) or 0) end
                    end
                end
                -- held but begun later than the standing's time (another clock): it must not count again
                if (tonumber(r.start) or 0) > asOf then rp.off, rp.offAt = true, 1 end
            end
        end
    end
end

-- The points and the loot prio of one guild (d: AmisiaDB or the parked data of another guild). Returns the pasted "shown to all" switch.
local function siteData(d, sessions, guild)
    local p, pub = d.points, nil
    local s = type(p) == "table" and p.site
    if type(s) == "table" and type(s.list) == "table" and (s.sys == "dkp" or s.sys == "epgp") then
        startStanding(p, s, sessions, guild)
        pub = type(s.cfg) == "table" and tonumber(s.cfg.pub) == 1
    end
    if type(p) == "table" then p.site = nil end
    local prio = d.prio
    local list = type(prio) == "table" and type(prio.site) == "table" and prio.site.list
    if type(list) == "table" then
        prio.edits = type(prio.edits) == "table" and prio.edits or {}
        for id, e in pairs(list) do
            local own = prio.edits[id]
            -- a cleared item stays as an empty own entry: it hides an older one of the raid's list
            if type(e) == "table" and type(e.prio) == "table"
                and (type(own) ~= "table" or (tonumber(own.at) or 0) <= (tonumber(e.at) or 0)) then
                prio.edits[id] = { at = tonumber(e.at) or 0, by = prio.site.by, note = e.note or "", prio = e.prio }
            end
        end
    end
    if type(prio) == "table" then prio.site = nil end
    d.exportedBank, d.exportedNeeds = nil, nil
    return pub
end

-- The points settings and the alts of the file into the points books of the guilds that have points (PointsBook.lua): they belong to the guild now.
-- Only what was set, with the time of the guild's newest raid with points: at the first exchange the officer who used them last wins.
local BOOK = { "system", "raid", "boss", "onTime", "bench", "dkpMode", "sealed", "minBid", "bidStep", "price", "gpScale", "gpRef", "gpBase", "minEp", "osPct", "pub" }
local function toBook(db, sessions)
    local gd = type(db.guildData) == "table" and db.guildData or {}
    if type(gd.parked) ~= "table" then gd.parked = nil end
    -- a raid from before 2.165.1 names no guild: it was the guild of the account's highest character then, as for the other data of that time
    -- (the same rule as ownerOfOld in GuildData.lua: of two with the same level the smaller name)
    local best, level, by
    for name, ch in pairs(type(db.account) == "table" and type(db.account.chars) == "table" and db.account.chars or {}) do
        if type(ch) == "table" and type(ch.guild) == "string" and ch.guild ~= "" then
            local l = tonumber(ch.level) or 0
            if not best or l > level or (l == level and tostring(name) < by) then best, level, by = ch.guild, l, tostring(name) end
        end
    end
    local at, any = {}, false      -- [guild] = the time of its newest raid with points
    for _, r in ipairs(sessions) do
        if type(r) == "table" and type(r.points) == "table" then
            if type(r.guild) ~= "string" or r.guild == "" then r.guild = best or gd.cur end
            local g = r.guild or ""
            at[g], any = math.max(at[g] or 1, math.floor(tonumber(r.start) or 1)), true
        end
    end
    local function has(d) return type(d) == "table" and type(d.points) == "table" and (next(d.points.base or {}) ~= nil or #(d.points.adj or {}) > 0) end
    local cur = gd.cur or best or ""
    if has(db) then at[cur], any = at[cur] or 1, true end
    for g, x in pairs(gd.parked or {}) do if type(x) == "table" and has(x.data) then at[g], any = at[g] or 1, true end end
    if not any then at[cur] = 1 end      -- no points anywhere yet: the guild in use
    local set = type(db.settings) == "table" and type(db.settings.points) == "table" and db.settings.points or {}
    local alts = type(db.alts) == "table" and type(db.alts.list) == "table" and db.alts.list or {}
    local function altBook()
        local list = {}
        for _, e in ipairs(alts) do
            if type(e) == "table" and type(e.alt) == "string" and type(e.main) == "string" then list[e.alt:lower()] = { alt = e.alt, main = e.main, at = 1 } end
        end
        return list
    end
    for g, t in pairs(at) do
        local cfg, list = {}, altBook()
        for _, k in ipairs(BOOK) do if set[k] ~= nil then cfg[k] = { v = set[k], at = t, by = "?" } end end
        if next(cfg) ~= nil or next(list) ~= nil then
            local d = db
            if g ~= cur and g ~= "" then
                gd.parked = gd.parked or {}
                local x = type(gd.parked[g]) == "table" and gd.parked[g] or { at = time() }
                gd.parked[g] = x
                if type(x.data) ~= "table" then x.data = {} end
                d, db.guildData = x.data, gd
            end
            if type(d.points) ~= "table" then d.points = {} end
            d.points.cfg, d.points.alts = d.points.cfg or cfg, d.points.alts or list
        end
    end
    -- the guild in use never had points: another guild's settings are not its own. The alts stay, +1 and the statistics count by them too.
    if at[cur] == nil and at[""] == nil then
        for _, k in ipairs(BOOK) do set[k] = nil end
        local list = altBook()
        if next(list) ~= nil then
            if type(db.points) ~= "table" then db.points = {} end
            db.points.alts = db.points.alts or list
        end
    end
end

function ns.MigrateSite(db)
    local sessions = type(db.sessions) == "table" and db.sessions or {}
    local gd = type(db.guildData) == "table" and db.guildData or {}
    local pub = siteData(db, sessions, gd.cur)
    for guild, g in pairs(type(gd.parked) == "table" and gd.parked or {}) do
        if type(g) == "table" and type(g.data) == "table" then siteData(g.data, sessions, guild) end
    end
    if type(db.bis) == "table" then db.bis.guild = nil end
    db.exported = nil
    local s = type(db.settings) == "table" and db.settings
    if not s then return toBook(db, sessions) end
    s.wishes = nil
    if type(s.bis) == "table" then
        if s.bis.view == "guild" then s.bis.view = nil end
        s.bis.guildTooltip, s.bis.guildLootMark, s.bis.guildAward = nil, nil, nil
    end
    local rec = type(s.record) == "table" and s.record or nil
    if rec then rec.exportWarn = nil end
    if pub then
        s.points = type(s.points) == "table" and s.points or {}
        if s.points.pub == nil then s.points.pub = true end
    end
    -- raids the officer view kept over "Raids aufbewahren" until they were exported: the setting grows to them, so none goes with the update
    local n = type(db.sessions) == "table" and #db.sessions or 0
    if n > (rec and tonumber(rec.keepSessions) or 60) then
        s.record = rec or {}
        s.record.keepSessions = math.min(200, math.ceil(n / 10) * 10)
    end
    toBook(db, sessions)
end

-- The steps; step n brings the file from schema n - 1 to n. Never reorder or remove one: an unneeded step becomes an empty function.
ns.MIGRATIONS = {
    function(db) end,
    function(db)
        for _, m in ipairs({
        { "sync.shareUpgrades", "need.share" },
        { "sync.askUpgrades", "need.ask" },
        { "sync.needTooltip", "need.tooltip" },
        { "awards.plusScope", "rolls.plusScope" },
        { "awards.plusOrder", "rolls.plusOrder" },
        { "gear.kind", "bis.kind" },   -- l10n-ok: setting key
        { "gear.upgradeDot", "bis.upgradeDot" },   -- l10n-ok: setting key
        { "raidlog.benchChat", "bench.chat" },
        { "raidlog.benchGuildOnly", "bench.guildOnly" },
        { "raidlog.benchNotify", "bench.notify" },
        { "raidlog.discordWipes", "discord.wipes" },
        { "raidlog.discordLoot", "discord.loot" },
        { "raidlog.discordNames", "discord.names" },
        { "raidlog.discordHead", "discord.head" },
        }) do
            ns.MigrateMoveSetting(db, m[1], m[2])
        end
    end,
    -- 3 (2.65.0): the window "Ausrüstungsziele" is the page Ausrüstungsplaner (D-80): its place, choices and scale go
    function(db)
        local s = type(db.settings) == "table" and db.settings
        if not s then return end
        s.goalWindow = nil
        if type(s.ui) == "table" then s.ui.goalScale = nil end
    end,
    -- 4 (2.67.0): flight masters, zeppelins and ships leave the world map by default (D-83): a stored choice goes, so the new default holds
    function(db)
        local m = type(db.settings) == "table" and db.settings.map
        if type(m) ~= "table" then return end
        m.flights, m.transports = nil, nil
    end,
    -- 5 (2.71.0): the item display ("+Item") has its own section "Item-Anzeige" (D-89)
    function(db)
        for _, m in ipairs({
            { "ui.lootToast", "toast.show" },
            { "ui.lootToastMoney", "toast.money" },
            { "ui.lootToastSize", "toast.size" },
            { "ui.lootToastQuality", "toast.quality" },
        }) do
            ns.MigrateMoveSetting(db, m[1], m[2])
        end
    end,
    -- 6 (2.75.0): the Scarlet Monastery is four dungeons, one per wing (F-174, D-106): what was saved under "sm" goes to the wings
    function(db) ns.MigrateSplitDungeon(db, "sm", "Scarlet Monastery") end,
    -- 7 (2.85.1): the target window shows for the client's map pin too (F-203): the old default "auto" goes so "Immer" holds; "Aus" stays
    function(db)
        local m = type(db.settings) == "table" and db.settings.map
        if type(m) == "table" and m.arrow == "auto" then m.arrow = nil end
    end,
    -- 8 (F-233): the professions page's chip "Gilde" is a dropdown with three steps: a chip that was on is "Kann jemand" (settings.professions.guildFilter = "has")
    function(db)
        local p = type(db.settings) == "table" and db.settings.professions
        if type(p) ~= "table" then return end
        if p.guild == true and p.guildFilter == nil then p.guildFilter = "has" end
        p.guild = nil
    end,
    -- 9 (F-134): until 2.107.0 the first opening of the Quests page moved every quest setting but "enabled" into settings.questsPage; they go back to settings.quests (an existing value stays)
    function(db)
        local s = type(db.settings) == "table" and db.settings
        local page = s and s.questsPage
        if type(page) ~= "table" then return end
        for _, k in ipairs({ "itemTooltip", "itemNoAsk", "startPopup", "groupShare", "hideDone" }) do
            if page[k] ~= nil then
                s.quests = type(s.quests) == "table" and s.quests or {}
                if s.quests[k] == nil then s.quests[k] = page[k] end
                page[k] = nil
            end
        end
    end,
    -- 10 (F-246 withdrawn): 2.117.0 kept where a dungeon quest's objective moved (AmisiaDB.questPlaces); the feature went (D-178), so do its observations
    function(db) db.questPlaces = nil end,
    -- 11 (D-195): Amisia's own layer part went; its settings, window places and saved lists go with it
    function(db)
        for _, k in ipairs({ "layerAsked", "layerCap", "layerHelp", "layerHosts", "layerOwn", "layerSeen" }) do db[k] = nil end
        local s = type(db.settings) == "table" and db.settings
        if s then s.layer, s.layerWindow, s.layerChip, s.layerBar = nil, nil, nil, nil end
    end,
    -- 12 (F-267, D-200): departure times keep AmisiaDB.transports; a value of another form goes (Gear/TransportTimes.lua checks the rest)
    function(db)
        local t = db.transports
        if t ~= nil and (type(t) ~= "table" or (t.v ~= nil and t.v ~= 1)) then db.transports = nil end
    end,
    -- 13 (F-328, D-243): Dire Maul is three dungeons, one per wing: what was saved under its old key "dire" goes to them
    function(db) ns.MigrateSplitDungeon(db, "dire", "Dire Maul", true) end,
    -- 14 (F-371, D-282): the last of the removed website goes. What was pasted from it stays as the addon's own: its standings as the
    -- start standing of the points, its loot prio as own entries; the alt list as it is. Export marks and the pasted guild wishes go.
    function(db) ns.MigrateSite(db) end,
}

local newer   -- the schema of a file a newer Amisia saved, for the one chat line

-- Runs the steps the file has not had. Returns the schema the file has now.
function ns.Migrate(db)
    local from = tonumber(db.schema) or 0
    if from > #ns.MIGRATIONS then
        newer = from
        return from
    end
    for v = from + 1, #ns.MIGRATIONS do
        local ok, err = pcall(ns.MIGRATIONS[v], db)
        if not ok then
            ns.ReportError(err)
            return db.schema or 0
        end
        db.schema = v
    end
    return db.schema
end

ns.OnEvent("PLAYER_LOGIN", function()
    if newer then
        ns.msg(L["Die gespeicherten Daten stammen von einer neueren Amisia-Version (Stand %d, diese kennt %d). Bitte Amisia aktualisieren."]:format(newer, #ns.MIGRATIONS))
    end
end)
end)
