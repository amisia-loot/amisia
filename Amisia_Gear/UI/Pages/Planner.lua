-- The page "Ausrüstungsplaner" (F-149, D-77, D-80, spec docs/specs/2026-11-08-hub-reiter.md), the first
-- page of the tab Ausrüstung and the one place of the own targets (the window "Ausrüstungsziele" went
-- into it, D-80). Left a panel on the dressing room's background of the own race: at its top the own
-- name, level and the gear page's spec picker; the doll (UI/GearDoll.lua, ns.GoalsKit, T.PLANNER.DOLL):
-- the model between two columns of eight slots as on the character frame, the weapons under it, each
-- slot the target (the own pick first, D-55), with "Angelegt" what is worn, with "Wunsch" the wish, in its quality's frame
-- (green: worn), beside it a square with the enchantment on the worn item or "+" (a click lists what
-- fits with its gain); under it the switch Ziele | Angelegt | Wunsch (the wishes: per slot the first by
-- priority, else what is worn), the score ("Wertung 350 · +130" over its
-- bar, the tooltip: now, the best at the level, the six biggest stat changes) and the red button "Vorlagen"
-- (Gear/Templates.lua, F-239: fill the empty rows, a plan per level, Pre-Raid, the simulation's sets, a pasted list;
-- last "Zurücksetzen", which was the button here before).
-- Right the tabs Vorschläge | Ziele | Wunschliste, a warning while an own pick is not used,
-- "Optionen" (weapon plan, sources, play style; its tooltip: why these weights) and the search box
-- (names, or an item link or id: that item as the own pick); under them the slot's name, "Stufe [lo]
-- - [hi]", Meine Stufe | Alle (Ziele: "N/17 Ziele" over its bar and the filters); the list: icon,
-- name, "Stufe N · source", the gain, the source's symbol and the wish star; Wunschliste groups the wishes
-- by where they come from (raid, dungeon, profession, zone), the place with the most first ("Wunsch" under
-- the doll opens it). Vorschläge starts with
-- "Deine Wahl" (the own pick with its X, "Überholt ... Übernehmen", "Passt nicht zum Waffenplan") and
-- ends with "+ N weitere ohne bekannte Quelle" when scanned gear of unknown source passes the list's
-- filters (Gear/NoSource.lua, F-175, D-107): a click (the setting bis.noSource, also under "Optionen")
-- puts them into the list by gain, each with "Quelle unbekannt" and a grey "?" for its source;
-- a click on a row makes it the own pick of its slot (again: lifts it). Ziele lists the slots by
-- section; a click shows that slot's suggestions. The side bar's marks are the catalog's set
-- categories (Gear/Catalog.lua): one shows that category's sets in the list instead. State in
-- settings.bis (planSlot, planTab, planLo, planHi, planFilter, planDoll, slotFilter: "all" for the list of
-- every slot, F-252); over the list on the tab Vorschläge the class crests and "Alle Plätze" (D-190); the set category, the open
-- set and the search text only in memory. Nothing is sent.
-- F-257 (D-188): a click on the own name at the top left lists the nine classes; another class makes the page that
-- class's plan (ns.BisWithPlan: its spec, weapon plan and picks in AmisiaDB.bis.plans, no ownership): the doll wears
-- its targets, "Plan für: <Klasse> · <Spec>" leads the list's title, Ziele and Wunschliste are grey, the score, the
-- enchant squares, the stars and the row menus go. The class is kept in memory only: after /reload the own one.
-- F-277 (D-207): a guild member's gear (ns.ShowMemberGear from the members page, Gear/MemberGear.lua): the head "<Name>
-- Stufe 60 · <Spec>" in the class colour, "Stand: jetzt" or "Stand: vor 3 Std." where the switch was, the doll with the
-- member's items (the tooltip of the item string: enchantment and random suffix), the score with the member's spec
-- (or the class's first) and items; the list one row per slot (name, "Kopf · Stufe 60", the share of the score; "leer"),
-- a grey note over it while asking ("Wird geladen ...", an older Amisia, not shared, nothing yet). Ziele, Wunschliste and
-- Vorlagen grey, no spec picker, options, search, enchant squares or "Alle Plätze"; the crests, "Meine (Name)",
-- ns.ShowPlanner and the side bar's marks leave it. The member is kept in memory only (planMember).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local PL = T.PLANNER
local LAY = T.LAYOUT
local Gear = ns.Gear
local K = ns.GearPageKit
local DK = ns.GoalsKit
local Cat = ns.Catalog
local NSR = ns.GearNoSource
local GREY, GREEN = T.GREY, "|cff4fd06a"
local NORM = { FINGER2 = "FINGER1", TRINKET2 = "TRINKET1" }
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "

-- The panel's width: LEFT_RATIO of the page's width now (D-71), LEFT_MIN to LEFT_MAX; the right half
-- starts GAP after it.
local function leftW()
    local w = math.floor((T.PAGE_W_NOW or T.PAGE_W) * PL.LEFT_RATIO)
    return math.max(PL.LEFT_MIN, math.min(PL.LEFT_MAX, w))
end

local setCat, openSet   -- the set category of a side bar mark (nil: the tabs) and its open set
local query = ""        -- the search text
local planClass         -- F-257: the class planned for, nil the own character (memory only, D-188)
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local function planned() return planClass ~= nil end
local planMember        -- F-277: the guild member shown (full name), nil the own character (memory only)
local memberStatus      -- what MemberGear.Ask or the last MEMBER_GEAR said about planMember
-- Ziele, Wunschliste and the wish star are the own character's: not in a plan, not for a member
local function ownOnly() return planClass ~= nil or planMember ~= nil end
local function className(class)
    local names = _G.LOCALIZED_CLASS_NAMES_MALE
    return type(names) == "table" and names[class] or class
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------

local function state() return K.state() end
local function ownLevel() return math.max(1, math.min(tonumber(UnitLevel("player")) or 1, Gear.Cap())) end
local function levelOf(id)
    local row = Gear.Item(id)
    return row and tonumber(row[4]) or 0
end

local TABS = { suggest = true, goals = true, wish = true }
local FILTERS = { "all", "todo", "bag", "ench" }
local FILTER_OK = { all = true, todo = true, bag = true, ench = true }
local function filter()
    local v = state().planFilter
    return FILTER_OK[v] and v or "all"
end
-- the doll: the targets, what is worn ("Angelegt") or the wishes ("Wunsch"); an older saved
-- planWorn is "Angelegt"
local DOLL_MODES = { worn = true, wish = true }
local function dollMode()
    local st = state()
    if DOLL_MODES[st.planDoll] then return st.planDoll end
    return st.planWorn and "worn" or "goals"
end
local function setDollMode(m)
    local st = state()
    st.planDoll, st.planWorn = DOLL_MODES[m] and m or nil, nil
    ns.Refresh()
end
local function shownTab()
    -- a plan has neither goals nor wishes (F-257)
    if planClass then return "suggest" end
    local t = state().planTab
    return TABS[t] and t or "suggest"
end

-- The level range of the list: saved, else 1 to the own level ("Meine Stufe", follows the level).
local function range()
    local st = state()
    local lo, hi = tonumber(st.planLo), tonumber(st.planHi)
    if not (lo and hi and lo >= 1 and hi <= Gear.Cap() and lo <= hi and lo % 1 == 0 and hi % 1 == 0) then
        st.planLo, st.planHi = nil, nil
        return 1, ownLevel()
    end
    return lo, hi
end

-- fn run in the plan of the chosen class (at the range's top), or for the own character (F-257).
local function inPlan(fn)
    return function(...)
        local _, hi = range()
        return ns.BisWithPlan(planClass, hi, fn, ...)
    end
end

local function setRange(lo, hi)
    local st = state()
    if lo == 1 and hi == ownLevel() then lo, hi = nil, nil end
    st.planLo, st.planHi = lo, hi
    ns.Refresh()
end

-- The chosen slot: the saved one, else the first with an upgrade, else the first.
local function chosenSlot(res)
    local s = state().planSlot
    if ns.BIS_SLOT_NAME[s] then return s end
    for _, sl in ipairs(Gear.SLOTS) do
        if res and res.state[sl.key] == "upgrade" then return sl.key end
    end
    return Gear.SLOTS[1].key
end

-- The slot filter over the list (F-252): "all" shows every slot's best ones by slot (settings.bis.slotFilter),
-- nil the chosen slot alone; the second ring and trinket share the first one's symbol and group.
local function allSlots() return state().slotFilter == "all" end
local SECOND = { FINGER2 = true, TRINKET2 = true }

local function wished(id)
    local c = ns.BisChar()
    return c ~= nil and type(c.wish) == "table" and c.wish[id] ~= nil
end

-- The slot a row's item becomes the own pick of: the chosen one when it fits there (both rings,
-- both trinkets), else the item's own.
local function pickSlot(slotKey, chosen)
    if slotKey and (NORM[slotKey] or slotKey) == (NORM[chosen] or chosen) then return chosen end
    return slotKey
end

local function hasPicks(o)
    local c = ns.BisPlanEntry()
    local t = c and type(c.pick) == "table" and o.spec and c.pick[o.spec]
    return type(t) == "table" and next(t) ~= nil
end

---------------------------------------------------------------------------
-- A guild member's gear (F-277)
---------------------------------------------------------------------------

-- the rows of the member's list: the 17 rows of the targets, then the tabard (no shirt: not shared)
local MEMBER_SLOTS = {}
for _, sl in ipairs(Gear.SLOTS) do MEMBER_SLOTS[#MEMBER_SLOTS + 1] = { key = sl.key, inv = sl.inv, name = sl.name } end
MEMBER_SLOTS[#MEMBER_SLOTS + 1] = { key = "TABARD", inv = 19, name = L["Wappenrock"] }

local function memberState()
    local MG = ns.MemberGear
    return MG and planMember and MG.Get(planMember) or nil
end

-- The state's items: { [inventory slot] = { id, str (the client's item string) } }.
local function memberItems(s)
    local MG, out = ns.MemberGear, {}
    for inv, c in pairs(s and type(s.items) == "table" and s.items or {}) do
        local id = tonumber(tostring(c):match("^(%d+)"))
        local str = id and MG.ItemString(c)
        if str then out[inv] = { id = id, str = str } end
    end
    return out
end

-- The member's spec as the gear data names it, or nil.
local function memberSpec(s)
    if not (s and s.spec) then return nil end
    for _, sp in ipairs(Gear.Specs(s.class)) do
        if sp.key == s.spec then return sp end
    end
    return nil
end

-- Each worn item's score with the member's spec (else the class's first) at the member's level, and their sum.
local function memberScores(s, items)
    local out, total = {}, 0
    local sp = memberSpec(s) or Gear.Specs(s.class)[1]
    if not (sp and Gear.Available()) then return out, 0 end
    local o = { class = s.class, spec = sp.key, kind = ns.Get("bis.kind") or "Speedrun",   -- l10n-ok: setting key
        level = math.max(1, math.min(tonumber(s.lvl) or 1, Gear.Cap())) }
    for _, sl in ipairs(Gear.SLOTS) do
        local it = items[sl.inv]
        local v = it and Gear.ScoreLink(it.str, sl.key, o)
        if type(v) == "number" then
            out[sl.inv] = v
            total = total + v
        end
    end
    return out, total
end

-- The grey line while asking, or why nothing comes; nil once the state is there.
local function memberNote(s)
    local st, name = memberStatus, planMember
    if st == "old" then return L["%s hat eine ältere Amisia-Version."]:format(name) end
    if st == "private" then return L["%s teilt die Ausrüstung nicht."]:format(name) end
    if st == "asked" or (st == "inspect" and not (s and s.live)) or (st == "wait" and not s) then return L["Wird geladen ..."] end
    if not s then return L["Noch keine Ausrüstung von %s. Sie kommt, sobald %s online ist."]:format(name, name) end
    return nil
end

-- "Stand: jetzt" (seen under a minute ago, or read through the inspect), else "Stand: vor 3 Std.".
local function memberAge(s)
    local seen = tonumber(s.seen) or tonumber(s.at) or 0
    if s.live or time() - seen < 60 then return L["Stand: jetzt"] end
    local GO = ns.GuildOrders
    return L["Stand: %s"]:format(GO and GO.AgeText(seen) or "?")
end

local function itemLevelOf(id)
    local lv = levelOf(id)
    if lv > 0 then return lv end
    local f = C_Item and C_Item.GetItemInfo
    return type(f) == "function" and tonumber((select(5, f(id)))) or 0
end

-- The list: the note, then a row per slot (the item or "leer").
local function memberRows(s, items)
    local rows = {}
    local note = memberNote(s)
    if note then rows[1] = { note = note } end
    if not s then return rows end
    local scores, total = memberScores(s, items)
    for _, sl in ipairs(MEMBER_SLOTS) do
        local it = items[sl.inv]
        rows[#rows + 1] = { memberRow = true, key = sl.key, slotName = sl.name, id = it and it.id, str = it and it.str,
            level = it and itemLevelOf(it.id) or 0, score = scores[sl.inv], total = total }
    end
    return rows, total
end

---------------------------------------------------------------------------
-- The rows: suggestions, wishes, search hits, sets
---------------------------------------------------------------------------

-- What an item brings the own character, as a row: { id, slotKey, level, owned, gain, mine, upgrade, why }.
local function measured(id, o, slotKey)
    local gain, sk, mine = ns.BisGain(id, o)
    local owned = ns.BisOwned(id)
    local e = { id = id, level = levelOf(id), owned = owned }
    if type(gain) == "number" then
        e.slotKey, e.gain, e.mine = slotKey or sk, gain, mine
        e.upgrade = owned ~= "worn" and ns.BisIsUpgrade(gain, mine) or false
    else
        e.slotKey, e.why = slotKey, sk
    end
    return e
end

-- Where a source is, as a group of the wish list: { key, label, art }: the raid or dungeon, the
-- profession, else the zone (quests, vendors, rares, world drops), else the source's own text.
local function wishPlace(rec)
    local k = rec[1]
    if k == "D" or k == "X" then
        local key = Gear.PlaceOf(rec)
        if key then return key, Gear.PlaceName(rec) or "?", k end
    elseif k == "C" then
        return "C:" .. tostring(rec[2]), Gear.PROFESSIONS[rec[2]] or tostring(rec[2]), k
    end
    local key = Gear.PlaceOf(rec)
    local z = key and tonumber(key:match("^Z:(%-?%d+)$"))
    if z then return key, Gear.ZoneName(z) or key, k end
    local text = Gear.SourceText(rec, true)
    if text and text ~= "" then return "T:" .. text, text, k end
    return nil
end

-- The wishes by where they come from (the own sources, else all): each place counts a wish once,
-- the places with the most open wishes first; every wish stands under the first of its places in
-- that order, a wish of unknown source under "Quelle unbekannt", the wishes you have at the end
-- under "Schon da". Rows: a head { wishHead, label, count, art }, then its wishes.
local function wishRows(o)
    local list = ns.Wishes()
    local count, label, art, placesOf, recOf = {}, {}, {}, {}, {}
    for _, w in ipairs(list) do
        local keys, seen = {}, {}
        recOf[w.id] = seen
        if not w.owned then
            local recs = Gear.Sources(w.id, o)
            if #recs == 0 then recs = Gear.Sources(w.id) end
            for _, rec in ipairs(recs) do
                local key, text, kind = wishPlace(rec)
                if key and not seen[key] then
                    seen[key] = rec
                    keys[#keys + 1] = key
                    count[key] = (count[key] or 0) + 1
                    label[key] = label[key] or text
                    art[key] = art[key] or kind
                end
            end
        end
        placesOf[w.id] = keys
    end
    local function before(a, b)
        if count[a] ~= count[b] then return count[a] > count[b] end
        if label[a] ~= label[b] then return label[a] < label[b] end
        return a < b
    end
    local groups, order = {}, {}
    local function add(key, w)
        if not groups[key] then
            groups[key] = {}
            order[#order + 1] = key
        end
        local g = groups[key]
        g[#g + 1] = w
        -- the row names the source at its group's place
        w.rec = recOf[w.id][key]
    end
    for _, w in ipairs(list) do
        local keys = placesOf[w.id]
        if w.owned then
            add("~owned", w)
        elseif #keys == 0 then
            add("~unknown", w)
        else
            table.sort(keys, before)
            add(keys[1], w)
        end
    end
    local LAST = { ["~unknown"] = 1, ["~owned"] = 2 }
    table.sort(order, function(a, b)
        if LAST[a] or LAST[b] then return (LAST[a] or 0) < (LAST[b] or 0) end
        local na, nb = #groups[a], #groups[b]
        if na ~= nb then return na > nb end
        return before(a, b)
    end)
    local rows = {}
    for _, key in ipairs(order) do
        local g = groups[key]
        local text = key == "~owned" and L["Schon da"] or key == "~unknown" and L["Quelle unbekannt"] or label[key]
        rows[#rows + 1] = { wishHead = true, label = text, count = #g, art = art[key] }
        for _, w in ipairs(g) do
            local e = measured(w.id, o, w.slotKey)
            e.slotName, e.rec = w.slot, w.rec
            rows[#rows + 1] = e
        end
    end
    return rows, #list
end

-- The suggestions of a slot in the level range: up to the own level the slot's ranking (the own
-- sources, exclusions and play style, ns.BisRanking), above it the same calculation at the range's
-- top (ns.BisFor); with the setting bis.epicWorld both with the epic world drops (marked world, ranked
-- lower, D-59 Nachtrag); kept per slot and range until the targets or the choice change. The first one that
-- is no world drop is the slot's best on the range ("BiS" in its line, F-252).
local memo = { rows = {} }
local function suggestions(res, o, slot, lo, hi)
    if memo.res ~= tostring(res) then memo.res, memo.rows = tostring(res), {} end
    local key = table.concat({ slot, lo, hi }, "|")
    if memo.rows[key] then return memo.rows[key] end
    local rows = {}
    if hi <= o.level then
        for _, r in ipairs((ns.BisRanking(slot, PL.RANK_N))) do
            local lv = levelOf(r.id)
            if lv >= lo and lv <= hi then
                rows[#rows + 1] = { id = r.id, slotKey = slot, level = lv, owned = r.owned, gain = r.gain, mine = r.mine,
                    upgrade = r.upgrade, switch = r.switch, world = r.world }
            end
        end
    else
        local b = ns.BisFor(o.class, o.spec, hi, { sources = o.sources, plan = o.plan, kind = o.kind, exclude = o.exclude,
            faction = o.faction, style = o.style, worldEpic = o.worldEpic, prof = o.prof, skills = ns.BisSkillsAt(o, hi) })
        local list = b[NORM[slot] or slot] or {}
        if b.world then list = Gear.MergeWorld(list, Gear.WorldList(b, slot)) end
        for i = 1, math.min(PL.RANK_N, #list) do
            local id = list[i][1]
            local lv = levelOf(id)
            if lv >= lo and lv <= hi then
                local e = measured(id, o, slot)
                e.world = list[i].world
                rows[#rows + 1] = e
            end
        end
    end
    -- an epic world drop is never the target (D-59 Nachtrag): "BiS" is the best one besides them
    for _, r in ipairs(rows) do
        if not r.world then r.best = true break end
    end
    memo.rows[key] = rows
    return rows
end

local function noSuggestion(res, slot, lo, hi)
    if slot == "OFFHAND" and res.plan == "2H" then return L["Die Zweihandwaffe belegt beide Hände."] end
    if lo > 1 or hi < Gear.Cap() then return L["Keine Vorschläge auf Stufe %d-%d."]:format(lo, hi) end
    return L["Für diesen Slot gibt es keine Option in den Daten."]
end

-- An item link or an item id typed or pasted into the search box, else nil.
local function linkedItem(text)
    if not text:find("%S") then return nil end
    local id = ns.ItemID(text)
    if not id then id = tonumber(text:match("^%s*(%d+)%s*$")) end
    return id and id > 0 and id or nil
end

-- The line "Deine Wahl" over the suggestions (F-112): the own pick of the slot (also one kept but not
-- used) with the hint under it: not with the weapon plan, the character cannot wear it, or overtaken
-- by the ranking's best ("Übernehmen").
local function pickRow(res, chosen)
    local stored = ns.BisPick(chosen)
    local e = { pickRow = true, slot = chosen, stored = stored }
    if not stored then return e end
    local unused = res.ownUnused and res.ownUnused[chosen]
    if unused == "plan" then
        e.hint = T.ORANGE .. L["Passt nicht zum Waffenplan"] .. "|r"
    elseif unused then
        e.hint = T.ORANGE .. L["Das kann dein Charakter nicht tragen."] .. "|r"
    else
        local over = ns.BisOvertaken(chosen)
        if over then
            e.hint = L["Überholt: %s ist %s besser"]:format(K.itemText(over.id),
                over.pct and ("+%d %%"):format(over.pct) or ("+%d"):format(math.floor(over.gain + 0.5)))
            e.take = over.id
        end
    end
    local first = res[chosen] and res[chosen][1]
    e.unknown = first and first.own and first.unknown or nil
    return e
end

-- The rows the list shows now and the line over it.
local function listRows(res, o, chosen, lo, hi)
    local rows, title = {}, nil
    local linked = linkedItem(query)
    if linked then
        -- an item link or id: that item, a click makes it the own pick (the field "Item-Link oder ID")
        local e = measured(linked, o)
        e.linkRow = true
        rows[1] = e
        title = L["Item-Link oder ID"]
    elseif query:find("%S") then
        local hits, n = Cat.Search(query, lo, hi, o)
        for _, e in ipairs(hits) do rows[#rows + 1] = e end
        if n == 0 then rows[1] = { note = L["Kein Item gefunden."] } end
        title = L["Suche: %d Treffer"]:format(n)
    elseif setCat then
        for _, c in ipairs(Cat.CATS) do if c.key == setCat then title = c.label end end
        for _, s in ipairs(Cat.Sets(setCat, lo, hi)) do
            local open = s.id == openSet
            rows[#rows + 1] = { set = s, open = open }
            if open then
                for _, e in ipairs(Cat.Pieces(s.id, o)) do
                    e.piece = true
                    rows[#rows + 1] = e
                end
            end
        end
        if #rows == 0 then rows[1] = { note = L["Keine Sets dieser Art auf Stufe %d-%d."]:format(lo, hi) } end
    elseif shownTab() == "wish" then
        local n
        rows, n = wishRows(o)
        title = L["Wunschliste (%d)"]:format(n)
        if #rows == 0 then rows[1] = { note = L["Noch keine Wünsche: der Stern einer Zeile merkt ein Item."] } end
    elseif shownTab() == "goals" then
        local p = ns.BisProgress(res)
        for _, e in ipairs(DK.goalItems(res, p, filter(), DK.unenchanted())) do
            if e.header then
                rows[#rows + 1] = e
            else
                e.goal, e.chosen = true, e.key == chosen
                rows[#rows + 1] = e
            end
        end
        if #rows == 0 then rows[1] = { note = L["Kein Platz mit diesem Filter."] } end
    elseif allSlots() then
        -- every slot (F-252): its head (a click shows it alone), then its best ALL_N on the level range;
        -- a row there becomes the own pick of its group's slot
        for _, sl in ipairs(Gear.SLOTS) do
            if not SECOND[sl.key] then
                local shown = suggestions(res, o, sl.key, lo, hi)
                rows[#rows + 1] = { slotHead = sl.key, label = sl.name, count = #shown }
                local n = 0
                for _, e in ipairs(shown) do
                    if n >= PL.ALL_N then break end
                    if e.id then
                        n = n + 1
                        rows[#rows + 1] = setmetatable({ allView = true }, { __index = e })
                    end
                end
            end
        end
        title = L["Alle Plätze"]
    else
        rows[1] = pickRow(res, chosen)
        -- the scanned gear of unknown source that passes the same filters: by gain among the others
        -- while the setting is on, else only counted in the last line (D-107)
        local extra = NSR and NSR.For(chosen, o, res, lo, hi, tostring(res)) or {}
        local shown = suggestions(res, o, chosen, lo, hi)
        -- an own set with every weight 0 (F-230) ranks nothing: say so instead of a list of zeros
        local ownSet = Gear.OwnOn(o.class, o.spec, o.kind) and select(2, Gear.OwnPick(o.class, o.spec))
        if ownSet and ns.OwnWeights and ns.OwnWeights.AllZero(ownSet) then shown, extra = { { note = L["Alle Gewichte sind 0."] } }, {} end
        if #extra > 0 and NSR.On() then shown = NSR.Merge(shown, extra) end
        for _, e in ipairs(shown) do rows[#rows + 1] = e end
        title = ns.BIS_SLOT_NAME[chosen] or chosen
        if #rows == 1 then rows[2] = { note = noSuggestion(res, chosen, lo, hi) } end
        if #extra > 0 then rows[#rows + 1] = { more = #extra, on = NSR.On() } end
    end
    for _, e in ipairs(rows) do
        -- a link or id becomes the chosen slot's pick (refused with the reason when it does not fit); whether it is
        -- the pick now is read here, in the plan's scope (a row filled later while scrolling is outside it)
        if e.id then
            e.pickSlot = e.linkRow and chosen or (e.allView and e.slotKey) or pickSlot(e.slotKey, chosen)
            e.ownPick = ns.BisPick(e.pickSlot) == e.id
        end
    end
    return rows, title
end

---------------------------------------------------------------------------
-- A row of the list
---------------------------------------------------------------------------

-- A symbol of the client (def: { atlas } or { file }) on tex, shown; hidden when the client lacks it.
local function setArt(tex, def)
    if def and def.atlas and W.HasAtlas(def.atlas) then
        tex:SetAtlas(def.atlas, false)
        tex:Show()
        return true
    elseif def and def.file and not (GetFileIDFromPath and GetFileIDFromPath(def.file) == nil) then
        tex:SetTexture(def.file)
        if def.coords then tex:SetTexCoord(unpack(def.coords)) else tex:SetTexCoord(0, 1, 0, 1) end
        tex:Show()
        return true
    end
    tex:Hide()
    return false
end

local function firstSource(id, o)
    return Gear.Sources(id, o)[1] or Gear.Sources(id)[1]
end

local function setStar(b, on) W.WishStar(b, on) end

-- The gain in percent of the worn item's score; with nothing worn in the slot "neu".
local function gainOf(e)
    -- a plan's pick is what its rows are measured against (F-257)
    if e.owned == "worn" then return GREEN .. (planned() and L["gewählt"] or L["angelegt"]) .. "|r" end
    if e.switch then return L["Wechsel"] end
    if type(e.gain) == "number" and e.gain > 0 and not (type(e.mine) == "number" and e.mine > 0) and not planned() then
        return GREEN .. L["neu"] .. "|r"
    end
    return DK.pctText(e.gain, e.mine, e.upgrade)
end

-- A source as the row's line names it: "<Dungeon> - <Boss>", "<Beruf> <Rang>", "Quest: <Titel>"
-- (without its level and zone), else the gear page's short text.
local function sourceLine(rec, e, o)
    local k = rec and rec[1]
    if k == "D" or k == "X" then
        return ("%s - %s%s"):format(Gear.PlaceName(rec) or "?", rec[3] or "?",
            Gear.IsBonusBoss(rec[2], rec[3]) and (" " .. L["(Bonus-Boss)"]) or "")
    elseif k == "C" then
        return ("%s %d"):format(Gear.PROFESSIONS[rec[2]] or tostring(rec[2]), rec[3] or 0)
    elseif k == "Q" then
        local t = (Gear.SourceText(rec, true) or ""):gsub(" %(%d+%)", "", 1)
        return t:match("^(.-), ") or t
    end
    return K.sourceText(e.id, o)
end

-- The grey line under the name: "Stufe 25 · Kral der Klingenhauer - Roogug", "Stufe 32 · Schneiderei
-- 150", "Quest: Endlich frei" (a quest without the level); a wish its slot first.
local function subOf(e, o, rec)
    local parts = {}
    if e.slotName then parts[#parts + 1] = e.slotName end
    local quest = rec and rec[1] == "Q" and not e.owned and e.gain
    if (e.level or 0) > 0 and not quest then parts[#parts + 1] = L["Stufe %d"]:format(e.level) end
    local src
    if e.owned then
        src = K.OWNED_TEXT[e.owned]
    elseif not e.gain and e.why then
        src = e.why
    else
        src = sourceLine(rec, e, o)
        -- no source at all (D-107): said instead of one
        if not rec and (src == nil or src == "") then src = L["Quelle unbekannt"] end
    end
    if src and src ~= "" then parts[#parts + 1] = src end
    -- the slot's best on the level range first, in gold (F-252)
    local head = e.best and (T.GOLD_TEXT .. "BiS|r" .. (#parts > 0 and (GREY .. " · |r") or "")) or ""
    return head .. GREY .. table.concat(parts, " · ") .. "|r"
end

-- The symbol of a source's kind; a crafted item the profession's own icon.
local function srcArt(rec)
    if not rec then return nil end
    if rec[1] == "C" and ns.Prof and ns.Prof.ICONS and ns.Prof.ICONS[rec[2]] then
        return { file = ns.Prof.ICONS[rec[2]], coords = PL.ICON_COORDS }
    end
    return PL.SRC_ICONS[rec[1]]
end

-- What a click on a row's source symbol opens (F-157): a dungeon or raid at the boss that drops the
-- item, a crafted item's recipe on the page Berufe, a quest's reward the quest on the page Quests
-- (F-348). Returns the action and its tooltip line, or nil.
local function srcAction(rec, id)
    if not (rec and id) then return nil end
    if rec[1] == "D" or rec[1] == "X" then
        local key = ns.Dungeons and ns.Dungeons.SourceKey(rec)
        if key and ns.ShowDungeonItem then
            return function() ns.ShowDungeonItem(key, id) end,
                L["Klick: %s öffnen, beim Boss mit diesem Item."]:format(Gear.PlaceName(rec) or key)
        end
    elseif rec[1] == "C" and ns.Prof and ns.Prof.RecipeForItem and ns.ShowRecipe then
        local r, skill = ns.Prof.RecipeForItem(id, rec[2])
        if r then
            return function() ns.ShowRecipe(skill, r.spell) end, L["Klick: das Rezept unter Berufe öffnen."]
        end
    elseif rec[1] == "Q" and tonumber(rec[7]) and tonumber(rec[7]) > 0 then
        -- F-348: the quest on the page Quests (module "Quests"); without the module what turns it on
        local qid = tonumber(rec[7])
        if ns.ShowQuest then
            return function()
                local ok, why = ns.ShowQuest(qid, id)
                if not ok then ns.msg(why or L["Diese Quest kann Amisia nicht zeigen."]) end
            end, L["Klick: die Quest unter Quests öffnen, mit jedem Schritt bis zum Item."]
        end
        return function() ns.msg(L["Die Quest zeigt das Modul Quests: Einstellungen > Module > Quests anhaken, dann /reload."]) end,
            L["Klick: wie du das Modul Quests einschaltest, das die Quest zeigt."]
    end
    return nil
end

local function hideItemParts(r)
    r.frame:Hide()
    r.src:Hide()
    r.srcQ:Hide()
    r.star:Hide()
    r.gain:SetText("")
end

local function setIcon(r, id, link)
    r.frame:Show()
    r.icon:SetTexture(DK.iconOf(id) or DK.QUESTION)
    local q = DK.qualityOf(id, link)
    local c = T.QUALITY_RGB[q or 1] or T.QUALITY_RGB[1]
    DK.setRing(r.frame, c[1], c[2], c[3])
end

-- "Deine Wahl: <item>" with its source, or the line without a pick; the red X, "Übernehmen".
local function fillPickRow(r, e)
    hideItemParts(r)
    if e.stored then
        setIcon(r, e.stored)
        r.name:SetText(DK.ownMark() .. L["Deine Wahl: %s"]:format(K.itemText(e.stored)))
        local src = e.unknown and L["unbekannt"] or K.sourceText(e.stored, nil, nil)
        r.sub:SetText(e.hint or (GREY .. (src ~= "" and src or L["unbekannt"]) .. "|r"))
        r.del:Show()
    else
        r.name:SetText(GREY .. L["Keine eigene Wahl: Amisia nimmt das Beste."] .. "|r")
        r.sub:SetText(GREY .. L["Klick auf eine Zeile: deine Wahl für diesen Platz."] .. "|r")
    end
    r.take.id = e.take
    r.take:SetShown(e.take ~= nil)
    r.sel:Show()
end

-- A slot of the goals list: its target (or the worn item where the slot has none), "Kopf · source".
local function fillGoalRow(r, e, o)
    local opt = e.opt
    if not opt then
        hideItemParts(r)
        r.name:SetText(T.GOLD_TEXT .. e.name .. "|r")
        r.sub:SetText(GREY .. K.noOptionText(e) .. "|r")
        if e.chosen then r.sel:Show() end
        return
    end
    setIcon(r, opt.id)
    local mark = opt.own and DK.ownMark() or (opt.pick and (T.GOLD_TEXT .. "BiS|r ") or "")
    r.name:SetText(mark .. K.itemText(opt.id))
    local src = opt.owned and K.OWNED_TEXT[opt.owned] or (opt.unknown and L["unbekannt"]) or K.sourceText(opt.id, o, opt.pick)
    r.sub:SetText(T.GOLD_TEXT .. e.name .. "|r" .. GREY .. (src ~= "" and (" · " .. src) or "") .. "|r")
    r.gain:SetText(gainOf(opt))
    local rec = firstSource(opt.id, o)
    setArt(r.src, srcArt(rec))
    setStar(r.star, wished(opt.id))
    r.star:Show()
    if e.chosen then r.sel:Show() end
end

-- A slot of a member's list (F-277): the item in its quality's ring, "Kopf · Stufe 60", its share of the score; an
-- empty slot its art and "leer".
local function fillMemberRow(r, e)
    hideItemParts(r)
    if not e.id then
        r.frame:Show()
        r.icon:SetTexture(PL.SLOT_ART[e.key] or DK.QUESTION)
        local c = PL.STATE_COLOR.todo
        DK.setRing(r.frame, c[1], c[2], c[3])
        r.name:SetText(GREY .. e.slotName .. "|r")
        r.sub:SetText(GREY .. L["leer"] .. "|r")
        return
    end
    setIcon(r, e.id)
    r.name:SetText(K.itemText(e.id))
    local parts = { e.slotName }
    if (e.level or 0) > 0 then parts[2] = L["Stufe %d"]:format(e.level) end
    r.sub:SetText(GREY .. table.concat(parts, " · ") .. "|r")
    if e.score and e.total > 0 then r.gain:SetText(("%d %%"):format(math.floor(e.score / e.total * 100 + 0.5))) end
end

-- The right end of the name and its line: before the gain (an item), before the X and "Übernehmen"
-- ("Deine Wahl") or the row's end (a head, a note).
local function textRight(r, right)
    if r.textAt == right then return end
    r.textAt = right
    r.name:SetPoint("TOPRIGHT", -right, PL.NAME_Y)
    r.sub:SetPoint("TOPRIGHT", -right, PL.SUB_Y)
end

local function fillRow(r, e)
    r.sel:Hide()
    r.del:Hide()
    r.take:Hide()
    if e.pickRow then
        local right = PL.END
        if e.stored then right = right + T.RESET + PL.END end
        if e.take then right = right + r.take:GetWidth() + PL.END end
        textRight(r, right)
    elseif e.header or e.note or e.more or e.wishHead or e.slotHead then
        textRight(r, PL.END)
    else
        textRight(r, r.textR)
    end
    local o = r:GetParent().opts
    if e.memberRow then return fillMemberRow(r, e) end
    if e.pickRow then return fillPickRow(r, e) end
    if e.header then
        hideItemParts(r)
        r.name:SetText(T.GOLD_TEXT .. e.header.label .. "|r")
        r.sub:SetText(GREY .. L["%d von %d hast du"]:format(e.have, e.total) .. "|r")
        return
    end
    if e.goal then
        hideItemParts(r)
        return fillGoalRow(r, e, o)
    end
    if e.slotHead then
        -- a slot's head in the list of all slots (F-252): the slot's symbol, its name, how many
        hideItemParts(r)
        r.frame:Show()
        r.icon:SetTexture(PL.SLOT_ART[e.slotHead] or DK.QUESTION)
        DK.setRing(r.frame, W.GOLD[1], W.GOLD[2], W.GOLD[3])
        r.name:SetText(T.GOLD_TEXT .. e.label .. "|r")
        r.sub:SetText(GREY .. (e.count == 0 and L["Keine Vorschläge auf dieser Stufe."] or L["Klick: nur dieser Platz, mit allen Vorschlägen."]) .. "|r")
        return
    end
    if e.wishHead then
        hideItemParts(r)
        r.name:SetText(T.GOLD_TEXT .. e.label .. "|r")
        r.sub:SetText(GREY .. (e.count == 1 and L["1 Wunsch"] or L["%d Wünsche"]:format(e.count)) .. "|r")
        if e.art then setArt(r.src, PL.SRC_ICONS[e.art]) end
        return
    end
    if e.note then
        hideItemParts(r)
        r.name:SetText(GREY .. e.note .. "|r")
        r.sub:SetText("")
        return
    end
    if e.more then
        hideItemParts(r)
        r.name:SetText(GREY .. (e.on and L["ohne bekannte Quelle ausblenden"] or L["+ %d weitere ohne bekannte Quelle"]:format(e.more)) .. "|r")
        r.sub:SetText("")
        return
    end
    if e.set then
        local s = e.set
        hideItemParts(r)
        r.name:SetText(T.GOLD_TEXT .. (e.open and "- " or "+ ") .. s.name .. "|r")
        local lv = s.level > 0 and (L["Stufe %d"]:format(s.level) .. " · ") or ""
        r.sub:SetText(GREY .. lv .. L["%d von %d Teilen hast du"]:format(s.have, s.total) .. "|r")
        if e.open then r.sel:Show() end
        return
    end
    setIcon(r, e.id)
    local own = e.pickSlot ~= nil and e.ownPick == true
    local rec = e.rec or firstSource(e.id, o)
    local mark = rec and rec[1] == "Q" and (" " .. PL.QUEST_MARK) or ""
    -- an epic world drop (D-59 Nachtrag): its tag after the name
    if e.world then mark = mark .. "  " .. T.ORANGE .. L["Weltdrop"] .. "|r" end
    r.name:SetText((own and DK.ownMark() or "") .. (e.piece and "  " or "") .. K.itemText(e.id) .. mark)
    r.sub:SetText(subOf(e, o, rec))
    r.gain:SetText(gainOf(e))
    setArt(r.src, srcArt(rec))
    -- no source at all: a grey "?" where the symbol sits, nothing to click (D-107)
    r.srcQ:SetShown(rec == nil)
    setStar(r.star, wished(e.id))
    -- the wish list is the own character's (F-257)
    r.star:SetShown(not planned())
    if own then r.sel:Show() end
end

local function rowTip(self)
    local e = self.item
    if not e or e.note or e.header or e.wishHead or e.slotHead then return end
    if e.memberRow then
        -- the member's item string: its enchantment and random suffix (F-277)
        if not e.str then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(e.str)
        GameTooltip:Show()
        return
    end
    if e.more then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(e.on and L["ohne bekannte Quelle ausblenden"] or L["Items ohne bekannte Quelle"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Amisia kennt die Werte aus dem Item-Scan, aber nicht, woher es kommt. Tötet jemand mit Amisia den Boss oder gibt eine Quest es als Belohnung, lernt Amisia die Quelle."], 1, 1, 1, true)
        GameTooltip:AddLine(e.on and L["Klick: wieder nur Items mit bekannter Quelle."] or L["Klick: sie in der Liste zeigen, nach Zuwachs einsortiert."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
        return
    end
    if e.set then return DK.setTip(self, e.set) end
    if e.pickRow then
        if e.stored then K.itemTooltip(self, e.stored) end
        return
    end
    if e.goal then
        if e.opt then K.itemTooltip(self, e.opt.id) end
        return
    end
    local scanned = K.itemTooltip(self, e.id)
    if not scanned and Gear.AddSources(GameTooltip, e.id, self:GetParent().opts) == 0 then
        GameTooltip:AddLine(L["Amisia kennt die Werte aus dem Item-Scan, aber nicht, woher es kommt. Tötet jemand mit Amisia den Boss oder gibt eine Quest es als Belohnung, lernt Amisia die Quelle."], 0.85, 0.85, 0.85, true)
    end
    if e.world then
        GameTooltip:AddLine(L["Epischer Weltdrop: fällt irgendwo zufällig, nicht gezielt zu farmen."], 1, 0.6, 0.2, true)
        GameTooltip:AddLine(L["Eingereiht, als wäre er 10 Prozent schwächer; nie ein automatisches Ziel."], 0.85, 0.85, 0.85, true)
    end
    if e.pickSlot then
        GameTooltip:AddLine(L["Klick: deine Wahl für %s. Rechtsklick: Menü."]:format(ns.BIS_SLOT_NAME[e.pickSlot] or e.pickSlot),
            0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

local function rowClick(self, button)
    local e = self.item
    if not e or e.note or e.header or e.wishHead then return end
    -- a member's item (F-277): Shift and Ctrl as everywhere, nothing becomes an own pick
    if e.memberRow then
        if e.id then K.modifiedClick(e.id) end
        return
    end
    if e.slotHead then
        -- the slot alone (F-252)
        local st = state()
        st.planSlot, st.slotFilter = e.slotHead, nil
        ns.Refresh()
        return
    end
    if e.more then
        NSR.SetOn(not e.on)
        return
    end
    if e.pickRow then
        if e.stored then K.modifiedClick(e.stored) end
        return
    end
    if e.goal then
        if button == "RightButton" then
            if e.opt then W.Menu(self, K.menuEntries(e.opt, ns.BisOpts())) end
            return
        end
        if e.opt and K.modifiedClick(e.opt.id) then return end
        -- a slot of the goals list: its suggestions
        local st = state()
        st.planSlot, st.planTab, st.slotFilter = e.key, "suggest", nil
        ns.Refresh()
        return
    end
    if e.set then
        openSet = (not e.open) and e.set.id or nil
        ns.Refresh()
        return
    end
    if button == "RightButton" then
        -- the menu (wish, exclusions, compare) acts on the own character: not in a plan (F-257)
        if not planned() then W.Menu(self, K.menuEntries({ id = e.id, wished = wished(e.id) }, ns.BisOpts())) end
        return
    end
    if K.modifiedClick(e.id) then return end
    local slot = e.pickSlot
    if not slot then
        ns.msg(e.why or L["Das kann dein Charakter nicht tragen."])
        return
    end
    -- a click makes it the own pick of its slot, a second lifts it
    local ok, why = ns.BisSetPick(slot, (ns.BisPick(slot) ~= e.id) and e.id or nil)
    if not ok and why then ns.msg(why) end
    -- a link or id taken: the box is free again
    if ok and e.linkRow then query = "" ns.Refresh() end
end

local function buildRow(r)
    r.sel = W.SelectBar(r)
    -- the icon in its quality's frame
    r.frame = CreateFrame("Frame", nil, r)
    r.frame:SetSize(PL.ROW_ICON, PL.ROW_ICON)
    r.frame:SetPoint("LEFT", PL.ICON_X, 0)
    r.icon = r.frame:CreateTexture(nil, "ARTWORK")
    r.icon:SetPoint("TOPLEFT", PL.ROW_EDGE, -PL.ROW_EDGE)
    r.icon:SetPoint("BOTTOMRIGHT", -PL.ROW_EDGE, PL.ROW_EDGE)
    r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    DK.roundIcon(r.frame, PL.DOLL, r.icon)   -- the thin rounded ring of the slots (D-81 Nachtrag)
    -- the right end: the gain, the source's symbol, the star
    local starX = PL.END
    local srcX = starX + PL.STAR + PL.END
    local gainX = srcX + PL.SRC + PL.END
    local textR = gainX + PL.GAIN_W + PL.END
    r.name = W.Text(r, T.FONT.body)
    r.textR = textR
    r.name:SetPoint("TOPLEFT", PL.TEXT_X, PL.NAME_Y)
    r.name:SetPoint("TOPRIGHT", -textR, PL.NAME_Y)
    r.sub = W.Text(r, T.FONT.hint)
    r.sub:SetPoint("TOPLEFT", PL.TEXT_X, PL.SUB_Y)
    r.sub:SetPoint("TOPRIGHT", -textR, PL.SUB_Y)
    r.gain = W.Text(r, T.FONT.body, PL.GAIN_W)
    r.gain:SetPoint("RIGHT", -gainX, 0)
    r.gain:SetJustifyH("RIGHT")
    -- the source's symbol: a click opens the dungeon at its boss or the recipe (F-157)
    r.srcBtn = CreateFrame("Button", nil, r)
    r.srcBtn:SetSize(PL.SRC, PL.SRC)
    r.srcBtn:SetPoint("RIGHT", -srcX, 0)
    r.src = r.srcBtn:CreateTexture(nil, "ARTWORK")
    r.src:SetAllPoints()
    r.srcQ = W.Text(r.srcBtn, T.FONT.body)
    r.srcQ:SetPoint("CENTER", 0, 0)
    r.srcQ:SetText(GREY .. "?|r")
    r.srcQ:Hide()
    r.srcBtn:SetScript("OnClick", function(self)
        local row = self:GetParent()
        local e = row.item
        if not (e and e.id and row.src:IsShown()) then return end
        local run = srcAction(firstSource(e.id, row:GetParent().opts), e.id)
        if run then run() end
    end)
    r.srcBtn:SetScript("OnEnter", function(self)
        local row = self:GetParent()
        local e = row.item
        local rec = e and e.id and row.src:IsShown() and firstSource(e.id, row:GetParent().opts)
        local _, line = srcAction(rec, e and e.id)
        if not line then return rowTip(row) end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(Gear.SourceText(rec, true) or "", 1, 0.82, 0)
        GameTooltip:AddLine(line, 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    r.srcBtn:SetScript("OnLeave", K.hideTip)
    r.star = CreateFrame("Button", nil, r)
    r.star:SetSize(PL.STAR, PL.STAR)
    r.star:SetPoint("RIGHT", -starX, 0)
    r.star.tex = r.star:CreateTexture(nil, "ARTWORK")
    r.star.tex:SetAllPoints()
    r.star:SetScript("OnClick", function(self)
        local e = self:GetParent().item
        if not (e and e.id) then return end
        if wished(e.id) then ns.WishRemove(e.id) else K.say(ns.WishAdd(e.id)) end
    end)
    r.star:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.on and L["Von der Wunschliste nehmen"] or L["Auf die Wunschliste"])
        GameTooltip:Show()
    end)
    r.star:SetScript("OnLeave", K.hideTip)
    -- "Deine Wahl": the red X lifts the own pick, "Übernehmen" takes the overtaking item
    r.del = W.ResetButton(r, T.RESET, inPlan(function(self)
        local e = self:GetParent().item
        if e and e.pickRow then ns.BisSetPick(e.slot, nil) end
    end))
    r.del:SetPoint("RIGHT", -starX, 0)
    W.Tooltip(r.del, L["Wahl entfernen"], L["Amisia nimmt wieder das Beste für diesen Slot."])
    r.del:Hide()
    r.take = W.Link(r, L["Übernehmen"], inPlan(function(self)
        local e = self:GetParent().item
        if e and e.pickRow and self.id then ns.BisSetPick(e.slot, self.id) end
    end))
    W.FitChip(r.take)
    r.take:SetPoint("RIGHT", -(starX + T.RESET + PL.END), 0)
    r.take:Hide()
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", inPlan(rowClick))
    r:SetScript("OnEnter", rowTip)
    r:SetScript("OnLeave", K.hideTip)
end

---------------------------------------------------------------------------
-- The doll's enchant squares (Gear/Enchants.lua: the worn item's enchantment and what fits it)
---------------------------------------------------------------------------

local enchKey, enchBy
-- The enchantment data of every slot (ns.Enchants.ForSlot, false: none), read again only when what
-- is worn or the scores change.
local function enchAll()
    local E = ns.Enchants
    local links = { tostring(ns.BisStamp()) }
    for _, sl in ipairs(Gear.SLOTS) do links[#links + 1] = tostring(DK.wornLink(sl.key)) end
    local k = table.concat(links, "|")
    if k == enchKey and enchBy then return enchBy end
    local by = {}
    local o = ns.BisOpts and ns.BisOpts() or nil   -- once for all 17 slots
    for _, sl in ipairs(Gear.SLOTS) do
        ns.Pause()
        local ok, v = pcall(E and E.ForSlot or function() end, sl.key, o)
        by[sl.key] = ok and v or false
    end
    enchKey, enchBy = k, by
    return by
end

local function enchTip(self)
    local ench = self.data
    if not ench then return end
    local E = ns.Enchants
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Verzauberung: %s"]:format(ench.current and ench.current.name or (T.RED .. L["Keine"] .. "|r")), 1, 0.82, 0)
    if ench.current and ench.current.text ~= "" then GameTooltip:AddLine(ench.current.text, 1, 1, 1, true) end
    local best = ench.list[1]
    if best and best.scored and not best.later then
        GameTooltip:AddLine(L["Besser: %s (%s)"]:format(best.name, E.GainText(best)), 0.31, 0.82, 0.42, true)
    end
    GameTooltip:AddLine(L["Klick: passende Verzauberungen."], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

-- The menu of a square: the enchantments that fit, the best first (a click sets the map target to
-- the recipe's trainer or vendor, Shift links it).
local function enchMenu(self)
    local ench = self.data
    if not ench then return end
    local E = ns.Enchants
    local out = {}
    for i = 1, math.min(PL.ENCH_ROWS, #ench.list) do
        local row = ench.list[i]
        local gain = row.later and L["ab %d"]:format(row.later) or E.GainText(row)
        out[#out + 1] = { gain ~= "" and ("%s  %s"):format(row.name, gain) or row.name, function() E.Click(row) end }
    end
    if #out == 0 then
        ns.msg(ench.current and L["Du hast schon die beste."] or L["Keine passende Verzauberung bringt dir etwas."])
        return
    end
    W.Menu(self, out)
end

-- A square beside a slot of the doll (towards the model; above a weapon); not for the shirt and
-- the tabard.
local function decorate(b, side)
    if not ns.BIS_SLOT_NAME[b.key] then return end
    local q = CreateFrame("Button", nil, b:GetParent())
    q:SetSize(PL.ENCH, PL.ENCH)
    if side == "right" then
        q:SetPoint("TOPRIGHT", b, "TOPLEFT", -PL.ENCH_GAP, 0)
    elseif side == "bottom" then
        q:SetPoint("BOTTOM", b, "TOP", 0, PL.ENCH_GAP)
    else
        q:SetPoint("TOPLEFT", b, "TOPRIGHT", PL.ENCH_GAP, 0)
    end
    q.bg = W.Flat(q, 0, 0, 0, 0.7)
    q.icon = q:CreateTexture(nil, "ARTWORK")
    q.icon:SetPoint("TOPLEFT", 1, -1)
    q.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    q.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    q.edges = W.Border(q, 0.45, 0.38, 0.25, 1)
    q.plus = W.Text(q, T.FONT.head)
    q.plus:SetPoint("CENTER", 0, 0)
    q.plus:SetText("+")
    q.slot = b.key
    q:SetScript("OnClick", enchMenu)
    q:SetScript("OnEnter", enchTip)
    q:SetScript("OnLeave", K.hideTip)
    q:Hide()
    b.ench = q
end

local function fillEnch(q, ench)
    q.data = ench or nil
    if not ench then
        q:Hide()
        return
    end
    if ench.current then
        q.icon:SetTexture(ns.Enchants.Icon(ench.current.id) or DK.QUESTION)
        q.icon:Show()
        q.plus:Hide()
    else
        q.icon:Hide()
        q.plus:Show()
    end
    q:Show()
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local function choose(key)
    -- a member's doll chooses nothing (F-277)
    if planMember then return end
    local st = state()
    st.planSlot, st.slotFilter = key, nil
    -- "Klick auf einen Platz: seine Vorschläge" (the goals keep their tab: the click marks the row there)
    if st.planTab == "wish" then st.planTab = "suggest" end
    setCat, openSet, query = nil, nil, ""
    ns.Refresh()
end

-- The dressing room's background of the own race in four parts over the panel (FrameXML
-- DressUpFrame), the shade over it; without the client's file only the dark ground.
local function buildPanel(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", 0, 0)
    p:SetPoint("BOTTOMLEFT", 0, 0)
    p.ground = W.Flat(p, PL.GROUND[1], PL.GROUND[2], PL.GROUND[3], PL.GROUND[4], "BACKGROUND")
    local B = PL.BG
    local lw = math.floor(leftW() * B.W[1] / (B.W[1] + B.W[2]) + 0.5)
    local th = math.floor(T.PAGE_H * B.H[1] / (B.H[1] + B.H[2]) + 0.5)
    p.parts = {}
    for i = 1, 4 do
        local t = p:CreateTexture(nil, "BACKGROUND", nil, 1)
        t:SetTexCoord(unpack(B.COORDS[i]))
        p.parts[i] = t
    end
    local tl, tr, bl, br = p.parts[1], p.parts[2], p.parts[3], p.parts[4]
    tl:SetPoint("TOPLEFT", 0, 0)
    tl:SetSize(lw, th)
    tr:SetPoint("TOPLEFT", tl, "TOPRIGHT", 0, 0)
    tr:SetPoint("TOPRIGHT", 0, 0)
    tr:SetHeight(th)
    bl:SetPoint("TOPLEFT", tl, "BOTTOMLEFT", 0, 0)
    bl:SetPoint("BOTTOMLEFT", 0, 0)
    bl:SetWidth(lw)
    br:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT", 0, 0)
    br:SetPoint("BOTTOMRIGHT", 0, 0)
    p.shade = p:CreateTexture(nil, "BACKGROUND", nil, 2)
    p.shade:SetAllPoints()
    p.shade:SetColorTexture(PL.SHADE[1], PL.SHADE[2], PL.SHADE[3], PL.SHADE[4])
    p.edges = W.Border(p, T.HUB.LINE[1], T.HUB.LINE[2], T.HUB.LINE[3], T.HUB.LINE[4])
    -- the width: the parts keep their share
    function p.SetPanelWidth(w)
        p:SetWidth(w)
        local x = math.floor(w * B.W[1] / (B.W[1] + B.W[2]) + 0.5)
        tl:SetWidth(x)
        bl:SetWidth(x)
    end
    p.SetPanelWidth(leftW())
    return p
end

-- The race's background: its file, else another race's (RACES in turn), else none (the ground stays).
local function fillPanel(p)
    local race = UnitRace and select(2, UnitRace("player"))
    race = type(race) == "string" and race ~= "" and race or PL.BG.RACES[1]
    if p.race == race then return end
    p.race = race
    local base
    local order = { race }
    for _, r in ipairs(PL.BG.RACES) do order[#order + 1] = r end
    for _, r in ipairs(order) do
        local path = PL.BG.PATH .. r
        if not (GetFileIDFromPath and GetFileIDFromPath(path .. 1) == nil) then
            base = path
            break
        end
    end
    for i, t in ipairs(p.parts) do
        if base then
            t:SetTexture(base .. i)
            t:Show()
        else
            t:Hide()
        end
    end
end

-- The score under the doll (F-111): "Wertung 350 · +130" over a bar up to "Bestes auf Stufe N"
-- with a line at "jetzt"; the tooltip: now, the best, the six biggest stat changes.
local function scoreTip(self)
    local s = self.summary
    if not s then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Wertung %s"]:format(Gear.Num(s.score, 1)), 1, 0.82, 0)
    GameTooltip:AddLine(L["jetzt %s"]:format(Gear.Num(s.now, 1)), 1, 1, 1)
    GameTooltip:AddLine(L["Bestes auf Stufe %d: %s"]:format(s.level, Gear.Num(s.best, 1)), 1, 1, 1)
    GameTooltip:AddLine(L["Wertänderungen: Ziele gegen Angelegt"], 1, 0.82, 0)
    for i, d in ipairs(s.stats) do
        if i > 6 then break end
        local c = d.up and PL.STATE_COLOR.done or PL.DOWN_COLOR
        GameTooltip:AddLine(d.text, c[1], c[2], c[3])
    end
    if #s.stats == 0 then GameTooltip:AddLine(L["Keine Änderung."], 0.6, 0.6, 0.6) end
    if s.fx > 0 then GameTooltip:AddLine(L["Effekt nicht gewertet: %d Ziele"]:format(s.fx), 0.6, 0.6, 0.6, true) end
    GameTooltip:Show()
end

local function buildScore(f)
    local B = CreateFrame("Frame", nil, f.panel)
    B:SetHeight(LAY.ROW_H)
    B.text = W.Text(B, T.FONT.text)
    B.text:SetPoint("TOPLEFT", 0, -2)
    B.text:SetPoint("TOPRIGHT", 0, -2)
    B.bar = CreateFrame("Frame", nil, B)
    B.bar:SetHeight(PL.SCORE_BAR_H)
    B.bar:SetPoint("BOTTOMLEFT", 0, 2)
    B.bar:SetPoint("BOTTOMRIGHT", 0, 2)
    B.bar.bg = W.Flat(B.bar, PL.SCORE_BAR_BG[1], PL.SCORE_BAR_BG[2], PL.SCORE_BAR_BG[3], PL.SCORE_BAR_BG[4])
    B.bar.fill = B.bar:CreateTexture(nil, "ARTWORK")
    B.bar.fill:SetPoint("TOPLEFT")
    B.bar.fill:SetPoint("BOTTOMLEFT")
    B.bar.fill:SetColorTexture(PL.SCORE_BAR[1], PL.SCORE_BAR[2], PL.SCORE_BAR[3], PL.SCORE_BAR[4])
    B.bar.mark = B.bar:CreateTexture(nil, "OVERLAY")
    B.bar.mark:SetSize(PL.MARK_W, PL.SCORE_BAR_H + 2)
    B.bar.mark:SetColorTexture(1, 1, 1, 0.9)
    B:EnableMouse(true)
    B:SetScript("OnEnter", scoreTip)
    B:SetScript("OnLeave", K.hideTip)
    f.score = B
end

local function fillScore(f, res, o)
    local B = f.score
    local s = ns.BisSummary(res, o)
    B.summary = s
    local g = s.gain
    B.text:SetText(L["Wertung %s"]:format(Gear.Num(s.score, 0)) .. " · " .. (g >= 0 and GREEN or T.RED) .. (g >= 0 and "+" or "-")
        .. Gear.Num(math.abs(g), 0) .. "|r")
    local w = B:GetWidth() or 1
    local max = math.max(s.best, s.score, s.now, 1)
    local fw = math.max(0, math.min(1, s.score / max)) * w
    B.bar.fill:SetWidth(math.max(1, fw))
    B.bar.fill:SetShown(fw >= 1)
    B.bar.mark:ClearAllPoints()
    B.bar.mark:SetPoint("CENTER", B.bar, "LEFT", math.max(0, math.min(1, s.now / max)) * w, 0)
end

local function resetPicks()
    local o = ns.BisOpts()
    local sp = Gear.SpecInfo(o.class, o.spec)
    W.Confirm(L["Eigene Wahlen zurücksetzen"],
        L["Alle eigenen Wahlen für %s entfernen? Amisia nimmt dann wieder das Beste je Platz."]:format(sp and L[sp.name] or "?"),
        L["Zurücksetzen"], ns.BisPlanBound(function()
            for _, sl in ipairs(Gear.SLOTS) do
                if ns.BisPick(sl.key) then ns.BisSetPick(sl.key, nil) end
            end
        end))
end

local function warnTip(self)
    local unused = self.unused
    if not unused then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Eine eigene Wahl wird nicht genutzt"], 1, 0.82, 0)
    for _, sl in ipairs(Gear.SLOTS) do
        local code = unused[sl.key]
        if code then
            GameTooltip:AddLine(("%s: %s"):format(sl.name, code == "plan" and L["Passt nicht zum Waffenplan"] or L["Das kann dein Charakter nicht tragen."]),
                1, 1, 1, true)
        end
    end
    GameTooltip:AddLine(L["Klick: den ersten dieser Plätze wählen."], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

-- The menu "Optionen": the weapon plan (ns.BisSetPlan), the gear page's source switches
-- (ns.BisOpts().sources, saved; a click turns one on or off for every target) and the play style's
-- menu (F-124).
local SRC_LABEL = { X = "Raids", D = "Dungeons", Q = "Quests", C = L["Berufe"], V = L["Händler"], P = "PvP", W = L["Welt"], A = "AH" }
local function optionsMenu(self)
    local o = ns.BisOpts()
    local out = {}
    for _, k in ipairs(ns.BIS_PLAN_ORDER) do
        out[#out + 1] = { ((o.plan or "auto") == k and CHECK or "") .. L["Waffen: %s"]:format(ns.BIS_PLANS[k]), function()
            K.say(ns.BisSetPlan(k))
        end }
    end
    for _, k in ipairs(PL.SOURCES) do
        out[#out + 1] = { (o.sources[k] and CHECK or "") .. L["Quelle: %s"]:format(SRC_LABEL[k] or k), function()
            local src = ns.BisOpts().sources
            src[k] = not src[k]
            ns.Fire("BIS_CHANGED")
        end }
    end
    if NSR then
        out[#out + 1] = { (NSR.On() and CHECK or "") .. L["Items ohne bekannte Quelle"], function() NSR.SetOn(not NSR.On()) end }
    end
    -- the epic world drops in the suggestions (setting bis.epicWorld, D-59 Nachtrag)
    out[#out + 1] = { (o.worldEpic and CHECK or "") .. L["Epische Weltdrops vorschlagen"], function()
        ns.Set("bis.epicWorld", not ns.BisOpts().worldEpic)   -- l10n-ok: setting key
        if ns.Refresh then ns.Refresh() end
    end }
    -- the play style and the own weights are the own character's: not in a plan (F-257)
    local n = ns.PlayStyle.Count()
    if not planned() then
        out[#out + 1] = { n > 0 and L["Spielstil (%d) ..."]:format(n) or L["Spielstil ..."], function() W.Menu(self, K.styleEntries(self)) end }
    end
    -- the own weights (F-230): their window beside the planner, the suggestions stay in sight
    if ns.ShowWeights and not planned() then
        out[#out + 1] = { (Gear.OwnOn(o.class, o.spec, o.kind) and CHECK or "") .. L["Gewichte ..."], function() ns.ShowWeights() end,
            tipTitle = L["Gewichte"], tip = L["Eigene Gewichte je Spezialisierung: eintippen, einfügen oder aus einer Vorlage der Simulation übernehmen."] }
    end
    -- each entry runs later, in the plan in scope now
    for _, e in ipairs(out) do
        if type(e[2]) == "function" then e[2] = ns.BisPlanBound(e[2]) end
    end
    W.Menu(self, out)
end

-- Its tooltip: the weapon plan as the targets show it, the play style, why these weights (ns.BisWhy).
local function optionsTip(self)
    local f = self:GetParent()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L["Optionen"], 1, 0.82, 0)
    if f.planText then GameTooltip:AddLine(f.planText, 1, 1, 1) end
    local names = ns.PlayStyle.Names()
    GameTooltip:AddLine(L["Spielstil: %s"]:format(names or L["aus"]), 1, 1, 1, true)
    GameTooltip:AddLine(L["Warum diese Gewichte"], 1, 0.82, 0)
    for _, line in ipairs(ns.BisWhy()) do GameTooltip:AddLine(line, 0.85, 0.85, 0.85, true) end
    GameTooltip:AddLine(L["Klick: Waffenplan, Quellen, Spielstil und Gewichte."], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

-- The spec picker: the own (with "aus den Talenten"), a plan's only its class's specs (F-257).
local function fillSpecPicker(picker, o)
    if not planned() then return K.fillSpec(picker, o) end
    local values = {}
    for _, sp in ipairs(Gear.Specs(o.class)) do values[#values + 1] = { value = sp.key, text = L[sp.name] } end
    picker:SetValues(values)
    picker:SetValue(o.spec)
end

-- Plans for class (nil: the own character, F-257).
local function choosePlan(class)
    if class ~= planClass or planMember then setCat, openSet, query = nil, nil, "" end
    planClass, planMember, memberStatus = class, nil, nil
    ns.Refresh()
end

-- The menu of the name (F-257): the own character, then the nine classes in their colours; the one shown checked.
local function classMenu(self)
    local _, mine = UnitClass("player")
    local name = ns.Plain(UnitName("player")) or "?"
    local out = { { (planClass == nil and planMember == nil and CHECK or "") .. L["Meine (%s)"]:format(ns.ClassColored(name, mine)), function()
        choosePlan(nil)
    end } }
    out[#out + 1] = { L["Plan für eine Klasse"], head = true }
    for _, class in ipairs(CLASSES) do
        if class ~= mine then
            out[#out + 1] = { (planClass == class and CHECK or "") .. ns.ClassColored(className(class), class), function()
                choosePlan(class)
            end }
        end
    end
    W.Menu(self, out)
end

-- the small arrow after the name (F-257: a click lists the classes)
local function whoArrow()
    return W.HasAtlas(PL.WHO_ARROW) and ("|A:%s:%d:%d|a"):format(PL.WHO_ARROW, PL.WHO_ARROW_SIZE, PL.WHO_ARROW_SIZE)
        or ("|T%s:%d:%d|t"):format(PL.WHO_ARROW_OLD, PL.WHO_ARROW_SIZE, PL.WHO_ARROW_SIZE)
end

local function fillHead(f, o, res)
    -- what a member's view hides (F-277)
    for _, w in ipairs({ f.spec, f.optLink, f.search }) do w:Show() end
    fillSpecPicker(f.spec, o)
    -- the name (or the planned class) with a small arrow where the dot was: a click lists the classes (F-257);
    -- name and picker centred in the panel's head
    local arrow = whoArrow()
    if planned() then
        f.who:SetText(ns.ClassColored(className(planClass), planClass) .. arrow)
    else
        local name = ns.Plain(UnitName("player")) or "?"
        f.who:SetText(T.GOLD_TEXT .. name .. "|r |cffffffff" .. L["Stufe %d"]:format(o.level) .. "|r" .. arrow)
    end
    local lw = leftW()
    local maxW = lw - 2 * PL.PAD - PL.SPEC_W - PL.WHO_GAP
    local w = math.min(maxW, math.ceil((f.who:GetStringWidth() or 0) + 2))
    f.who:SetWidth(w)
    f.who:ClearAllPoints()
    f.who:SetPoint("LEFT", f.headLeft, "LEFT", math.floor((lw - w - PL.WHO_GAP - PL.SPEC_W) / 2), 0)
    f.spec:ClearAllPoints()
    f.spec:SetPoint("LEFT", f.who, "RIGHT", PL.WHO_GAP, 0)
    for _, tab in ipairs({ f.tabGoals, f.tabWish }) do
        tab:SetEnabled(not ownOnly())
        tab:SetAlpha(ownOnly() and PL.OFF_ALPHA or 1)
    end
    local searching = query:find("%S") ~= nil
    local tab = shownTab()
    f.tabSuggest:SetOn(tab == "suggest" and not setCat and not searching)
    f.tabGoals:SetOn(tab == "goals" and not setCat and not searching)
    f.tabWish:SetOn(tab == "wish" and not setCat and not searching)
    f.planText = DK.planText(o, res)
    f.warn.unused = res.ownUnused
    local warn = res.ownUnused ~= nil and next(res.ownUnused) ~= nil
    f.warn:SetShown(warn)
    local row = { f.headLeft, { f.tabSuggest, gap = PL.GAP }, f.tabGoals, f.tabWish }
    if warn then row[#row + 1] = f.warn end
    row[#row + 1] = f.optLink
    row[#row + 1] = { f.search, fill = true }
    f:Place(1, row)
    if not f.search:HasFocus() and (f.search:GetText() or "") ~= query then f.search:SetText(query) end
end

local RANGE_PARTS = { "title", "lvl", "lo", "dash", "hi", "mine", "all" }
local GOAL_PARTS = { "prog", "fall", "ftodo", "fbag", "fench" }
local FILTER_LABEL = { all = L["Alle"], todo = L["Zu holen %d"], bag = L["Tasche %d"], ench = L["Ohne Verz. %d"] }

local function showParts(f, list, on)
    for _, k in ipairs(list) do f[k]:SetShown(on) end
end

-- The second row: the slot's name and the level range; on the tab Ziele "N/17 Ziele" over its bar
-- and the filters Alle / Zu holen / Tasche / Ohne Verz.
local function fillRange(f, lo, hi, title, res)
    local goals = shownTab() == "goals" and not setCat and not query:find("%S")
    showParts(f, RANGE_PARTS, not goals)
    showParts(f, GOAL_PARTS, goals)
    if goals then
        local p = ns.BisProgress(res)
        f.prog.text:SetText(L["%d/%d Ziele"]:format(p.done, p.total))
        f.prog.bar.progress = p
        for i, sl in ipairs(Gear.SLOTS) do
            local c = PL.STATE_COLOR[p.slot[sl.key]] or PL.STATE_COLOR.none
            f.prog.parts[i]:SetColorTexture(c[1], c[2], c[3], 1)
        end
        local ench = 0
        for _ in pairs(DK.unenchanted()) do ench = ench + 1 end
        local counts = { todo = p.todo, bag = p.bag, ench = ench }
        local cur, row = filter(), {}
        for _, key in ipairs(FILTERS) do
            local chip = f["f" .. key]
            chip.label:SetText(key == "all" and FILTER_LABEL.all or FILTER_LABEL[key]:format(counts[key] or 0))
            W.FitChip(chip)
            chip:SetOn(key == cur)
            row[#row + 1] = chip
        end
        f:Place(2, { f.room, { f.prog, gap = PL.GAP } }, row)
        return
    end
    if not f.lo:HasFocus() then f.lo:SetText(tostring(lo)) end
    if not f.hi:HasFocus() then f.hi:SetText(tostring(hi)) end
    f.mine:SetOn(lo == 1 and hi == ownLevel())
    f.all:SetOn(lo == 1 and hi == Gear.Cap())
    f.title:SetText(title or "")
    f:Place(2, { f.room, { f.title, gap = PL.GAP, fill = true } }, { f.lvl, f.lo, f.dash, f.hi, f.mine, f.all })
end

-- The row over the list on the tab Vorschläge (not while searching or showing sets): the class crests (F-257: the own
-- class first, the one planned for in its gold frame, the others dimmed) and at its right end "Alle Plätze" (F-252: every
-- slot's best by slot; a slot is chosen on the model). The crests shrink in a narrow window. The list starts a row lower
-- while it shows. (2.122.0 had a symbol per slot here, D-186; gone with D-190.)
local function placeClassBar(f, on)
    f.slotAll:SetShown(on and not planMember)
    for _, b in ipairs(f.classIcons) do b:SetShown(on) end
    local lw = leftW()
    if on then
        f.slotAll:SetOn(allSlots())
        local _, mine = UnitClass("player")
        -- a member's view (F-277): none framed, a click leaves it
        local shown = not planMember and (planClass or mine) or nil
        local n = #f.classIcons
        local right = (T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM
        local room = right - lw - PL.GAP - (planMember and 0 or (f.slotAll:GetWidth() + PL.GAP))
        local size = math.max(PL.SLOTS_MIN, math.min(PL.SLOTS_ICON, math.floor((room - (n - 1) * PL.SLOTS_GAP) / n)))
        local y = f.top
        local items = {}
        for i, b in ipairs(f.classIcons) do
            b:SetSize(size, size)
            local chosen = b.class == shown
            b.on = chosen
            b.tex:SetAlpha(chosen and 1 or PL.SLOTS_DIM)
            for _, edge in ipairs(b.edges) do edge:SetShown(chosen) end
            items[#items + 1] = { b, gap = i == 1 and 0 or PL.SLOTS_GAP, y = y - math.floor((LAY.ROW_H - size) / 2) }
        end
        W.Row(f, items, PL.SLOTS_GAP, lw + PL.GAP, y)
        f.slotAll:ClearAllPoints()
        f.slotAll:SetPoint("TOPRIGHT", f, "TOPLEFT", right, y - math.floor((LAY.ROW_H - T.CHIP_H) / 2))
    end
    local top = f.top - (on and (LAY.ROW_H + LAY.GAP) or 0)
    if f.listTop ~= top then
        f.listTop = top
        f.list:ClearAllPoints()
        f.list:SetPoint("TOPLEFT", lw + PL.GAP, top)
        f.list:SetWidth((T.PAGE_W_NOW or T.PAGE_W) - lw - PL.GAP - T.SCROLL_ROOM)
        W.FillTo(f.list, f, top, PL.MIN_ROWS, PL.ROW_H)
    end
end

-- a level box: a whole number from 1 to the data's cap, the other end follows
local function levelBox(f, isLo)
    return W.TimeBox(f, PL.LEVEL_W, function(text)
        local v = tonumber(text)
        local lo, hi = range()
        if not v or v % 1 ~= 0 then
            ns.Refresh()
            return
        end
        v = math.max(1, math.min(Gear.Cap(), v))
        if isLo then setRange(v, math.max(v, hi)) else setRange(math.min(lo, v), v) end
    end)
end

local MARK_LABEL = {}
for _, c in ipairs(Cat.CATS) do MARK_LABEL[c.key] = c.label end

-- What the refresh below reads, made in slices first (D-247); a plan's in one piece (ns.BisWithPlan is a pcall).
local prepareOwn = inPlan(function()
    local res = ns.BisTargets()
    if planned() then return end
    ns.BisSummary(res, ns.BisOpts())
    enchAll()
end)

-- The own character or a plan (F-257).
local refreshOwn = inPlan(function(f)
    K.namesFresh()
    local o = ns.BisOpts()
    local res = ns.BisTargets()
    local chosen = chosenSlot(res)
    local lo, hi = range()
    local plan = planned()
    -- what a member's view changed (F-277)
    f.memberAge:Hide()
    f.score.bar:Show()
    f.tpl:SetEnabled(true)
    f.tpl:SetAlpha(1)
    fillPanel(f.panel)
    fillHead(f, o, res)
    -- a plan's doll wears its targets only; no switch, no score, no enchantments (they are the own character's)
    local m = plan and "plan" or dollMode()
    f.doll.noMenu = plan
    DK.fillDoll(f.doll, res, m, chosen)
    DK.dress(f.doll, res, m)
    for _, b in ipairs({ f.showGoals, f.showWorn, f.showWish, f.score }) do b:SetShown(not plan) end
    f.showGoals:SetOn(m == "goals")
    f.showWorn:SetOn(m == "worn")
    f.showWish:SetOn(m == "wish")
    if not plan then fillScore(f, res, o) end
    local ench = not plan and enchAll() or {}
    for key, b in pairs(f.doll.slots) do
        if b.ench then fillEnch(b.ench, ench[key]) end
    end
    local rows, title = listRows(res, o, chosen, lo, hi)
    if plan then
        local sp = Gear.SpecInfo(o.class, o.spec)
        title = ns.ClassColored(L["Plan für: %s · %s"]:format(className(planClass), sp and L[sp.name] or "?"), planClass)
            .. (title and ("  " .. title) or "")
    end
    fillRange(f, lo, hi, title, res)
    f.chosen = chosen
    placeClassBar(f, shownTab() == "suggest" and not setCat and not query:find("%S"))
    f.list.opts = o
    f.list:SetItems(rows)
end)

-- The head of a member's view (F-277): "<Name> Stufe 60 · <Spec>" in the class colour with the arrow (the classes and
-- "Meine"), centred; the tabs Ziele and Wunschliste grey; no spec picker, options, search or warning.
local function fillMemberHead(f, s)
    for _, w in ipairs({ f.spec, f.optLink, f.search, f.warn }) do w:Hide() end
    local text = planMember
    if s then
        text = text .. " " .. L["Stufe %d"]:format(tonumber(s.lvl) or 0)
        local sp = memberSpec(s)
        if sp then text = text .. " · " .. L[sp.name] end
        text = ns.ClassColored(text, s.class)
    else
        text = T.GOLD_TEXT .. text .. "|r"
    end
    f.who:SetText(text .. whoArrow())
    local lw = leftW()
    local w = math.min(lw - 2 * PL.PAD, math.ceil((f.who:GetStringWidth() or 0) + 2))
    f.who:SetWidth(w)
    f.who:ClearAllPoints()
    f.who:SetPoint("LEFT", f.headLeft, "LEFT", math.floor((lw - w) / 2), 0)
    for _, tab in ipairs({ f.tabGoals, f.tabWish }) do
        tab:SetEnabled(false)
        tab:SetAlpha(PL.OFF_ALPHA)
    end
    f.tabSuggest:SetOn(true)
    f.tabGoals:SetOn(false)
    f.tabWish:SetOn(false)
    f:Place(1, { f.headLeft, { f.tabSuggest, gap = PL.GAP }, f.tabGoals, f.tabWish })
end

-- A guild member's gear (F-277): the doll wears it, the score is the member's, the list a row per slot.
local function memberRefresh(f)
    K.namesFresh()
    local s = memberState()
    local items = memberItems(s)
    fillPanel(f.panel)
    fillMemberHead(f, s)
    f.doll.noMenu = true
    DK.fillMember(f.doll, items)
    DK.dressMember(f.doll, items)
    for _, b in ipairs({ f.showGoals, f.showWorn, f.showWish }) do b:Hide() end
    for _, b in pairs(f.doll.slots) do
        if b.ench then fillEnch(b.ench, nil) end
    end
    local rows, total = memberRows(s, items)
    f.score.summary = nil
    f.score.bar:Hide()
    f.score.text:SetText(L["Wertung %s"]:format(Gear.Num(total or 0, 0)))
    f.score:SetShown(s ~= nil)
    f.memberAge:SetText(s and memberAge(s) or "")
    f.memberAge:SetShown(s ~= nil)
    f.tpl:SetEnabled(false)
    f.tpl:SetAlpha(PL.OFF_ALPHA)
    -- the second row: whose gear it is
    showParts(f, RANGE_PARTS, false)
    showParts(f, GOAL_PARTS, false)
    f.title:SetText(ns.ClassColored(L["Ausrüstung von %s"]:format(planMember), s and s.class))
    f.title:Show()
    f:Place(2, { f.room, { f.title, gap = PL.GAP, fill = true } })
    placeClassBar(f, true)
    f.list.opts = nil
    f.list:SetItems(rows)
end

ns.RegisterPanel{ key = "planner", label = L["Ausrüstungsplaner"], sub = L["Dein Modell mit allen Plätzen, Vorschläge je Platz, deine Wahl per Klick."],
    order = 49, group = "gear",
    available = function() return Gear.Available() end,
    create = function(parent)
        local f = W.Page(parent)
        -- leaving the page (another page, the window closed) leaves a member's view: back to the own character
        f:HookScript("OnHide", function() planMember, memberStatus = nil, nil end)
        -- the panel first: the head row's name and picker and the doll draw over it
        f.panel = buildPanel(f)
        f:Bands({ "row", "row" })
        f.headLeft = CreateFrame("Frame", nil, f.panel)
        f.headLeft:SetSize(leftW(), LAY.ROW_H)
        f.headLeft:Show()
        f.who = W.Text(f.headLeft, T.FONT.title, 100)
        -- the name with its arrow opens the classes (F-257)
        f.whoBtn = CreateFrame("Button", nil, f.headLeft)
        f.whoBtn:SetAllPoints(f.who)
        f.whoBtn:SetScript("OnClick", classMenu)
        f.whoBtn.hl = f.whoBtn:CreateTexture(nil, "HIGHLIGHT")
        f.whoBtn.hl:SetAllPoints()
        f.whoBtn.hl:SetColorTexture(1, 1, 1, 0.08)
        W.Tooltip(f.whoBtn, L["Klasse"], L["Klick: für eine andere Klasse planen, ohne deinen Besitz; ihre Wahlen bleiben für alle deine Charaktere."])
        f.whoBtn:Show()
        f.spec = W.Picker(f.headLeft, PL.SPEC_W, inPlan(function(v) ns.BisSetSpec(v ~= "" and v or nil) end))
        f.spec:SetWidth(PL.SPEC_W)
        f.tabSuggest = W.Tab(f, L["Vorschläge"], function()
            state().planTab = "suggest"
            setCat, openSet, query = nil, nil, ""
            ns.Refresh()
        end)
        f.tabGoals = W.Tab(f, L["Ziele"], function()
            state().planTab = "goals"
            setCat, openSet, query = nil, nil, ""
            ns.Refresh()
        end)
        W.Tooltip(f.tabGoals, L["Ziele"], function()
            return ownOnly() and L["Nur für deinen Charakter."] or L["Alle Plätze mit deinem Ziel, wie viele du hast und was noch fehlt. Klick auf einen Platz: seine Vorschläge."]
        end)
        f.tabWish = W.Tab(f, L["Wunschliste"], function()
            state().planTab = "wish"
            setCat, openSet, query = nil, nil, ""
            ns.Refresh()
        end)
        W.Tooltip(f.tabSuggest, L["Vorschläge"], L["Die besten Items für den gewählten Platz auf deiner Stufenauswahl."])
        W.Tooltip(f.tabWish, L["Wunschliste"], function()
            return ownOnly() and L["Nur für deinen Charakter."] or L["Die Items, die du dir gemerkt hast (der Stern einer Zeile)."]
        end)
        f.warn = CreateFrame("Button", nil, f)
        f.warn:SetSize(PL.WARN_SIZE, PL.WARN_SIZE)
        f.warn.tex = f.warn:CreateTexture(nil, "ARTWORK")
        f.warn.tex:SetAllPoints()
        setArt(f.warn.tex, PL.WARN)
        f.warn:SetScript("OnEnter", warnTip)
        f.warn:SetScript("OnLeave", K.hideTip)
        f.warn:SetScript("OnClick", function(self)
            for _, sl in ipairs(Gear.SLOTS) do
                if self.unused and self.unused[sl.key] then return choose(sl.key) end
            end
        end)
        f.warn:Hide()
        f.optLink = W.Link(f, L["Optionen"], inPlan(optionsMenu))
        W.FitChip(f.optLink)
        f.optLink:HookScript("OnEnter", inPlan(optionsTip))
        f.optLink:HookScript("OnLeave", K.hideTip)
        f.search = W.SearchBox(f, T.LINE_W, function(text)
            query = text or ""
            ns.Refresh()
        end, L["Item suchen ..."])
        W.Tooltip(f.search, L["Item suchen ..."], L["Ein Name sucht alle Items; ein Item-Link (Shift-Klick) oder eine ID: ein Klick macht es zu deiner Wahl für den gewählten Platz."])
        -- typing searches after a short pause
        f.search:HookScript("OnTextChanged", function(self, user)
            if not user then return end
            local text = self:GetText()
            C_Timer.After(0.3, function()
                if self:GetText() == text and query ~= text then
                    query = text
                    ns.Refresh()
                end
            end)
        end)
        -- a link Shift-clicked while the box has the focus goes into it (the field "Item-Link oder ID")
        local function takeLink(link)
            if type(link) == "string" and f.search:HasFocus() then
                f.search:SetText(link)
                query = link
                ns.Refresh()
                return true
            end
        end
        if type(hooksecurefunc) == "function" then
            if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
                hooksecurefunc(ChatFrameUtil, "InsertLink", ns.Perf.Wrap("Hook InsertLink Planner", takeLink))
            elseif type(ChatEdit_InsertLink) == "function" then
                hooksecurefunc("ChatEdit_InsertLink", ns.Perf.Wrap("Hook ChatEdit_InsertLink Planner", takeLink))
            end
        end
        f.takeLink = takeLink
        -- the second row: the slot's name (or the set category) and the level range
        f.room = CreateFrame("Frame", nil, f)
        f.room:SetSize(leftW(), 1)
        f.room:Show()
        f.title = W.Text(f, T.FONT.title)
        f.lvl = W.Text(f, T.FONT.text)
        f.lvl:SetText(L["Stufe"])
        f.lo = levelBox(f, true)
        f.dash = W.Text(f, T.FONT.text)
        f.dash:SetText("-")
        f.hi = levelBox(f, false)
        W.Tooltip(f.lo, L["Stufe von"], L["Die kleinste Mindeststufe der Items in der Liste."])
        W.Tooltip(f.hi, L["Stufe bis"], L["Die größte Mindeststufe der Items in der Liste; über deiner Stufe rechnet Amisia auf dieser Stufe."])
        f.mine = W.Tab(f, L["Meine Stufe"], function() setRange(1, ownLevel()) end)
        W.Tooltip(f.mine, L["Meine Stufe"], L["Stufe 1 bis deine Stufe: alles, was du jetzt tragen kannst."])
        f.all = W.Tab(f, L["Alle"], function() setRange(1, Gear.Cap()) end)
        -- the tab Ziele: the progress over its bar of 17 parts, the filters
        f.prog = CreateFrame("Frame", nil, f)
        f.prog:SetSize(PL.PROG_W, LAY.ROW_H)
        f.prog.text = W.Text(f.prog, T.FONT.title, PL.PROG_W)
        f.prog.text:SetPoint("TOPLEFT", 0, -1)
        f.prog.bar = CreateFrame("Frame", nil, f.prog)
        f.prog.bar:SetSize(PL.PROG_W, PL.BAR_H)
        f.prog.bar:SetPoint("BOTTOMLEFT", 0, 1)
        f.prog.parts = {}
        local n = #Gear.SLOTS
        local pw = (PL.PROG_W - (n - 1) * PL.BAR_PART_GAP) / n
        for i = 1, n do
            local t = f.prog.bar:CreateTexture(nil, "ARTWORK")
            t:SetSize(pw, PL.BAR_H)
            t:SetPoint("TOPLEFT", (i - 1) * (pw + PL.BAR_PART_GAP), 0)
            f.prog.parts[i] = t
        end
        f.prog:EnableMouse(true)
        f.prog:SetScript("OnEnter", function(self)
            local p = self.bar.progress
            if not p then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L["%d/%d Ziele hast du"]:format(p.done, p.total), 1, 0.82, 0)
            GameTooltip:AddLine(L["%d angelegt, %d in Tasche oder Bank, %d zu holen, %d ohne Ziel"]:format(p.done, p.bag, p.todo, p.none),
                1, 1, 1, true)
            GameTooltip:Show()
        end)
        f.prog:SetScript("OnLeave", K.hideTip)
        for _, key in ipairs(FILTERS) do
            f["f" .. key] = W.Tab(f, FILTER_LABEL.all, function()
                state().planFilter = key ~= "all" and key or nil
                ns.Refresh()
            end)
        end
        W.Tooltip(f.ftodo, L["Zu holen"], L["Plätze, deren Ziel du noch nicht hast."])
        W.Tooltip(f.fbag, L["In der Tasche"], L["Plätze, deren Ziel in Tasche oder Bank liegt, aber nicht angelegt ist."])
        W.Tooltip(f.fench, L["Ohne Verzauberung"], L["Angelegte Items in verzauberbaren Slots ohne Verzauberung (dieselbe Prüfung wie der Raid-Check). Nur ein Hinweis, keine Empfehlung."])
        for _, b in ipairs({ f.tabSuggest, f.tabGoals, f.tabWish, f.mine, f.all }) do W.FitChip(b) end
        for _, fs in ipairs({ f.lvl, f.dash }) do fs:SetWidth(math.ceil((fs:GetStringWidth() or 0) + 2)) end
        -- the doll in the panel
        f.doll = DK.buildDoll(f.panel, PL.DOLL, { onChoose = choose, decorate = decorate })
        f.doll:SetPoint("TOPLEFT", PL.PAD, -PL.DOLL_Y)
        f.doll.SetDollWidth(leftW() - 2 * PL.PAD)
        f.doll.doneEdge = true
        -- "Vorlagen" (F-239): a whole set of own picks in one go; its last entry "Zurücksetzen" (before F-239 the
        -- button here) takes every own pick away
        f.tpl = W.Button(f.panel, L["Vorlagen"], PL.RESET_W, inPlan(function(self)
            local out = ns.GearTemplates.MenuEntries()
            out[#out + 1] = { L["Zurücksetzen"], hasPicks(ns.BisOpts()) and ns.BisPlanBound(resetPicks) or nil,
                tip = L["Deine eigenen Wahlen dieser Spezialisierung entfernen."] }
            W.Menu(self, out, { width = PL.TEMPLATE_MENU_W })
        end))
        W.FitChip(f.tpl, PL.RESET_W)
        f.tpl:SetPoint("BOTTOMRIGHT", f.panel, "BOTTOMRIGHT", -PL.PAD, PL.PAD)
        -- under the weapons the switch Ziele | Angelegt | Wunsch, at the bottom left the score
        f.showGoals = W.Tab(f.panel, L["Ziele"], function() setDollMode("goals") end)
        f.showWorn = W.Tab(f.panel, L["Angelegt"], function() setDollMode("worn") end)
        f.showWish = W.Tab(f.panel, L["Wunsch##Knopf"], function()
            -- the wish list beside it, by where the wishes come from
            state().planTab = "wish"
            setCat, openSet, query = nil, nil, ""
            setDollMode("wish")
        end)
        W.Tooltip(f.showGoals, L["Ziele"], L["Das Modell trägt deine Ziele."])
        W.Tooltip(f.showWorn, L["Angelegt"], L["Das Modell trägt, was du angelegt hast."])
        W.Tooltip(f.showWish, L["Wunsch##Knopf"], L["Das Modell trägt deine Wunschliste: je Platz den wichtigsten Wunsch, sonst was du angelegt hast. Rechts die Wünsche nach Quelle, die mit den meisten zuerst."])
        W.FitChip(f.showGoals)
        W.FitChip(f.showWorn)
        W.FitChip(f.showWish)
        buildScore(f)
        f.score:SetPoint("BOTTOMLEFT", f.panel, "BOTTOMLEFT", PL.PAD, PL.PAD)
        -- a member's view (F-277): "Stand: vor 3 Std." where the switch is
        f.memberAge = W.Text(f.panel, T.FONT.text)
        f.memberAge:SetJustifyH("CENTER")
        f.memberAge:Hide()
        W.Tooltip(f.tpl, L["Vorlagen"], function()
            return planMember and L["Nur für deinen Charakter."] or L["Alle Plätze auf einmal füllen: das Beste für eine Stufe, Pre-Raid, ein Set der Simulation oder eine eingefügte BiS-Liste. Danach kannst du jeden Platz ändern. Zuletzt: Zurücksetzen."]
        end)
        -- the list in the right half, down to the page's bottom
        f:Footer({ { "help", help = true } })
        f.help:SetText(L["Klick auf einen Platz: seine Vorschläge. Klick auf eine Zeile: deine Wahl für den Platz, nochmal: aufheben. Stern: Wunschliste. Das Quadrat neben einem Platz: die Verzauberung."])
        f.list = W.List(f, PL.MIN_ROWS, PL.ROW_H, buildRow, fillRow)
        -- over the list (F-257, D-190): the class crests, the own first, a click plans for that class; "Alle Plätze" at
        -- the right end (F-252), a second click shows the chosen slot again
        f.slotAll = W.Tab(f, L["Alle Plätze"], function()
            local st = state()
            st.slotFilter = (st.slotFilter ~= "all") and "all" or nil
            setCat, openSet, query = nil, nil, ""
            ns.Refresh()
        end)
        W.FitChip(f.slotAll)
        W.Tooltip(f.slotAll, L["Alle Plätze"], L["Die besten Items jedes Platzes, nach Platz. Klick auf einen Platz am Modell: nur seine Vorschläge."])
        f.classIcons = {}
        local _, mine = UnitClass("player")
        local order = { mine }
        for _, class in ipairs(CLASSES) do if class ~= mine then order[#order + 1] = class end end
        for _, class in ipairs(order) do
            local b = CreateFrame("Button", nil, f)
            b:SetSize(PL.SLOTS_ICON, PL.SLOTS_ICON)
            b.class = class
            b.tex = b:CreateTexture(nil, "ARTWORK")
            b.tex:SetAllPoints()
            W.SetClassIcon(b.tex, class)
            b.edges = W.Border(b, W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
            b:SetScript("OnClick", function(self) choosePlan(self.class ~= mine and self.class or nil) end)
            if class == mine then
                W.Tooltip(b, L["Meine (%s)"]:format(ns.ClassColored(ns.Plain(UnitName("player")) or "?", mine)),
                    L["Klick: dein Charakter mit deinem Besitz."])
            else
                W.Tooltip(b, ns.ClassColored(className(class), class),
                    L["Klick: für diese Klasse planen, ohne deinen Besitz; ihre Wahlen bleiben für alle deine Charaktere."])
            end
            b:Hide()
            f.classIcons[#f.classIcons + 1] = b
        end
        f.slotAll:Hide()
        -- the split follows the page's width (D-71): the panel, the doll, the right half and its list
        local function layout()
            local lw = leftW()
            f.panel.SetPanelWidth(lw)
            f.headLeft:SetWidth(lw)
            f.room:SetWidth(lw)
            f.doll.SetDollWidth(lw - 2 * PL.PAD)
            local sw = f.showGoals:GetWidth() + T.TAB_GAP + f.showWorn:GetWidth() + T.TAB_GAP + f.showWish:GetWidth()
            local switchY = -(PL.DOLL_Y + PL.DOLL.MODEL_H + PL.DOLL.WEAPON_GAP + PL.DOLL.SLOT + PL.SWITCH_GAP)
            W.Row(f.panel, { f.showGoals, f.showWorn, f.showWish }, T.TAB_GAP, math.floor((lw - sw) / 2), switchY)
            f.memberAge:ClearAllPoints()
            f.memberAge:SetPoint("TOPLEFT", f.panel, "TOPLEFT", PL.PAD, switchY)
            f.memberAge:SetWidth(lw - 2 * PL.PAD)
            f.memberAge:SetHeight(f.showGoals:GetHeight())
            f.score:SetWidth(lw - 2 * PL.PAD - f.tpl:GetWidth() - LAY.ITEM_GAP)
            f.list:ClearAllPoints()
            f.list:SetPoint("TOPLEFT", lw + PL.GAP, f.listTop or f.top)
            f.list:SetWidth((T.PAGE_W_NOW or T.PAGE_W) - lw - PL.GAP - T.SCROLL_ROOM)
            if f.slotAll:IsShown() then placeClassBar(f, true) end
        end
        layout()
        W.FollowWidth(f, function()
            layout()
            if f:IsShown() and ns.RefreshSoon then ns.RefreshSoon() end
        end)
        W.FillTo(f.list, f, f.top, PL.MIN_ROWS, PL.ROW_H)
        return f
    end,
    prepare = function()
        if not planMember then prepareOwn() end
    end,
    refresh = function(f)
        if planMember then return memberRefresh(f) end
        return refreshOwn(f)
    end,
    -- the side bar's marks: the set categories with their counts on the level range, Ruf in a block of its own
    jumps = function()
        local lo, hi = range()
        local out = {}
        for _, key in ipairs(PL.MARKS) do
            out[#out + 1] = { key = key, label = MARK_LABEL[key] or key, icon = PL.MARK_ICONS[key], on = setCat == key,
                rule = key == "rep", count = Cat.Count(key, lo, hi) }
        end
        return out
    end,
    jump = function(f, key)
        if not Cat.ValidCat(key) then return end
        setCat, openSet, query = key, nil, ""
        planMember, memberStatus = nil, nil   -- the own sets (F-277)
        if f.search then f.search:SetText("") end
        ns.Refresh()
    end }

-- Opens the page: view "suggest" or "wish" (the tab), "sets" with a category of the catalog, "search"
-- with a text; slotKey: the chosen slot.
function ns.ShowPlanner(view, arg, slotKey)
    local st = state()
    -- opened from elsewhere (the gear page, a command, the goals): the own character (F-257, F-277)
    planClass, planMember, memberStatus = nil, nil, nil
    if view == "suggest" or view == "wish" or view == "goals" then
        st.planTab, setCat, openSet, query = view, nil, nil, ""
    elseif view == "sets" and Cat.ValidCat(arg) then
        setCat, openSet, query = arg, nil, ""
    elseif view == "search" then
        setCat, openSet, query = nil, nil, tostring(arg or "")
    end
    if ns.BIS_SLOT_NAME[slotKey] then st.planSlot, st.slotFilter = slotKey, nil end
    if ns.ShowPage then ns.ShowPage("planner") end
end

-- Opens the page with a guild member's gear (F-277, the members page's menu): asks for it (MemberGear.Ask; online: as
-- the roster says) and shows at once what is there, else what happens ("Wird geladen ...").
function ns.ShowMemberGear(name, online)
    local MG = ns.MemberGear
    name = ns.FullName(name)
    if not (MG and name) then return end
    planClass, planMember, memberStatus = nil, name, nil
    setCat, openSet, query = nil, nil, ""
    memberStatus = MG.Ask(name, online and true or false)
    if ns.ShowPage then ns.ShowPage("planner") end
end

-- What changes the targets, the wishes or the own items: shown at once while the page is open (the
-- own items with the next frame); item names that arrive fill the rows again (and the search's hits).
local function onPage() return ns.CurrentPage and ns.CurrentPage() == "planner" end
ns.Listen("BIS_CHANGED", function() if onPage() then ns.Refresh() end end)
-- a plan's spec, weapon plan or picks (F-257): only this page shows them
ns.Listen("BIS_PLAN_CHANGED", function() if onPage() then ns.Refresh() end end)
-- the planner picked in the side bar or a top tab: the own character, not a member's view left open (F-277)
ns.Listen("PAGE_CHOSEN", function(key)
    if key == "planner" and planMember then planMember, memberStatus = nil, nil end
end)
-- the shown member's gear came, or why not (F-277)
ns.Listen("MEMBER_GEAR", function(name, status)
    if not (planMember and ns.SameName(name, planMember)) then return end
    memberStatus = status
    if onPage() then ns.Refresh() end
end)
ns.BisOnOwned(function() if onPage() then ns.RefreshSoon() end end)
local namesDue = false
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function()
    if namesDue or not onPage() or not (K.nameMissing() or query:find("%S")) then return end
    namesDue = true
    -- a search takes the names that came in once a second (each answer would else start a full search)
    C_Timer.After(query:find("%S") and 1 or 0.3, function()
        namesDue = false
        memo.key = nil
        if onPage() then ns.Refresh() end
    end)
end)
end)
