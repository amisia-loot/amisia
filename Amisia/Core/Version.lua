-- Version check: which Amisia version the guild and the raid run. One hello (HI) into the guild per session after login and one into the
-- raid on entering it or starting a recording; a question (VQ) on request, answered by whisper after a random delay. Only senders of the
-- own guild count. A newer version is pointed out once per version, only when an officer or two members run it. The hello names the
-- loaded modules (F-202: a member without the raid module shows "ohne Raid", not outdated) and the client language (F-209, D-134:
-- GetLocale(), e.g. "deDE"; the player tooltip shows it as "Spielsprache", ns.VersionLang, UI/UnitInfo.lua).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local GUILD_HELLO_AFTER, GUILD_HELLO_SPREAD = 20, 40   -- seconds after the login: 20 to 60
local HELLO_KEEP = 1800      -- seconds a guild hello holds over a /reload
local RAID_HELLO_GAP = 120
local RAID_ASK_GAP, GUILD_ASK_GAP = 30, 300
local NO_ANSWER_AFTER = 10   -- seconds after a raid question that a silent member counts as "kein Amisia?"
local GUILD_ANSWERS_IN = 16  -- seconds after a guild question its whispered answers (1 to 15 s) are in
local SEEN_DAYS, SEEN_MAX = 30, 300

local helloDone = false
local raidHelloAt, raidHelloKey
local wasInRaid = false
local askedAt = {}           -- "raid"|"guild" -> GetTime() of the last question
local warnedOld = {}         -- name -> true: "too old for the keeper" said once

local function now() return GetTime() end

local homeRaid, inGuild = ns.HomeRaid, ns.InGuild

-- AmisiaDB.sync, made when missing.
local function db()
    if type(AmisiaDB) ~= "table" then return nil end
    if type(AmisiaDB.sync) ~= "table" then AmisiaDB.sync = { v = 1 } end
    local d = AmisiaDB.sync
    if type(d.seen) ~= "table" then d.seen = {} end
    return d
end

local function versionOn()
    return ns.CommAvailable() and ns.Get("sync.versionCheck") ~= false
end

-- Versions
local function numbers(v)
    local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.(%d+)$")
    return tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0
end

-- -1, 0 or 1 as version a is older, the same or newer than b ("2.1.0"; anything else counts as 0.0.0).
function ns.CompareVersion(a, b)
    local x, y = { numbers(a) }, { numbers(b) }
    for i = 1, 3 do
        if x[i] ~= y[i] then return x[i] < y[i] and -1 or 1 end
    end
    return 0
end

-- The hello
-- "O" officer view, "L" loot lead, "-" neither.
local function ownFlags()
    local f = ""
    if ns.IsOfficerView() then f = f .. "O" end
    if ns.IsLootLead and ns.IsLootLead() then f = f .. "L" end
    return f ~= "" and f or "-"
end

local function ownKey()
    local s = ns.Active and ns.Active()
    return s and ns.RaidKey and ns.RaidKey(s) or "-"
end

-- The loaded parts (F-202, D-130; F-228, D-158): "r" the raid part (the core's since F-228, always there), then a letter per module: "g" Ausrüstung,
-- "d" Dungeons & Raids, "t" Talente, "q" Quests (F-253, D-187), "c" Charaktere (F-292), "p" Berufe (F-370, the core's before 2.170.0), "a" Auras (F-393; "rgdtqcpa" all). Before F-228 "g" stood for all three; before F-253 quests were part of "d".
local function ownModules()
    return "r" .. (ns.HasModule("gear") and "g" or "") .. (ns.HasModule("dungeons") and "d" or "")
        .. (ns.HasModule("talents") and "t" or "") .. (ns.HasModule("quests") and "q" or "")
        .. (ns.HasModule("characters") and "c" or "") .. (ns.HasModule("professions") and "p" or "")
        .. (ns.HasModule("auras") and "a" or "")
end
ns.VersionModules = ownModules

-- The modules a hello named: lower-case letters (at most 8), else nil (an older Amisia without the field runs every part).
local function modulesOf(field)
    if type(field) == "string" and #field <= 8 and field:match("^%l*$") then return field end
    return nil
end

-- Whether an entry of the seen list runs Amisia without the raid module (its hello said so).
function ns.VersionWithoutRaid(e)
    return type(e) == "table" and type(e.m) == "string" and not e.m:find("r", 1, true)
end

-- The client's language (F-209, D-134): GetLocale() as four letters ("deDE"), else "-".
local function langOf(field)
    if type(field) == "string" and field:match("^%l%l%u%u$") then return field end
    return nil
end
local function ownLang()
    local lc = type(GetLocale) == "function" and ns.Plain(GetLocale()) or nil
    return langOf(lc) or "-"
end

-- The client language a player's Amisia named in its hello (the own client's for the own name), or nil.
function ns.VersionLang(name)
    if type(name) ~= "string" then return nil end
    local me = ns.UnitFullName("player")
    if me and ns.SameName(name, me) then return langOf(ownLang()) end
    local d = type(AmisiaDB) == "table" and type(AmisiaDB.sync) == "table" and AmisiaDB.sync or nil
    local seen = d and type(d.seen) == "table" and d.seen or nil
    if not seen then return nil end
    local e = seen[name]
    if type(e) ~= "table" then
        for n, x in pairs(seen) do
            if type(n) == "string" and ns.SameName(n, name) and type(x) == "table" then e = x break end
        end
    end
    return type(e) == "table" and langOf(e.lc) or nil
end

local function hello(chan, target, opts)
    if not versionOn() then return nil end
    return ns.CommSend("HI", { ns.VERSION, tostring(ns.SYNC_MIN_PROTO), ownFlags(), ownKey(), ownModules(), ownLang() },
        chan, target, opts)
end

-- Once per session, 20 to 60 s after the login, not again after a /reload within 30 minutes.
ns.OnEvent("PLAYER_LOGIN", function()
    if helloDone then return end
    helloDone = true
    C_Timer.After(GUILD_HELLO_AFTER + math.random() * GUILD_HELLO_SPREAD, function()
        local d = db()
        if not d or not inGuild() then return end
        local t = time()
        if type(d.helloAt) == "number" and t >= d.helloAt and t - d.helloAt < HELLO_KEEP then return end
        if hello("GUILD", nil, { key = "HI:GUILD", ttl = 120 }) then
            d.helloAt = t
            -- the own characters of this guild with it (F-210, Core/GuildChars.lua)
            if ns.GuildCharsHello then ns.GuildCharsHello() end
        end
    end)
end)

-- Into the own raid group, at most once in 2 minutes (sooner when the raid key changed).
local function raidHello()
    if not homeRaid() then return end
    local key, t = ownKey(), now()
    if raidHelloAt and t - raidHelloAt < RAID_HELLO_GAP and key == raidHelloKey then return end
    if hello("RAID", nil, { key = "HI:RAID" }) then raidHelloAt, raidHelloKey = t, key end
end

-- Before a roll round of a loot lead by "Immer ich" (loot.lead "me", F-340): the raid hears the hello with its "L" first, so a late raider takes the round (Need.lua trusts such a lead only by it). Goes first, at most once a minute; true when one was queued.
local LEAD_HELLO_GAP = 60
function ns.RaidHelloForRound()
    if not homeRaid() or ns.Get("loot.lead") ~= "me" then return false end
    local t = now()
    if raidHelloAt and t - raidHelloAt < LEAD_HELLO_GAP then return false end
    if hello("RAID", nil, { key = "HI:RAID", first = true }) then
        raidHelloAt, raidHelloKey = t, ownKey()
        return true
    end
    return false
end

-- The loot lead set to "Immer ich" in a raid: the raid hears it at once, not only at the next join (F-340).
ns.Listen("SETTING", function(path)
    if path == "loot.lead" and ns.Get("loot.lead") == "me" and homeRaid() then
        raidHelloAt = nil
        C_Timer.After(1, raidHello)
    end
end)

local function scheduleRaidHello()
    C_Timer.After(1 + math.random() * 4, raidHello)
end

ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    local inRaid = homeRaid()
    if inRaid and not wasInRaid then scheduleRaidHello() end
    wasInRaid = inRaid
end)

ns.Listen("RECORDING", function(s)
    if s then scheduleRaidHello() end
end)

-- The question
-- "1 Minute" or "n Minuten", rounded up (whole seconds first: clock steps leave fractions).
local function minutes(seconds)
    local n = math.max(1, math.ceil(math.floor(seconds + 0.5) / 60))
    return n == 1 and L["1 Minute"] or L["%d Minuten"]:format(n)
end
ns.VersionMinutes = minutes

-- Seconds until the guild may be asked again (0: now).
function ns.VersionGuildWait()
    local at = askedAt.guild
    if not at then return 0 end
    return math.max(0, GUILD_ASK_GAP - (now() - at))
end

-- Asks "raid" or "guild" for their versions: true, or nil and the reason.
function ns.VersionAsk(where)
    if not ns.CommAvailable() then return nil, L["Addon-Nachrichten sind nicht verfügbar."] end
    if ns.Get("sync.versionCheck") == false then return nil, L["Versionsprüfung ist ausgeschaltet."] end
    local t = now()
    local chan
    if where == "raid" then
        if not homeRaid() then return nil, L["Du bist in keiner Raidgruppe."] end
        if askedAt.raid and t - askedAt.raid < RAID_ASK_GAP then return nil, L["Der Raid wurde gerade gefragt."] end
        chan = "RAID"
    elseif where == "guild" then
        if not inGuild() then return nil, L["Du bist in keiner Gilde."] end
        local wait = ns.VersionGuildWait()
        if wait > 0 then return nil, L["Die Gilde wurde gerade gefragt. Noch %s."]:format(minutes(wait)) end
        chan = "GUILD"
    else
        return nil, L["Unbekanntes Ziel."]
    end
    local ok, why = ns.CommSend("VQ", { ("%04x"):format(math.random(0, 65535)) }, chan)
    if not ok then return nil, why end
    askedAt[where] = t
    ns.Fire("SYNC_VERSIONS")
    C_Timer.After((where == "raid" and NO_ANSWER_AFTER or GUILD_ANSWERS_IN) + 0.1, function() ns.Fire("SYNC_VERSIONS") end)
    return true
end

-- Whether a question to "raid" or "guild" was asked this session and its answers had their time (raid 10 s, guild 16 s): an online member who stayed silent then likely has no Amisia (F-237).
function ns.VersionAnswered(where)
    local at = askedAt[where]
    if not at then return false end
    return now() - at >= (where == "raid" and NO_ANSWER_AFTER or GUILD_ANSWERS_IN)
end

-- Every guild member answers by whisper: in the raid after 0 to 3 s, in the guild after 1 to 15 s.
-- The message layer handles one question per asker in 5 minutes.
ns.CommOn("VQ", function(sender, fields, chan)
    if not versionOn() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if not ok or not versionOn() then return end
        if chan == "GUILD" then
            C_Timer.After(1, function() hello("WHISPER", sender, { jitter = 13.75, ttl = 120 }) end)
        else
            hello("WHISPER", sender, { jitter = 2.75 })
        end
    end)
end)

-- The author's update note (F-424, D-323): a line of Amisia in the reader's chat window, never a whisper.
local NOTE_SINCE = "2.183.0" -- the first version that knows UN

-- Sends it to name, who runs version v. Older versions know no UN and only fixed texts: a hello with a higher minimum protocol and "L" makes them say
-- "Deine Version ist zu alt für den Abgleich mit ... Bitte aktualisieren." (once per session), and the true hello right after it puts their entry of this client straight.
-- sent runs once the note really went out, lost when it fell while waiting (a boss fight's lockdown).
function ns.VersionSendNote(name, v, newest, sent, lost)
    if not (ns.Feedback and ns.Feedback.IsAuthor()) then return nil end
    if ns.CompareVersion(v, NOTE_SINCE) >= 0 then return ns.CommSend("UN", { newest }, "WHISPER", name, { ttl = 300, sent = sent, lost = lost }) end
    local ok, why = ns.CommSend("HI", { ns.VERSION, tostring(ns.SYNC_PROTO + 1), "L", "-", ownModules(), ownLang() }, "WHISPER", name, { ttl = 300, sent = sent, lost = lost })
    if not ok then return nil, why end
    return ns.CommSend("HI", { ns.VERSION, tostring(ns.SYNC_MIN_PROTO), ownFlags(), ownKey(), ownModules(), ownLang() }, "WHISPER", name, { ttl = 600 })
end

ns.CommOn("UN", function(sender, f, chan)
    if chan ~= "WHISPER" or not (ns.Feedback and ns.Feedback.AuthorNamed(sender)) then return end
    if ns.CompareVersion(f[1], ns.VERSION) <= 0 then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if ok then ns.msg(L["Hey! Es gibt eine neue Version von Amisia: %s. Du hast noch %s. Bitte kurz über CurseForge aktualisieren und das Spiel neu starten, dann passt im Raid wieder alles zusammen. Danke! :)"]:format(f[1], ns.VERSION)) end
    end)
end)

-- What was seen
-- A number that grows with every change of the seen list made here (Need.lua keeps its raiders-with-Amisia list while it stays).
local seenRev = 0
function ns.VersionSeenRev() return seenRev end

local function trim(d)
    local count = 0
    for _ in pairs(d.seen) do count = count + 1 end
    if count <= SEEN_MAX then return end
    seenRev = seenRev + 1
    local list = {}
    for name, e in pairs(d.seen) do list[#list + 1] = { name = name, at = e.at } end
    table.sort(list, function(a, b) return a.at < b.at end)
    for i = 1, #list - SEEN_MAX do d.seen[list[i].name] = nil end
end

-- Every version seen: { name, v, p, mp, flags, k, o, m, where = "raid"|"guild", at }, the raid first
-- (by name), then the guild (newest first).
function ns.VersionSeen()
    local out, d = {}, db()
    if not d then return out end
    local group = ns.GroupRoster()
    local exact, byFirst = {}, {}
    for _, n in ipairs(group) do
        exact[n:lower()] = true
        local f = n:match("^(%S+)"):lower()
        byFirst[f] = byFirst[f] or {}
        table.insert(byFirst[f], n)
    end
    local function inGroup(name)
        if exact[name:lower()] then return true end
        for _, n in ipairs(byFirst[(name:match("^(%S+)") or name):lower()] or {}) do
            if ns.SameNameIn(name, n, group) then return true end
        end
        return false
    end
    for name, e in pairs(d.seen) do
        if type(name) == "string" and type(e) == "table" then
            out[#out + 1] = { name = name, v = e.v, p = e.p, mp = e.mp, flags = e.flags, k = e.k, o = e.o, m = e.m, lc = e.lc,
                              where = inGroup(name) and "raid" or "guild", at = e.at }
        end
    end
    table.sort(out, function(a, b)
        if a.where ~= b.where then return a.where == "raid" end
        if a.where == "raid" or (a.at or 0) == (b.at or 0) then return a.name:lower() < b.name:lower() end
        return (a.at or 0) > (b.at or 0)
    end)
    return out
end

-- The highest version above the own one that counts (run by an officer, or by two members), and
-- who runs it; nil when there is none.
function ns.VersionNewer()
    local cands = {}
    for _, e in ipairs(ns.VersionSeen()) do
        if ns.CompareVersion(e.v, ns.VERSION) > 0 then cands[#cands + 1] = e end
    end
    table.sort(cands, function(a, b)
        local c = ns.CompareVersion(a.v, b.v)
        if c ~= 0 then return c > 0 end
        return (a.at or 0) > (b.at or 0)
    end)
    for _, c in ipairs(cands) do
        local members, officer = 0, nil
        for _, e in ipairs(cands) do
            if ns.CompareVersion(e.v, c.v) >= 0 then
                members = members + 1
                if e.o and not officer then officer = e.name end
            end
        end
        if officer or members >= 2 then return c.v, officer or c.name end
    end
    return nil
end

-- The state of the last full check (seen list, warned version, own version) when it left nothing to say: a hello of the own or an older version adds nothing, so only a newer one checks again.
local checked = {}

local function checkNewer()
    checked.seen = nil
    if ns.Get("sync.outdatedWarn") == false then return end
    local v, name = ns.VersionNewer()
    local d = db()
    if not d then return end
    if v and not (type(d.warned) == "string" and ns.CompareVersion(v, d.warned) <= 0) then
        d.warned = v
        ns.msg(L["Es gibt eine neuere Version (%s, gesehen bei %s). Du hast %s."]:format(v, name, ns.VERSION))
    end
    checked.seen, checked.warned, checked.version = d.seen, d.warned, ns.VERSION
end

local function record(name, e)
    local d = db()
    if not d then return end
    d.seen[name] = e
    seenRev = seenRev + 1
    trim(d)
    if (e.mp or 0) > ns.SYNC_PROTO and e.flags:find("L", 1, true) and not warnedOld[name] then
        warnedOld[name] = true
        ns.msg(L["Deine Version ist zu alt für den Abgleich mit %s. Bitte aktualisieren."]:format(name))
    end
    if ns.CompareVersion(e.v, ns.VERSION) > 0 or checked.seen ~= d.seen or checked.warned ~= d.warned
        or checked.version ~= ns.VERSION or ns.Get("sync.outdatedWarn") == false then
        checkNewer()
    end
    ns.Fire("SYNC_VERSIONS", name)
end

ns.CommOn("HI", function(sender, f, chan, raw)
    local name = ns.TrustName(sender)
    if not name then return end
    local proto = tonumber(tostring(raw):sub(1, 1)) or 0
    ns.TrustWait(name, "member", function(ok)
        if not ok then return end
        record(name, { v = f[1], p = proto, mp = tonumber(f[2]) or 0, flags = f[3], k = f[4] ~= "-" and f[4] or nil,
                       m = modulesOf(f[5]), lc = langOf(f[6]),
                       where = ns.InMyGroup(name) and "raid" or "guild", at = time(),
                       o = ns.IsVerifiedOfficer(name) == true or nil })
    end)
end)

-- On load: AmisiaDB.sync made, the seen list without entries older than 30 days or broken ones, at
-- most 300 (the oldest go). Loading twice changes nothing.
function ns.VersionLoaded(DB)
    if type(DB.sync) ~= "table" then DB.sync = {} end
    local d = DB.sync
    d.v = 1
    if type(d.seen) ~= "table" then d.seen = {} end
    local t = time()
    for name, e in pairs(d.seen) do
        if type(name) ~= "string" or type(e) ~= "table" or type(e.at) ~= "number" or type(e.v) ~= "string"
            or type(e.flags) ~= "string" or t - e.at > SEEN_DAYS * 86400 then
            d.seen[name] = nil
            seenRev = seenRev + 1
        end
    end
    trim(d)
    for _, e in pairs(d.seen) do
        if e.m ~= nil and not modulesOf(e.m) then e.m = nil end
        if e.lc ~= nil and not langOf(e.lc) then e.lc = nil end
    end
    if d.warned ~= nil and type(d.warned) ~= "string" then d.warned = nil end
    -- whom the author's update note reached (F-424): 12 hours count, a day is kept
    if d.told ~= nil and type(d.told) ~= "table" then d.told = nil end
    for name, at in pairs(d.told or {}) do
        if type(name) ~= "string" or type(at) ~= "number" or t - at > 86400 then d.told[name] = nil end
    end
    if d.told and not next(d.told) then d.told = nil end
    if d.helloAt ~= nil and type(d.helloAt) ~= "number" then d.helloAt = nil end
end

-- The list of the page and the command
local function classOf(name)
    for i = 1, GetNumGroupMembers() or 0 do
        local n, _, _, _, _, class = GetRaidRosterInfo(i)
        n, class = ns.Plain(n), ns.Plain(class)
        if type(n) == "string" and ns.SameName(n, name) and type(class) == "string" then return class end
    end
    return nil
end

-- The rows of the version list: the own client, every version seen and, 10 s after a raid question, raid members without an answer ({ missing = true }).
-- Each row: name, v, p, flags, where, at, class, self, m, outdated (older than the highest in the group), tooOld (protocol under the keeper's minimum), noRaid (F-202).
function ns.VersionRows()
    local rows, me = {}, ns.UnitFullName("player")
    local inRaid = homeRaid()
    rows[1] = { name = me or "?", v = ns.VERSION, p = ns.SYNC_PROTO, mp = ns.SYNC_MIN_PROTO, flags = ownFlags(),
                where = inRaid and "raid" or "guild", at = time(), self = true, m = ownModules(), lc = langOf(ownLang()) }
    for _, e in ipairs(ns.VersionSeen()) do
        if not ns.SameName(e.name, me) then rows[#rows + 1] = e end
    end
    if inRaid and askedAt.raid and now() - askedAt.raid >= NO_ANSWER_AFTER then
        for _, n in ipairs(ns.GroupRoster()) do
            local have = false
            for _, r in ipairs(rows) do
                if ns.SameName(r.name, n) then have = true break end
            end
            if not have then rows[#rows + 1] = { name = n, where = "raid", missing = true } end
        end
    end
    table.sort(rows, function(a, b)
        if a.where ~= b.where then return a.where == "raid" end
        if a.where == "raid" or (a.at or 0) == (b.at or 0) then return a.name:lower() < b.name:lower() end
        return (a.at or 0) > (b.at or 0)
    end)
    local top
    for _, r in ipairs(rows) do
        if r.v and (r.where == "raid" or not inRaid) and (not top or ns.CompareVersion(r.v, top) > 0) then top = r.v end
    end
    local keeper = ns.SyncKeeperName and ns.SyncKeeperName() or nil
    local keeperMin
    for _, r in ipairs(rows) do
        if keeper and not r.self and ns.SameName(r.name, keeper) then keeperMin = r.mp end
    end
    for _, r in ipairs(rows) do
        r.class = r.class or classOf(r.name)
        r.keeper = keeper ~= nil and ns.SameName(r.name, keeper)
        if r.v then
            r.noRaid = ns.VersionWithoutRaid(r) or nil
            r.outdated = not r.noRaid and top ~= nil and ns.CompareVersion(r.v, top) < 0
            r.tooOld = not r.noRaid and keeperMin ~= nil and (r.p or 0) < keeperMin
        end
    end
    return rows
end

-- The modules a row's Amisia runs (F-237): a list of "gear", "dungeons", "talents", "quests", "characters", "professions", "auras". No field (before F-202) is every module of that time; before F-228 "g" stood for all three.
local MODULE_KEYS = { { "g", "gear" }, { "d", "dungeons" }, { "t", "talents" }, { "q", "quests" }, { "c", "characters", new = true },
    { "p", "professions", new = true, core = "2.170.0" }, { "a", "auras", new = true } }   -- core: the core's before that version, so everyone had it
function ns.VersionModuleKeys(r)
    local out = {}
    if type(r) ~= "table" or not r.v then return out end
    local m = r.m
    local all = m == nil or (m:find("g", 1, true) and ns.CompareVersion(r.v, "2.104.0") < 0)
    for _, k in ipairs(MODULE_KEYS) do
        if (all and not k.new) or (m and m:find(k[1], 1, true)) or (k.core and ns.CompareVersion(r.v, k.core) < 0) then out[#out + 1] = k[2] end
    end
    return out
end

-- "Hüter", "Offizier", "Raider", "ohne Raid" or "-".
function ns.VersionView(r)
    if r.missing or not r.flags then return "-" end
    if r.noRaid then return L["ohne Raid"] end
    if r.keeper then return L["Hüter"] end
    if r.flags:find("O", 1, true) then return L["Offizier"] end
    return L["Raider"]
end

local function printList()
    ns.msg(L["Amisia-Versionen:"])
    for _, r in ipairs(ns.VersionRows()) do
        DEFAULT_CHAT_FRAME:AddMessage(("  %s · %s · %s · %s"):format(r.name, r.missing and L["kein Amisia?"] or tostring(r.v),
            ns.VersionView(r), r.where == "raid" and "Raid" or L["Gilde"]))
    end
end

-- Settings and command
do
    local items = ns.SYNC_SETTINGS.items
    local at = 2
    for i, it in ipairs(items) do
        if it.key == "sync.enabled" then at = i + 1 end
    end
    table.insert(items, at, { key = "sync.versionCheck", type = "toggle", label = L["Versionsprüfung"], default = true,
        tip = L["Meldet die eigene Version einmal nach dem Login an die Gilde und beim Betreten eines Raids."] })
    table.insert(items, at + 1, { key = "sync.outdatedWarn", type = "toggle", label = L["Hinweis auf eine neuere Amisia-Version"], default = true, tip = L["Ein Hinweis im Chat, wenn jemand in Gilde oder Gruppe eine neuere Amisia-Version hat."] })
    ns.RegisterSettings(ns.SYNC_SETTINGS)
end

ns.RegisterSlash("version", { aliases = { "versionen" }, desc = L["Amisia-Versionen in Raid oder Gilde abfragen"], run = function()
    local where = homeRaid() and "raid" or "guild"
    local ok, why = ns.VersionAsk(where)
    if not ok then
        ns.msg(why)
        printList()
        return
    end
    ns.msg(where == "raid" and L["Frage den Raid nach Amisia-Versionen. Die Liste folgt in 10 Sekunden."]
        or L["Frage die Gilde nach Amisia-Versionen. Die Liste folgt in 16 Sekunden."])
    C_Timer.After((where == "raid" and NO_ANSWER_AFTER or GUILD_ANSWERS_IN) + 0.1, printList)
end })
end)
