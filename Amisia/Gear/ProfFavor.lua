-- Amisia Merchant's Favor beyond the recipes and the profession specialisations (F-345, D-254): the Waylaid Crates
-- (which bundle fills which crate, how many the character has, the favor of the sealed crate, where it is turned
-- in), the Craftsman's Writs (the item asked, whether the character has it or knows its recipe, who of the guild
-- can make it, the customer and the reputation), the trade camp's one-time quests, the own standing with the
-- trade faction, and the specialisation paths of Blacksmithing, Engineering and Leatherworking (their quests of
-- the own faction, what to bring, which path the character chose). All from ProfessionData.lua (CRATE, WRIT,
-- FAVORQ, TFAC, SPEC, QC) and the client; names of items from the client, of NPCs and quests the data's English.
--
-- The reputation a writ gives no source names: when the character turns a writ's quest in, the gain line of the
-- client (CHAT_MSG_COMBAT_FACTION_CHANGE, within REP_WINDOW seconds of QUEST_TURNED_IN, the trade faction's name
-- where the client knows it) is kept per account in AmisiaDB.prof.writRep = { [writ item] = reputation } (at most
-- REP_MAX, never sent); tools/build_professions.py carries it into the data (tools/writ_rep.json). A writ without
-- its own value shows the value of another writ of its rank.
--
-- The item tooltip (prof.favorTooltip, on): on a Waylaid Crate the bundles with the count the character has, the
-- favor and where to turn it in; on a Craftsman's Writ the item asked, the customer, the reputation and who of the
-- guild can make it.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local PF = {}
ns.ProfFavor = PF

local REP_WINDOW = 3     -- seconds between a writ's turn-in and its reputation line (either first)
local REP_MAX = 400      -- writs kept in AmisiaDB.prof.writRep
PF.TIER = { L["Lehrling"], L["Geselle"], L["Experte"], L["Fachmann"] }

local function data() return ns.Data("PROFESSIONS") end
local function num(s) return tonumber(s) or 0 end
local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h, i, j = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g, h, i, j
end

function PF.Available()
    local d = data()
    return type(d) == "table" and type(d.CRATE) == "table" and next(d.CRATE) ~= nil
end

-- How many of an item the character has, bags and bank (the bank as the client last saw it).
function PF.Count(item)
    local f = C_Item and C_Item.GetItemCount
    return tonumber(ns.Plain(call(f, item, true))) or 0
end

-- The client's name of an item (and its quality), else nil; asks the client to load it.
local asked = {}
function PF.ItemName(id)
    local f = C_Item and C_Item.GetItemInfo
    local name, _, q = call(f, id)
    name, q = ns.Plain(name), ns.Plain(q)
    if type(name) == "string" and name ~= "" then return name, q end
    if id and not asked[id] and C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then
        asked[id] = true
        call(C_Item.RequestLoadItemDataByID, id)
    end
    return nil
end

-- "uiMapID:x:y" or "uiMapID/x/y" as { map, x, y } (0-1), or nil.
local function point(s)
    local m, x, y = tostring(s or ""):match("^(%d+)[:/](%d+)[:/](%d+)$")
    if not m then return nil end
    return { map = num(m), x = num(x) / 10000, y = num(y) / 10000 }
end
PF.Point = point

-- Whether the character turned a quest in (true/false), nil without a way to ask.
local function questDone(q)
    local Ql = _G.C_QuestLog
    local f = type(Ql) == "table" and Ql.IsQuestFlaggedCompleted or _G.IsQuestFlaggedCompleted
    if type(f) ~= "function" then return nil end
    return ns.Plain(call(f, q)) == true
end
PF.QuestDone = questDone

-- Whether a quest is in the character's quest log.
local function onQuest(q)
    local Ql = _G.C_QuestLog
    if type(Ql) == "table" and type(Ql.IsOnQuest) == "function" then return ns.Plain(call(Ql.IsOnQuest, q)) == true end
    if type(_G.GetQuestLogIndexByID) == "function" then return (tonumber(ns.Plain(call(_G.GetQuestLogIndexByID, q))) or 0) > 0 end
    return false
end
PF.OnQuest = onQuest

-- Whether the character knows a spell: true/false from the client, nil without a way to ask.
function PF.Known(spell)
    if not spell or spell == 0 then return nil end
    if type(_G.IsPlayerSpell) == "function" then return ns.Plain(call(_G.IsPlayerSpell, spell)) == true end
    local book = _G.C_SpellBook
    if type(book) == "table" and type(book.IsSpellKnown) == "function" then return ns.Plain(call(book.IsSpellKnown, spell)) == true end
    if type(_G.IsSpellKnown) == "function" then return ns.Plain(call(_G.IsSpellKnown, spell)) == true end
    return nil
end

---------------------------------------------------------------------------
-- Crates
---------------------------------------------------------------------------
-- The turn-in NPC of the own faction (both sides without one: the Alliance's first) as Prof.Npc gives it.
local function turnIn(turn)
    local a, h = tostring(turn or ""):match("^(%d+)%.(%d+)$")
    local fac = ns.OwnFaction()
    local id = fac == "H" and num(h) or num(a)
    if id == 0 then id = num(a) > 0 and num(a) or num(h) end
    return id > 0 and ns.Prof.Npc(id) or nil
end

local function parseCrate(item, s)
    local tier, made, favor, sealed, turn, rest = tostring(s):match("^(%d+):(%d+):(%d+):(%d+):([%d.]*):(.*)$")
    if not tier then return nil end
    local c = { item = item, tier = num(tier), made = made == "1", favor = num(favor), sealed = num(sealed),
        npc = turnIn(turn), bundles = {} }
    for id, n in rest:gmatch("(%d+):(%d+)") do
        c.bundles[#c.bundles + 1] = { item = num(id), n = num(n) }
    end
    return c
end

-- One crate with the character's counts: have (crates in bags and bank), each bundle's have and
-- enough, full (a bundle is there), or nil.
function PF.Crate(item)
    local d = data()
    local s = d and d.CRATE and d.CRATE[tonumber(item)]
    local c = s and parseCrate(tonumber(item), s)
    if not c then return nil end
    c.have = PF.Count(c.item)
    c.full = false
    for _, b in ipairs(c.bundles) do
        b.have = PF.Count(b.item)
        b.enough = b.have >= b.n
        if b.enough then c.full = true end
    end
    return c
end

-- The crate a sealed crate comes from (its favor and turn-in), or nil.
function PF.SealedCrate(item)
    local d = data()
    item = tonumber(item)
    if not (d and d.CRATE and item) then return nil end
    for crate, s in pairs(d.CRATE) do
        local sealed = tostring(s):match("^%d+:%d+:%d+:(%d+):")
        if num(sealed) == item then return PF.Crate(crate) end
    end
    return nil
end

-- The sealed crates the character has: { { item, n, favor, npc } } (one per sealed crate: several crates of a tier
-- seal into the same one).
function PF.Sealed()
    local d = data()
    local seen, out = {}, {}
    for crate, s in pairs(d and d.CRATE or {}) do
        local sealed = num(tostring(s):match("^%d+:%d+:%d+:(%d+):"))
        if sealed > 0 and not seen[sealed] then
            seen[sealed] = true
            local n = PF.Count(sealed)
            if n > 0 then
                local c = PF.Crate(crate)
                out[#out + 1] = { item = sealed, n = n, favor = c and c.favor or 0, npc = c and c.npc, made = c and c.made, tier = c and c.tier or 0 }
            end
        end
    end
    table.sort(out, function(a, b) return a.item < b.item end)
    return out
end

-- All crates, those the character carries first, then by tier, raw before made goods.
function PF.Crates()
    local d = data()
    local out = {}
    for item in pairs(d and d.CRATE or {}) do
        local c = PF.Crate(item)
        if c then out[#out + 1] = c end
    end
    table.sort(out, function(a, b)
        if (a.have > 0) ~= (b.have > 0) then return a.have > 0 end
        if a.tier ~= b.tier then return a.tier < b.tier end
        if a.made ~= b.made then return not a.made end
        return a.item < b.item
    end)
    return out
end

---------------------------------------------------------------------------
-- Writs
---------------------------------------------------------------------------
local function store(create)
    if not AmisiaDB then return nil end
    local p = AmisiaDB.prof
    if type(p) ~= "table" then
        if not create then return nil end
        p = { chars = {} }
        AmisiaDB.prof = p
    end
    if type(p.writRep) ~= "table" then
        if not create then return nil end
        p.writRep = {}
    end
    return p.writRep
end

-- Keeps only whole writ ids with a gain of 1 to 10000 (a hand-edited file), at most REP_MAX.
function ns.ProfFavorLoaded(db)
    local p = type(db) == "table" and db.prof
    if type(p) ~= "table" or p.writRep == nil then return end
    if type(p.writRep) ~= "table" then p.writRep = nil return end
    local out, n = {}, 0
    for k, v in pairs(p.writRep) do
        if type(k) == "number" and k > 0 and k == math.floor(k) and type(v) == "number" and v > 0 and v <= 10000
            and v == math.floor(v) and n < REP_MAX then
            out[k] = v
            n = n + 1
        end
    end
    p.writRep = out
end

local function parseWrit(writ, s)
    local quest, item, n, rank, skill, npc, fac, level, rep, where =
        tostring(s):match("^(%d+):(%d+):(%d+):(%d+):(%d+):(%d+):([AH]?):(%d+):(%d+):?(.*)$")
    if not quest then return nil end
    local w = { writ = writ, quest = num(quest), item = num(item), n = num(n), rank = num(rank), skill = num(skill),
        faction = fac, level = num(level), rep = num(rep) }
    w.npc = num(npc) > 0 and ns.Prof.Npc(num(npc)) or nil
    w.point = w.npc and w.npc.point or point(where)
    return w
end

-- The writs of the data parsed once (the data does not change in a session): { [writ] = record }.
local parsed, itemRecipe
local function writs()
    if parsed then return parsed end
    local d = data()
    if type(d) ~= "table" then return {} end
    parsed = {}
    for writ, s in pairs(d.WRIT or {}) do
        local w = parseWrit(writ, s)
        if w then parsed[writ] = w end
    end
    return parsed
end
-- The writ of a quest from ns.PROF_WRIT_QUESTS (outside the lazy table: a turn-in builds nothing, D-28).
local function writOfQuest(q)
    local t = ns.PROF_WRIT_QUESTS
    return type(t) == "table" and t[q] or nil
end

-- The data's recipe that makes an item (the first), built once for the writs' items.
local function recipeFor(item)
    if not itemRecipe then
        itemRecipe = {}
        local want = {}
        for _, w in pairs(writs()) do want[w.item] = true end
        for _, skill in ipairs(ns.Prof.Skills()) do
            for _, r in ipairs(ns.Prof.Recipes(skill)) do
                if r.item > 0 and want[r.item] and not itemRecipe[r.item] then itemRecipe[r.item] = r end
            end
        end
    end
    return itemRecipe[item]
end

-- The reputation of a writ: the data's, else the own measurement, else that of another writ of its rank
-- (approx true); nil unknown.
function PF.Rep(w)
    if w.rep > 0 then return w.rep end
    local own = store(false)
    if own and own[w.writ] then return own[w.writ] end
    for writ, o in pairs(writs()) do
        if o.rank == w.rank then
            local r = o.rep > 0 and o.rep or own and own[writ]
            if r then return r, true end
        end
    end
    return nil
end

-- One writ with the character's state: have (writs), itemHave, recipe (the data's recipe that makes the item) and
-- known (the character knows it), active (its quest in the log).
function PF.Writ(writ)
    local base = writs()[tonumber(writ)]
    if not base then return nil end
    local w = {}
    for k, v in pairs(base) do w[k] = v end
    w.have = PF.Count(w.writ)
    w.itemHave = PF.Count(w.item)
    w.active = onQuest(w.quest)
    local r = recipeFor(w.item)
    if r then
        w.recipe = r
        w.known = ns.Prof.Known(r.spell, r.skill) == true
    end
    return w
end

-- The writs for the own faction (all without one): those the character carries or has taken first, then by rank,
-- profession and id.
function PF.Writs()
    local fac = ns.OwnFaction()
    local out = {}
    for writ, base in pairs(writs()) do
        if base.faction == "" or not fac or base.faction == fac then
            local w = PF.Writ(writ)
            if w then out[#out + 1] = w end
        end
    end
    table.sort(out, function(a, b)
        local ha, hb = a.have > 0 or a.active, b.have > 0 or b.active
        if ha ~= hb then return ha end
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.skill ~= b.skill then return a.skill < b.skill end
        return a.writ < b.writ
    end)
    return out
end

-- Who of the guild can make a writ's item (Crafters.ForItem), the own characters included.
function PF.Crafters(w)
    local Cr = ns.Crafters
    return Cr and Cr.ForItem and Cr.ForItem(w.item) or {}
end

---------------------------------------------------------------------------
-- The trade camp's quests and the trade faction
---------------------------------------------------------------------------
-- The one-time quests of the own faction (all without one), in their order: { quest, name, favor, npc, done }.
function PF.Intro()
    local d = data()
    local fac = ns.OwnFaction()
    local by, out = {}, {}
    for q, s in pairs(d and d.FAVORQ or {}) do
        local favor, f, pre, npc, name = tostring(s):match("^(%d+)|([AH]?)|(%d+)|(%d+)|(.*)$")
        if favor and (f == "" or not fac or f == fac) then
            by[q] = { quest = q, name = name, favor = num(favor), pre = num(pre), faction = f,
                npc = num(npc) > 0 and ns.Prof.Npc(num(npc)) or nil, done = questDone(q) }
        end
    end
    -- in chain order: the first has no pre-quest of the list
    local function depth(e, n)
        if n > 10 or not by[e.pre] then return 0 end
        return 1 + depth(by[e.pre], n + 1)
    end
    for _, e in pairs(by) do
        e.depth = depth(e, 0)
        out[#out + 1] = e
    end
    table.sort(out, function(a, b)
        if a.faction ~= b.faction then return a.faction < b.faction end
        if a.depth ~= b.depth then return a.depth < b.depth end
        return a.quest < b.quest
    end)
    return out
end

-- The own standing with the trade faction: { name, standing (1-8), value, max (within the standing) }, or nil.
function PF.Standing()
    local d = data()
    local fac = ns.OwnFaction()
    local id = fac and d and d.TFAC and d.TFAC[fac]
    if not id or type(_G.GetFactionInfoByID) ~= "function" then return nil end
    local name, _, standing, lo, hi, value = call(_G.GetFactionInfoByID, id)
    name, standing, lo, hi, value = ns.Plain(name), tonumber(ns.Plain(standing)), tonumber(ns.Plain(lo)),
        tonumber(ns.Plain(hi)), tonumber(ns.Plain(value))
    if type(name) ~= "string" or name == "" or not standing then return nil end
    return { name = name, standing = standing, value = (value or 0) - (lo or 0), max = (hi or 0) - (lo or 0) }
end

---------------------------------------------------------------------------
-- Specialisations
---------------------------------------------------------------------------
local function parseSpec(spell, s)
    local skill, group, needs, rank, level, quests, unlocks =
        tostring(s):match("^(%d+):(%w*):(%d+):(%d+):(%d+):([%d.]*):([%d.]*)$")
    if not skill then return nil end
    local p = { spell = spell, skill = num(skill), group = group, needs = num(needs), rank = num(rank), level = num(level),
        quests = {}, unlocks = {} }
    for q in quests:gmatch("%d+") do p.quests[#p.quests + 1] = num(q) end
    for r in unlocks:gmatch("%d+") do p.unlocks[#p.unlocks + 1] = num(r) end
    return p
end

-- What a quest asks to bring: { { item, n, have } }.
function PF.QuestCost(q)
    local d = data()
    local out = {}
    for id, n in tostring(d and d.QC and d.QC[q] or ""):gmatch("(%d+):(%d+)") do
        out[#out + 1] = { item = num(id), n = num(n), have = PF.Count(num(id)) }
    end
    return out
end

-- Whether a profession has specialisations in the data.
function PF.HasSpecs(skill)
    local d = data()
    for _, s in pairs(d and d.SPEC or {}) do
        if num(tostring(s):match("^(%d+):")) == tonumber(skill) then return true end
    end
    return false
end

-- The paths of a profession: { spell, name, group, needs, rank, level, unlocks, known, locked (another of its
-- group is known), missing (the path it needs is not known), quests = { { quest, name, done, active, npc, cost } }
-- of the own faction (all without one) } in the data's order of the spell ids within each group.
function PF.Specs(skill)
    local d = data()
    local fac = ns.OwnFaction()
    local out = {}
    for spell, s in pairs(d and d.SPEC or {}) do
        local p = parseSpec(spell, s)
        if p and p.skill == tonumber(skill) then
            p.name = ns.Prof.SpellName(spell) or ("#" .. spell)
            p.known = PF.Known(spell) == true
            local qs = {}
            for _, q in ipairs(p.quests) do
                local info = ns.Prof.Quest(q)
                local side = info and info.faction or ""
                if side == "" or not fac or side == fac then
                    qs[#qs + 1] = { quest = q, name = ns.Prof.QuestName(q), done = questDone(q) == true, active = onQuest(q),
                        npc = info and info.giver and ns.Prof.Npc(info.giver) or nil, point = info and info.point,
                        cost = PF.QuestCost(q) }
                end
            end
            p.quests = qs
            out[#out + 1] = p
        end
    end
    for _, p in ipairs(out) do
        for _, o in ipairs(out) do
            if o ~= p and o.group == p.group and o.known and not p.known then p.locked = o end
        end
        if p.needs > 0 and not PF.Known(p.needs) then p.missing = p.needs end
    end
    table.sort(out, function(a, b)
        if (a.needs > 0) ~= (b.needs > 0) then return a.needs == 0 end
        if a.group ~= b.group then return a.group < b.group end
        return a.spell < b.spell
    end)
    return out
end

---------------------------------------------------------------------------
-- The reputation a writ gives (measured at its turn-in)
---------------------------------------------------------------------------
local repMatch
local function repGain(text)
    if not repMatch then
        repMatch = {}
        for _, key in ipairs({ "FACTION_STANDING_INCREASED_DOUBLE_BONUS", "FACTION_STANDING_INCREASED_ACH_BONUS",
                               "FACTION_STANDING_INCREASED_BONUS", "FACTION_STANDING_INCREASED" }) do
            local fmt = type(_G[key]) == "string" and _G[key]:gsub("%%%.?%d*f", "%%s") or nil
            local m = fmt and ns.BuildMatcher and ns.BuildMatcher(fmt)
            if m then repMatch[#repMatch + 1] = m end
        end
    end
    for _, m in ipairs(repMatch) do
        local a = m(text)
        if a then
            for i = 2, #a do
                local n = type(a[i]) == "string" and a[i]:match("^%d+$") and tonumber(a[i])
                if n then return a[1], n end
            end
        end
    end
    return nil
end
PF.RepGain = repGain

local function clock() return type(GetTime) == "function" and GetTime() or 0 end
local turned      -- { writ, at } the writ quest turned in last, while its gain is awaited
local gains = {}  -- { faction, n, at } the gains of the last seconds not yet given to a turn-in
local otherAt    -- clock() of the last turn-in of another quest: a gain soon after it is that quest's

local function factionOk(name)
    local st = PF.Standing()
    -- without the client's name of the trade faction no gain can be told apart: nothing is kept
    return st ~= nil and name ~= nil and name == st.name
end

-- The smallest reading per writ: a character with a reputation bonus sees more than the writ gives.
local function remember(writ, n)
    local s = store(true)
    if not s or (s[writ] and s[writ] <= n) then return end
    local count = 0
    for _ in pairs(s) do count = count + 1 end
    if count >= REP_MAX and not s[writ] then return end
    s[writ] = n
    if ns.Fire then ns.Fire("PROF_CHANGED") end
end

local function prune(now)
    for i = #gains, 1, -1 do
        if now - gains[i].at > REP_WINDOW then table.remove(gains, i) end
    end
    if turned and now - turned.at > REP_WINDOW then turned = nil end
end

-- The writ awaiting its gain takes the trade faction's gain nearest to its turn-in; the gain is used up.
local function match()
    if not turned then return end
    local best, bestDt
    for i, g in ipairs(gains) do
        local dt = math.abs(g.at - turned.at)
        if dt <= REP_WINDOW and factionOk(g.faction) and (not best or dt < bestDt) then best, bestDt = i, dt end
    end
    if best then
        remember(turned.writ, gains[best].n)
        table.remove(gains, best)
        turned = nil
    end
end

ns.OnEvent("QUEST_TURNED_IN", function(q)
    q = tonumber(ns.Plain(q))
    local now = clock()
    prune(now)
    local writ = q and writOfQuest(q)
    if not writ then
        -- another quest (a sealed crate, the trade camp's quests): its gains, before or after, are not a writ's
        gains, turned, otherAt = {}, nil, now
        return
    end
    turned = { writ = writ, at = now }
    match()
end)

ns.OnEvent("CHAT_MSG_COMBAT_FACTION_CHANGE", function(text)
    text = ns.Plain(text)
    if type(text) ~= "string" then return end
    local faction, n = repGain(text)
    if not n or n <= 0 then return end
    local now = clock()
    prune(now)
    if not turned and otherAt and now - otherAt <= REP_WINDOW then return end
    gains[#gains + 1] = { faction = faction, n = n, at = now }
    match()
end)

ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.ProfFavorLoaded(AmisiaDB) end
end)

---------------------------------------------------------------------------
-- The item tooltip (prof.favorTooltip)
---------------------------------------------------------------------------
local GREY, GREEN, RED = { 0.56, 0.53, 0.64 }, "|cff40bf40", "|cffff2020"

local function itemLine(item, n, have)
    local name = PF.ItemName(item) or ("Item " .. item)
    local c = have >= n and GREEN or RED
    return ("%dx %s %s(%d)|r"):format(n, name, c, have)
end
PF.ItemLine = itemLine

local function npcText(npc)
    if not npc then return nil end
    local zone = npc.zone and ns.Prof.ZoneName(npc.zone)
    return zone and ("%s, %s"):format(npc.name or "?", zone) or npc.name
end
PF.NpcText = npcText

function PF.Tooltip(tip, id)
    -- only for the crates and writs (ns.PROF_FAVOR_ITEMS, outside the lazy table); the data is built out of combat
    local kind = id and type(ns.PROF_FAVOR_ITEMS) == "table" and ns.PROF_FAVOR_ITEMS[id]
    if not kind or not ns.Get("prof.favorTooltip") then return false end
    if not ns.DataLoaded("PROFESSIONS") and type(InCombatLockdown) == "function" and InCombatLockdown() then return false end
    local d = data()
    if not d then return false end
    if d.CRATE and d.CRATE[id] then
        local c = PF.Crate(id)
        if not c then return false end
        tip:AddLine(#c.bundles > 0 and L["Füllen mit einem von:"] or L["Inhalt unbekannt"], GREY[1], GREY[2], GREY[3])
        for _, b in ipairs(c.bundles) do tip:AddLine("  " .. itemLine(b.item, b.n, b.have), 1, 1, 1) end
        tip:AddLine(L["Gunst: %d · abgeben bei %s"]:format(c.favor, npcText(c.npc) or L["unbekannt"]), GREY[1], GREY[2], GREY[3])
        return true
    end
    local w = d.WRIT and d.WRIT[id] and PF.Writ(id)
    if w then
        tip:AddLine(L["Auftrag: %s"]:format(itemLine(w.item, w.n, w.itemHave)), GREY[1], GREY[2], GREY[3])
        tip:AddLine(L["Kunde: %s"]:format(npcText(w.npc) or (w.point and ns.Prof.ZoneName(w.point.map)) or L["unbekannt"]),
            GREY[1], GREY[2], GREY[3])
        local rep, approx = PF.Rep(w)
        if rep then
            tip:AddLine((approx and L["Ruf: etwa +%d"] or L["Ruf: +%d"]):format(rep), GREY[1], GREY[2], GREY[3])
        end
        local list = PF.Crafters(w)
        if #list > 0 and ns.Crafters and ns.Crafters.Text then
            tip:AddLine(L["Kann herstellen: %s"]:format(ns.Crafters.Text(list, 4)), GREY[1], GREY[2], GREY[3])
        end
        return true
    end
    local sealed = kind == 2 and PF.SealedCrate(id)
    if sealed then
        tip:AddLine(L["Gunst: %d · abgeben bei %s"]:format(sealed.favor, npcText(sealed.npc) or L["unbekannt"]),
            GREY[1], GREY[2], GREY[3])
        return true
    end
    return false
end

local tipHooked = false
ns.OnEvent("ADDON_LOADED", function(name)
    if name ~= ns.ADDON or tipHooked or not ns.OnItemTooltip then return end
    tipHooked = true
    ns.OnItemTooltip("favor", function(tip, _, id) return PF.Tooltip(tip, tonumber(id)) end)
end)
end)
