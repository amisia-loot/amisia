-- Loot statistics: per player from the saved raids and awards, every character counted together (Alts.lua: an alt counts for
-- its main). Items won, attendance (bench counts as there), last item, bosses, streak, items per week; the hall of fame picks the
-- best of each. Only numbers the recordings hold. For an officer the raids of the guild's other groups count too (F-419, D-317):
-- the read-only copies of Raid/RaidShare.lua. One lockout week of an instance is one raid for attendance, however many groups and evenings
-- it took (D-319); a random run without the guild counts nowhere.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local DAY = 86400
local WEEK = 7 * DAY
local WEEKS = 8
local RANGE_DAYS = 28
ns.STATS_RANGE_DAYS = RANGE_DAYS
local FAME_MIN_RAIDS = 3
local DPS = { MAGE = true, WARLOCK = true, ROGUE = true, HUNTER = true }

function ns.StatsRole(class)
    return DPS[class or ""] and "dps" or "unknown"
end

local function isPlayerAward(a)
    return (a.to == nil or a.to == "player") and type(a.name) == "string" and a.name ~= "" and a.name ~= "-"
        and ns.FullName(a.name) ~= nil
end

-- Every raid that counts, oldest first: the own ones, what others recorded of an own raid and this client did not, and the raids of
-- the guild's other groups (both {} or nil for anyone but an officer).
local function sessions()
    local out, GR, act = {}, ns.GuildRaids, ns.Active and ns.Active()
    for _, s in ipairs(ns.Sessions()) do
        if type(s) == "table" and (not GR or GR.Counts(s)) then
            out[#out + 1] = s
            local more = GR and GR.More(s)
            if more then out[#out + 1] = more end
        end
    end
    for _, s in ipairs(GR and GR.Raids() or {}) do
        -- the running raid, which another officer has left already, stands above
        if not (act and act.date == s.date and tonumber(act.instanceID) == tonumber(s.instanceID) and GR.SameGroup(act.members or {}, s.members)) then
            out[#out + 1] = s
        end
    end
    for i, s in ipairs(out) do out[i] = { s, i } end
    table.sort(out, function(a, b)
        local x, y = a[1].start or 0, b[1].start or 0
        if x ~= y then return x < y end
        return a[2] < b[2]
    end)
    for i, e in ipairs(out) do out[i] = e[1] end
    return out
end

-- Whether a group of raids a stands in raids b too and killed a boss in both: a lockout holds each boss once, so b is a new one (an instance
-- that resets more often than the week).
local function killedAgain(a, b)
    local GR = ns.GuildRaids
    if not GR then return false end
    local function bosses(s)
        local out = {}
        for _, k in ipairs(type(s.kills) == "table" and s.kills or {}) do
            if type(k) == "table" and k.ok and not k.wait and not k.guess and k.name then out[GR.Boss(k.name, s.instanceID) or k.name] = true end
        end
        return out
    end
    for _, x in ipairs(a) do
        local killed = bosses(x)
        for _, y in ipairs(next(killed) and b or {}) do
            for name in pairs(bosses(y)) do
                if killed[name] and GR.SameGroup(x.members or {}, y.members or {}) then return true end
            end
        end
    end
    return false
end

-- The recordings (oldest first) as the raids that count for attendance: { { recordings, start, m = {} }, ... }. One evening in one instance is one;
-- a later evening of the same lockout week belongs to it (a group that goes on, or another group's evening; D-319). Without a known weekly reset an
-- evening stands alone, and so does a raid without a date.
local function lockouts(all)
    local evenings, byNight = {}, {}
    for _, s in ipairs(all) do
        local place = tostring(tonumber(s.instanceID) or s.zone or "?")
        local key = type(s.date) == "string" and (s.date .. ":" .. place) or s
        local n = byNight[key]
        if not n then
            n = { start = s.start or 0, m = {}, place = key ~= s and place or nil }
            byNight[key] = n
            evenings[#evenings + 1] = n
        end
        n[#n + 1] = s
    end
    local reset = ns.WeekStart()
    if not reset then return evenings end
    local out, last = {}, {}
    for _, n in ipairs(evenings) do
        local key = n.place and ("%d:%s"):format(math.floor((n.start - reset) / WEEK), n.place)
        local before = key and last[key]
        if before and not killedAgain(before, n) then
            for _, s in ipairs(n) do before[#before + 1] = s end
        else
            out[#out + 1] = n
            if key then last[key] = n end
        end
    end
    return out
end

-- What changes when the raids of the other groups do: for the page's cache.
function ns.StatsSources()
    local GR = ns.GuildRaids
    return GR and GR.Gen and ("%d:%d"):format(GR.Gen(), #GR.Raids()) or ""
end

local function phaseOf(all)
    local first = {}
    for _, s in ipairs(all) do
        local k = tonumber(s.instanceID) or s.zone or "?"
        if not first[k] then first[k] = s end
    end
    local best
    for _, s in pairs(first) do
        if not best or (s.start or 0) > (best.start or 0) then best = s end
    end
    return best and { zone = best.zone or "?", from = best.start or 0 } or nil
end

-- Builds the statistics. opts: range ("4w", "phase", "all"), class (token), role ("dps", "unknown"), now (epoch). Returns {
-- raids, runs, from, phase, players, all, awards }: players filtered, all unfiltered; a player is { key, name, class, role, chars,
-- items, ms, os, sr, raids, total, rate, perRaid, late, bench, last, bosses, streak, weeks }.
function ns.StatsBuild(opts)
    opts = opts or {}
    local now = opts.now or time()
    local all = sessions()
    local phase = phaseOf(all)
    local from = 0
    if opts.range == "4w" then
        from = now - RANGE_DAYS * DAY
    elseif opts.range == "phase" then
        from = phase and phase.from or math.huge
    end
    local players, byKey = {}, {}

    -- the player of a character name: by its main first, then ns.SameMain. Kept per raw name for this build.
    local known = {}
    local function findPlayer(name)
        name = ns.FullName(ns.Plain(name))
        if not name or ns.NoName(name) then return nil end
        local key = tostring(ns.MainOf(name) or name):lower()
        local p = byKey[key]
        if not p then
            for _, o in ipairs(players) do
                if ns.SameMain(o.name, name) then p = o break end
            end
        end
        if not p then
            p = { key = key, name = ns.AltMain(name) or name, chars = {}, items = 0, ms = 0, os = 0, sr = 0, raids = 0, total = 0,
                  late = 0, bench = 0, bosses = 0, streak = 0, weeks = {}, active = false }
            for i = 1, WEEKS do p.weeks[i] = 0 end
            players[#players + 1] = p
        end
        byKey[key] = p
        return p, name
    end
    local function playerOf(raw)
        local e = type(raw) == "string" and known[raw]
        if e then return e[1], e[2] end
        local p, name = findPlayer(raw)
        if p and type(raw) == "string" then known[raw] = { p, name } end
        return p, name
    end
    -- the record of one character of p: spellings of the same character merge (the longer stays). Kept per player and name; a
    -- merge that renames a record forgets what was kept.
    local charKnown = {}
    local function charOf(p, name)
        local kept = charKnown[p]
        local c = kept and kept[name]
        if c then return c end
        for _, o in ipairs(p.chars) do
            if ns.SameName(o.name, name) then
                if #name > #o.name then
                    o.name = name
                    charKnown = {}
                end
                c = o
                break
            end
        end
        if not c then
            c = { name = name, items = 0, raids = 0 }
            p.chars[#p.chars + 1] = c
        end
        kept = charKnown[p] or {}
        charKnown[p] = kept
        kept[name] = c
        return c
    end
    local function noteClass(p, name, class)
        if type(class) ~= "string" or class == "" or class == "UNKNOWN" then return end
        if not p.class or ns.SameName(name, p.name) then p.class = class end
    end

    -- One raid for attendance is one lockout of an instance, whichever of its groups and evenings a player was in
    local nights = lockouts(all)
    for _, n in ipairs(nights) do
        local m, chars = n.m, {}
        for _, s in ipairs(n) do
            for name, mem in pairs(type(s.members) == "table" and s.members or {}) do
                local p, full = playerOf(name)
                if p then
                    noteClass(p, full, mem.class)
                    -- what others recorded of an own raid (s.of) does not say who was late
                    if m[p] ~= "here" and not (s.of and m[p] == "late") then m[p] = mem.late and m[p] ~= "bench" and "late" or "here" end
                    local c = charOf(p, full)
                    if n.start >= from and not chars[c] then
                        chars[c] = true
                        c.raids = c.raids + 1
                    end
                end
            end
            for name, e in pairs(type(s.bench) == "table" and s.bench or {}) do
                local p, full = playerOf(name)
                if p then
                    noteClass(p, full, type(e) == "table" and e.class or nil)
                    if not m[p] then m[p] = "bench" end
                end
            end
        end
    end

    -- raids: the lockouts in the range; runs: the recorded raids in them, each group and evening counted
    local res = { from = from, phase = phase, awards = {}, raids = 0, runs = 0 }
    for _, n in ipairs(nights) do
        for p in pairs(n.m) do
            if not p.first then p.first = n.start end
        end
        if n.start >= from then
            res.raids = res.raids + 1
            for _, p in ipairs(players) do
                if p.first and n.start >= p.first then
                    p.total = p.total + 1
                    local mk = n.m[p]
                    if mk then
                        p.raids = p.raids + 1
                        p.active = true
                        if mk == "late" then p.late = p.late + 1 elseif mk == "bench" then p.bench = p.bench + 1 end
                        p.run = (p.run or 0) + 1
                        if p.run > p.streak then p.streak = p.run end
                    else
                        p.run = 0
                    end
                end
            end
        end
    end
    for _, s in ipairs(all) do
        local inRange = (s.start or 0) >= from
        if inRange then
            if not s.of then res.runs = res.runs + 1 end
            for _, k in ipairs(type(s.kills) == "table" and s.kills or {}) do
                if type(k) == "table" and k.ok and not k.wait then
                    local seen = {}
                    local who = {}
                    for _, name in ipairs(type(k.who) == "table" and k.who or {}) do who[#who + 1] = name end
                    if #who == 0 then
                        for name, mem in pairs(type(s.members) == "table" and s.members or {}) do
                            if (mem.first or 0) <= (k.t or 0) then who[#who + 1] = name end
                        end
                    end
                    for _, name in ipairs(who) do
                        local p = playerOf(name)
                        if p and not seen[p] then
                            seen[p] = true
                            p.bosses = p.bosses + 1
                        end
                    end
                end
            end
        end
        for _, a in ipairs(type(s.awards) == "table" and s.awards or {}) do
            if type(a) == "table" and isPlayerAward(a) then
                local p, full = playerOf(a.name)
                if p then
                    local t = tonumber(a.t) or s.start or 0
                    local w = math.floor((now - t) / WEEK) + 1
                    if w >= 1 and w <= WEEKS then p.weeks[w] = p.weeks[w] + 1 end
                    if inRange then
                        p.active = true
                        p.items = p.items + 1
                        local kind = s.foreign and a.kind or ns.AwardKind(s, a)   -- a copy holds the kind as it was shown
                        if kind == "MS" then p.ms = p.ms + 1 elseif kind == "OS" then p.os = p.os + 1 elseif kind == "SR" then p.sr = p.sr + 1 end
                        local c = charOf(p, full)
                        c.items = c.items + 1
                        if not p.last or t > p.last then p.last = t end
                        res.awards[#res.awards + 1] = { player = p, item = a.item, t = t }
                    end
                end
            end
        end
    end

    local shown, everyone = {}, {}
    for _, p in ipairs(players) do
        p.run = nil
        p.rate = p.total > 0 and p.raids / p.total or 0
        p.perRaid = p.raids > 0 and p.items / p.raids or 0
        p.role = ns.StatsRole(p.class)
        table.sort(p.chars, function(x, y)
            local mx, my = ns.SameName(x.name, p.name), ns.SameName(y.name, p.name)
            if mx ~= my then return mx end
            return x.name < y.name
        end)
        if p.active then
            everyone[#everyone + 1] = p
            if (not opts.class or p.class == opts.class) and (not opts.role or p.role == opts.role) then shown[#shown + 1] = p end
        end
        p.active = nil
    end
    res.players, res.all = shown, everyone
    ns.StatsSort(res.players, "items", true)
    return res
end

local NUMERIC = { items = true, ms = true, os = true, sr = true, perRaid = true, rate = true, last = true, bosses = true,
                  streak = true, raids = true }

-- Sorts players by a column (name or one of NUMERIC), desc for the largest first; ties by name. No last item sorts after
-- every date.
function ns.StatsSort(list, col, desc)
    if not NUMERIC[col] then col = "name" end
    table.sort(list, function(a, b)
        if col ~= "name" then
            local x, y = a[col] or -1, b[col] or -1
            if x ~= y then
                if desc then return x > y end
                return x < y
            end
            return a.name < b.name
        end
        if desc then return a.name > b.name end
        return a.name < b.name
    end)
    return list
end

local function best(list, value, ok)
    local top
    for _, p in ipairs(list) do
        local v = value(p)
        if v and v > 0 and (not ok or ok(p)) then
            if not top or v > top.v or (v == top.v and p.raids > top.p.raids) or (v == top.v and p.raids == top.p.raids and p.name < top.p.name) then
                top = { p = p, v = v }
            end
        end
    end
    return top
end

-- The hall of fame of a result: { { key, title, name, n, text, item } }, an entry only where someone has a number above zero.
-- Keys: items, rate, bosses, streak, wanted. One CSV field: quoted when it holds a comma, quote or line break (quotes
-- doubled); colour codes away.
local function csvField(v)
    v = tostring(v == nil and "" or v):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if v:find('[,"\r\n]') then v = '"' .. v:gsub('"', '""') .. '"' end
    return v
end

-- The players (as the page shows them: range, filters, order) as CSV for a spreadsheet (F-264): a head line, then one line per
-- player with attendance first. className(class) names the class; the role is "dps" or "unknown" in roleText. Numbers with
-- a dot, dates as YYYY-MM-DD.
function ns.StatsCSV(players, className, roleText)
    local head = { L["Spieler"], L["Klasse"], L["Rolle"], L["Raids da"], L["Raids gesamt"], L["Teilnahme %"], L["Bosse"],
        L["Ersatzbank"], L["Zu spät"], "Items", "MS", "OS", "SR", L["Items pro Raid"], L["Serie"], L["Letztes Item"], L["Charaktere"] }
    for i, h in ipairs(head) do head[i] = csvField(h) end
    local lines = { table.concat(head, ",") }
    for _, p in ipairs(players or {}) do
        local chars = {}
        for _, c in ipairs(type(p.chars) == "table" and p.chars or {}) do chars[#chars + 1] = c.name end
        local row = { p.name, className and className(p.class) or p.class, roleText and roleText[p.role] or p.role,
            p.raids or 0, p.total or 0, (p.total or 0) > 0 and math.floor((p.rate or 0) * 100 + 0.5) or "",
            p.bosses or 0, p.bench or 0, p.late or 0, p.items or 0, p.ms or 0, p.os or 0, p.sr or 0,
            (p.raids or 0) > 0 and ("%.2f"):format(p.perRaid or 0) or "", p.streak or 0,
            p.last and date("%Y-%m-%d", p.last) or "", table.concat(chars, " ") }
        for i = 1, #row do row[i] = csvField(row[i]) end
        lines[#lines + 1] = table.concat(row, ",")
    end
    return table.concat(lines, "\n")
end

function ns.StatsFame(res)
    local out, list = {}, res and res.players or {}
    local function add(key, title, top, text)
        if top then out[#out + 1] = { key = key, title = title, name = top.p.name, n = top.v, text = text } end
    end
    local top = best(list, function(p) return p.items end)
    add("items", L["Meiste Items"], top, top and (top.v == 1 and L["1 Item"] or L["%d Items"]:format(top.v)))
    top = best(list, function(p) return p.rate end, function(p) return p.total >= FAME_MIN_RAIDS end)
    add("rate", L["Beste Teilnahme"], top, top and ("%d %% (%d/%d)"):format(math.floor(top.v * 100 + 0.5), top.p.raids, top.p.total))
    top = best(list, function(p) return p.bosses end)
    add("bosses", L["Meiste Bosse gesehen"], top, top and (top.v == 1 and L["1 Bosskill"] or L["%d Bosskills"]:format(top.v)))
    top = best(list, function(p) return p.streak end)
    add("streak", L["Längste Serie"], top, top and (top.v == 1 and L["1 Raid am Stück"] or L["%d Raids am Stück"]:format(top.v)))
    return out
end
end)
