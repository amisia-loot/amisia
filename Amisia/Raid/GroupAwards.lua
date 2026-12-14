-- The winners of group loot as awards (F-307, D-231, spec docs/specs/2026-12-14-gruppenbeute-vergaben.md): without a
-- master looter nobody hands anything out, so the result of a roll (GROUP_ROLL of Raid/GroupRolls.lua) in the running
-- raid recording becomes an award: the winner, the item, the boss, the note "Gruppenbeute: Bedarf 87".
--
-- Every client of the raid makes the same award with the same id: "f007" and 8 hex of the checksum over the raid, the
-- item, the winner and the running number of that item for that winner. So the raid sync joins them, a deleted one
-- (a tombstone in s.gone) stays deleted, and the id alone tells an award of group loot (ns.GroupAward), also to a
-- raider who gets the awards without their notes. (The other ids begin with the time, "6..." until 2028; the first
-- four digits of one by chance are 1 in 65536.)
-- Its kind is "-": it raises no plus-one and costs no points, here and on a client of an older version. What was
-- chosen is shown all the same (ns.AwardKind: need MS, everything else OS).
-- Left out: items below ns.MIN_QUALITY, ns.IGNORE, and what the master looter over group loot won (F-301): he hands
-- it out, and that is the award.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local GA = {}
ns.GroupAwards = GA

local LIM = {
    delay = 3,            -- seconds after a result: the loot history follows the chat line
    every = 5,            -- between two looks at a roll that is not readable yet
    looks = 12,
    login = 15,           -- after the login: what a /reload or an older version left open
    days = 14,            -- raids of an older version this young get their awards
}
GA.LIM = LIM
local MARK = "f007"

local function enabled() return ns.Get("raidlog.groupAwards") ~= false and ns.Get("raidlog.groupRolls") ~= false end

-- Whether an award came out of group loot.
function ns.GroupAward(a) return type(a) == "table" and type(a.id) == "string" and a.id:sub(1, #MARK) == MARK end

-- The own roll an award was made of, or nil.
local function rollOf(s, a)
    for _, e in ipairs(type(s) == "table" and type(s.rolls) == "table" and s.rolls or {}) do
        if e.award == a.id then return e end
    end
    return nil
end

-- What the winner chose: his entry { c, r }, or nil.
local function choice(e) return e and e.win and type(e.by) == "table" and e.by[e.win] or nil end

-- The kind an award shows and the site gets: its own, for group loot MS (need) or OS (the rest) by the roll or the
-- note; second: true for group loot that counts nowhere.
function ns.AwardKind(s, a)
    local kind = a.kind or "-"
    if kind ~= "-" or not ns.GroupAward(a) or (a.to ~= nil and a.to ~= "player") then return kind, false end
    local p = choice(rollOf(s, a))
    if p and p.c then return p.c == "N" and "MS" or "OS", true end
    local note = type(a.note) == "string" and a.note or ""
    local head = L["Gruppenbeute"] .. ": "
    if note:sub(1, #head) ~= head then return kind, true end
    local need = head .. ns.GroupRolls.ChoiceText("N")
    local rest = note:sub(#need + 1, #need + 2)
    -- "Bedarf 87", not "Bedarf (Zweitspec) 87"
    if note:sub(1, #need) == need and rest ~= " (" then return "MS", true end
    return "OS", true
end

-- " (MS)" behind a name in a text, "" without a kind.
function ns.AwardKindText(s, a)
    local kind = ns.AwardKind(s, a)
    return kind ~= "-" and (" (" .. kind .. ")") or ""
end

local function quality(e)
    if type(e.q) == "number" then return e.q end
    local known = AmisiaDB and type(AmisiaDB.itemNames) == "table" and AmisiaDB.itemNames[e.item]
    local ok, _, _, q = pcall(C_Item.GetItemInfo, e.item)
    return ok and tonumber(ns.Plain(q)) or type(known) == "table" and tonumber(known.q) or nil
end

-- The id of the award of entry e: the same on every client that saw the roll.
local function idOf(s, e)
    local n = 0
    for _, x in ipairs(s.rolls) do
        if x.item == e.item and x.win and ns.SameName(x.win, e.win) then n = n + 1 end
        if x == e then break end
    end
    local key = table.concat({ tostring(ns.RaidKey(s)), tostring(e.item), e.win:lower(), tostring(n) }, "\t")
    return MARK .. ns.Checksum(key):sub(9, 16)
end

-- The boss of a roll: the kill of its encounter in the loot history, else what every award is asked (ns.AwardBoss).
local function sourceOf(s, e)
    local enc = type(e.hk) == "string" and tonumber(e.hk:match("^(%d+):"))
    if enc and enc > 0 then
        for _, k in ipairs(s.kills or {}) do
            if k.enc == enc and k.ok and type(k.name) == "string" then return k.name end
        end
    end
    return ns.AwardBoss(s, { item = e.item, t = e.t, src = "?" }) or "?"
end

-- Makes the award of entry e in raid s. Returns "done" (there is one, or there will be none), "wait" (not readable
-- yet) or "open" (no winner). last: what is missing stays missing.
local function book(s, e, last)
    if e.award or e.nb then return "done" end
    if type(e.win) ~= "string" or e.win == "" or not tonumber(e.item) then return "open" end
    local p, q = choice(e), quality(e)
    if not last and (e.wait or not (p and p.c) or not q) then return "wait" end
    if ns.IGNORE[e.item] or (q and q < (ns.MIN_QUALITY or 3)) then return "done" end
    local id = idOf(s, e)
    e.award = id
    if ns.FindAward(s, id) then return "done" end
    local note = L["Gruppenbeute"]
    if p and p.c then note = note .. ": " .. ns.GroupRolls.ChoiceText(p.c) .. (p.r and (" " .. p.r) or "") end
    -- quiet: no undo step, no note in the chat, no word to other loot addons
    local a = ns.AwardsQuiet(ns.AddAwardTo, s, { id = id, name = e.win, item = e.item, kind = "-", src = sourceOf(s, e), t = e.t, note = note })
    if a and s == ns.Active() and ns.SyncNote then ns.SyncNote("add", s, { a = a }) end
    return "done"
end
GA.Book = book

local waiting = {}   -- [entry] = true

local function look(s, e, n)
    if not waiting[e] then return end
    if not enabled() then waiting[e] = nil return end
    local ok, state = pcall(book, s, e, n >= LIM.looks)
    if not ok then ns.ReportError(state) end
    if ok and state == "wait" then
        C_Timer.After(LIM.every, function() look(s, e, n + 1) end)
    else
        waiting[e] = nil
    end
end

local function later(s, e)
    if waiting[e] or e.award or e.nb then return end
    waiting[e] = true
    C_Timer.After(LIM.delay, function() look(s, e, 0) end)
end

ns.Listen("GROUP_ROLL", function(s, e)
    if s ~= ns.Active() or not e.win then return end
    -- the master looter over group loot: his item goes on to somebody else (known only while he leads)
    local master = ns.GroupLoot and ns.GroupLoot.Master and ns.GroupLoot.Master()
    if master and ns.SameName(master, e.win) then
        if not e.award then e.nb = true end
        return
    end
    if enabled() then later(s, e) end
end)

-- After the login: results of a raid whose award a /reload cut off, and the raids an older version recorded without
-- them (its rolls have no quality; only where nobody handed anything out).
function GA.CatchUp()
    if not enabled() then return 0 end
    local n, from = 0, time() - LIM.days * 86400
    for _, s in ipairs(ns.Sessions()) do
        if type(s.rolls) == "table" and type(s.awards) == "table" and (tonumber(s.start) or 0) >= from then
            local fresh = #s.awards > 0 or #(s.gone or {}) > 0
            for _, e in ipairs(s.rolls) do
                if e.done and e.win and not e.award and not e.nb and not waiting[e] and (e.q or not fresh) then
                    local ok, state = pcall(book, s, e, true)
                    if not ok then ns.ReportError(state) elseif e.award then n = n + 1 end
                end
            end
        end
    end
    return n
end
local caught = false
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    if caught then return end
    caught = true
    C_Timer.After(LIM.login, function() GA.CatchUp() end)
end)

ns.RaidLogSettings.items[#ns.RaidLogSettings.items + 1] = { key = "raidlog.groupAwards", type = "toggle",
    label = L["Gewinner der Gruppenbeute als Vergaben eintragen"], default = true,
    tip = L["Ohne Plündermeister: Wer im Raid ein blaues oder besseres Item gewinnt, steht damit auf der Seite Vergaben, mit Boss und Wurf. Zählt nicht als Plus-Eins und kostet keine Punkte."] }
ns.RegisterSettings(ns.RaidLogSettings)
end)
