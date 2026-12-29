-- Enchant suggestions per slot (F-128, docs/specs/2026-10-31-verzauberungen.md): which permanent enchantments (Data/EnchantData.lua)
-- fit a worn item and what each brings the own spec against the one on it (ns.BisStatsChange), with sources, reagents and the
-- guild's crafters. Only the worn item, no temporary enchantments, nothing sent; saved is only the chosen one per slot (F-364). The goals window and slot card show it.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Gear = ns.Gear

local E = {}
ns.Enchants = E

local parsed     -- { data = the table it came from, ench = { [id] = { stats, fx, ilvl, name } }, src = { [id] = { sources } } }

local function num(v) return tonumber(v) or 0 end

local function split(text, sep)
    local out = {}
    if text == nil or text == "" then return out end
    for part in (text .. sep):gmatch("(.-)" .. sep) do out[#out + 1] = part end
    return out
end

local function data()
    local d = ns.Data("ENCHANT")
    if type(d) ~= "table" then return nil end
    if parsed and parsed.data == d then return parsed end
    parsed = { data = d, ench = {}, src = {} }
    for id, line in pairs(d.E or {}) do
        local f = split(line, "|")
        local stats = {}
        for k, v in (f[1] or ""):gmatch("([%w_]+)=([^;]+)") do stats[k] = tonumber(v) end
        parsed.ench[id] = { stats = stats, fx = f[2] == "1" or f[2] == "2", strike = f[2] == "2", ilvl = num(f[3]), name = f[4] or "" }
    end
    for _, line in ipairs(d.S or {}) do
        local f = split(line, ":")
        local ench = num(f[3])
        if parsed.ench[ench] then
            local inv, sub = {}, {}
            for _, x in ipairs(split(f[7] or "", ",")) do inv["INVTYPE_" .. x] = true end
            for _, x in ipairs(split(f[8] or "", ",")) do sub[num(x)] = true end
            local list = parsed.src[ench] or {}
            parsed.src[ench] = list
            list[#list + 1] = { kind = f[1], id = num(f[2]), enchant = ench, skill = num(f[4]), level = num(f[5]),
                class = num(f[6]), inv = next(inv) and inv or nil, sub = next(sub) and sub or nil,
                notYet = f[9] == "1" }
        end
    end
    return parsed
end

function E.Available() return ns.HasData("ENCHANT") end

function E.OfLink(link)
    link = ns.Plain(link)
    local id = type(link) == "string" and tonumber(link:match("item:%-?%d+:(%d*)"))
    return id and id > 0 and id or nil
end

-- Item names the client had not loaded: each is waited for once a session (E.NameArrived: whether the answer for id was one of them).
local waits = {}
local function itemName(id)
    local f = C_Item and C_Item.GetItemInfo
    local name = f and ns.Plain((f(id)))
    if type(name) == "string" and name ~= "" then return name end
    local g = C_Item and C_Item.GetItemNameByID
    name = g and ns.Plain(g(id))
    if type(name) == "string" and name ~= "" then return name end
    if waits[id] == nil then waits[id] = true end
    return nil
end
function E.NameArrived(id)
    if not waits[id] then return false end
    waits[id] = false
    return true
end

local function sourceName(s)
    if s.kind == "r" then return ns.Prof and ns.Prof.SpellName(s.id) or nil end
    return itemName(s.id)
end

-- The name of an enchantment: its recipe's or item's name from the client, else the English name of the data, else "Verzauberung <id>".
-- list: the sources to name it by. One enchantment can have a recipe per slot with a name of its own ("Boots - Greater Agility" and
-- "Gloves - Agility" are both +7), so a slot's rows pass the ones that fit its item.
function E.Name(id, list)
    local d = data()
    list = list or d and d.src[id] or {}
    for _, kind in ipairs({ "r", "i" }) do
        for _, s in ipairs(list) do
            if s.kind == kind then
                local name = sourceName(s)
                if name then return name end
            end
        end
    end
    local e = d and d.ench[id]
    if e and e.name ~= "" and not e.name:find("%$") then return e.name end
    return L["Verzauberung %d"]:format(id)
end

-- The name without the slot an enchanting recipe puts before it ("Schildhand - Weisheit"), for a list that stands at that slot.
function E.ShortName(id, list)
    local d = data()
    list = list or d and d.src[id] or {}
    local name = E.Name(id, list)
    for _, s in ipairs(list) do
        if s.kind == "r" and s.skill == 333 then return name:match("^.- %- (.+)$") or name end
    end
    return name
end

-- The icon of an enchantment (the planner's enchant square, F-149): its recipe's spell icon or its item's icon, recipes first; nil when none. list as in E.Name.
function E.Icon(id, list)
    local d = data()
    list = list or d and d.src[id] or {}
    for _, kind in ipairs({ "r", "i" }) do
        for _, s in ipairs(list) do
            if s.kind == kind then
                local f
                if kind == "r" then
                    f = (C_Spell and C_Spell.GetSpellTexture) or _G.GetSpellTexture
                else
                    f = C_Item and C_Item.GetItemIconByID
                end
                local tex = type(f) == "function" and ns.Plain(f(s.id)) or nil
                if tex then return tex end
            end
        end
    end
    return nil
end

function E.Stats(id, speed)
    local d = data()
    local e = d and d.ench[id]
    local out = {}
    if not e then return out end
    for k, v in pairs(e.stats) do
        if k == "WDMG" then
            if speed and speed > 0 then out.DPS = (out.DPS or 0) + v / speed end
        else
            local key = Gear.StatKey(k)
            if key then out[key] = (out[key] or 0) + v end
        end
    end
    return out
end

function E.Text(id)
    local d = data()
    local e = d and d.ench[id]
    if not e then return "" end
    local parts = {}
    for k, v in pairs(e.stats) do
        local label
        if k == "WDMG" then label = L["Waffenschaden"]
        else
            local key = Gear.StatKey(k)
            label = key and Gear.STAT_LABELS[key]
        end
        if label then parts[#parts + 1] = ("%+d %s"):format(v, label) end
    end
    table.sort(parts)
    return table.concat(parts, ", ")
end

local function fits(s, classID, subID, loc)
    if s.class ~= classID then return false end
    if s.inv and not s.inv[loc] then return false end
    if s.sub and not s.sub[subID] then return false end
    return true
end

local function placeOf(slotKey, loc)
    if loc == "INVTYPE_2HWEAPON" then return "2H" end
    if slotKey == "MAINHAND" then return "MH" end
    if slotKey == "OFFHAND" and loc ~= "INVTYPE_SHIELD" and loc ~= "INVTYPE_HOLDABLE" then return "OH" end
    if slotKey == "RANGED" then return "RANGED" end
    return nil
end

local function itemLevelOf(link)
    local f = C_Item and C_Item.GetDetailedItemLevelInfo
    local lvl = f and tonumber(ns.Plain((f(link))))
    if lvl then return lvl end
    local g = C_Item and C_Item.GetItemInfo
    if not g then return nil end
    local _, _, _, ilvl = g(link)
    return tonumber(ns.Plain(ilvl))
end

local function playerLevel() return tonumber(ns.Plain(UnitLevel("player"))) or 60 end

-- A source one cannot have yet (D-269: a raid Forever has not opened, a leftover of another version) counts all the same once
-- somebody has it: a crafter of the guild knows the recipe, or the item lies in the own bags.
local function obtainable(s)
    if not s.notYet then return true end
    if s.kind == "r" then return ns.Crafters ~= nil and ns.Crafters.Has(s.id) or false end
    return ns.Prof ~= nil and ns.Prof.Count(s.id) > 0 or false
end

-- The bags' counts of the items one cannot have yet: with them the data of a slot changes (obtainable above).
function E.BagStamp()
    local d = data()
    if not d or not ns.Prof then return "" end
    if not d.later then
        d.later = {}
        for _, list in pairs(d.src) do
            for _, s in ipairs(list) do if s.notYet and s.kind == "i" then d.later[#d.later + 1] = s.id end end
        end
    end
    local n = 0
    for _, id in ipairs(d.later) do if ns.Prof.Count(id) > 0 then n = n + id end end
    return tostring(n)
end

-- Whether a spec fights with spells: what only a weapon's own strikes do is nothing to it.
local function castsOnly(opts)
    local sp = opts and opts.class and Gear.SpecInfo(opts.class, opts.spec)
    return sp ~= nil and (sp.unit == "SP" or sp.unit == "HEAL")
end

-- The suggestions for the worn item of a slot (a key of Gear.SLOTS): { slotKey, link, current = { id, name, text } or nil,
-- list = { { id, name, text, total, score, fx, later, sources } }, better, all }; nil when the slot is empty or nothing fits.
-- all: every enchantment one can have for the item, the worn one (worn = true) and those that bring the spec nothing with it, by gain (the planner's list).
-- The list: what brings more for the own spec first (model percent, else weighted score), then what does more than the scoring counts (procs, resistances, skills).
function E.ForSlot(slotKey, opts)
    local d = data()
    if not d then return nil end
    local inv
    for _, sl in ipairs(Gear.SLOTS) do if sl.key == slotKey then inv = sl.inv end end
    local link = inv and ns.Plain(GetInventoryItemLink("player", inv))
    if type(link) ~= "string" then return nil end
    local info = C_Item and C_Item.GetItemInfoInstant
    if not info then return nil end
    local _, _, _, loc, _, classID, subID = info(link)
    loc, classID, subID = ns.Plain(loc), tonumber(ns.Plain(classID)), tonumber(ns.Plain(subID))
    if not classID then return nil end
    local ilvl = itemLevelOf(link)
    local speed
    if classID == 2 then
        local s = Gear.ReadStats(link)
        speed = s and s.SPEED
    end
    local place = placeOf(slotKey, loc)
    local curId = E.OfLink(link)
    local level = playerLevel()
    opts = opts or (ns.BisOpts and ns.BisOpts()) or nil
    -- an enchantment's stats with what its effect is worth to the spec, where that was measured (F-358)
    local function statsOf(id)
        local s = E.Stats(id, speed)
        return opts and Gear.FxEnchant(id, s, opts.class, opts.spec, opts.level, place) or s
    end
    local cur = curId and statsOf(curId) or {}
    local out = { slotKey = slotKey, link = link, list = {}, all = {}, better = false }
    if curId then
        local own = {}
        for _, s in ipairs(d.src[curId] or {}) do if fits(s, classID, subID, loc) then own[#own + 1] = s end end
        if #own == 0 then own = nil end
        out.current = { id = curId, name = E.Name(curId, own), short = E.ShortName(curId, own), text = E.Text(curId), sources = own }
    end
    local goal = E.Goal(slotKey, opts and opts.spec)
    local any = false
    local caster = castsOnly(opts)
    for id, list in pairs(d.src) do
        local ok = {}
        local e = d.ench[id]
        local idle = caster and e.strike and next(e.stats) == nil
        for _, s in ipairs(list) do
            if fits(s, classID, subID, loc) and (id == curId or id == goal or obtainable(s)) then ok[#ok + 1] = s end
        end
        if #ok > 0 and (e.ilvl == 0 or not ilvl or ilvl >= e.ilvl) then
            any = true
            table.sort(ok, function(a, b)
                if a.kind ~= b.kind then return a.kind == "r" end
                return a.id < b.id
            end)
            local st = statsOf(id)
            local total, score = ns.BisStatsChange(cur, st, place, opts)
            local later
            if ok[1].kind == "i" then
                local lo
                for _, s in ipairs(ok) do lo = math.min(lo or s.level, s.level) end
                if lo and lo > level then later = lo end
            end
            local gain = total or score
            local row = { id = id, name = E.Name(id, ok), short = E.ShortName(id, ok), text = E.Text(id), total = total, score = score, fx = e.fx, worth = st.FXAP or st.FXSP, unit = st.FXAP and "AP" or "SP",
                later = later, sources = ok, worn = id == curId or nil }
            out.all[#out.all + 1] = row
            if not row.worn and not idle then
                -- a gain that shows as "+0,0 %" is none
                if gain and gain >= (total and 0.05 or 0.0001) then
                    row.scored = true
                    out.list[#out.list + 1] = row
                    if not later then out.better = true end
                elseif e.fx then
                    out.list[#out.list + 1] = row
                end
            end
        end
    end
    if not any then return nil end
    table.sort(out.list, function(a, b)
        if (a.scored or false) ~= (b.scored or false) then return a.scored == true end
        if a.scored then
            if (a.later ~= nil) ~= (b.later ~= nil) then return a.later == nil end
            local x, y = a.total or a.score or 0, b.total or b.score or 0
            if x ~= y then return x > y end
        end
        return a.id < b.id
    end)
    -- what one can wear now first, then by gain
    table.sort(out.all, function(a, b)
        if (a.later ~= nil) ~= (b.later ~= nil) then return a.later == nil end
        local x, y = a.total or a.score or 0, b.total or b.score or 0
        if x ~= y then return x > y end
        if a.worn ~= b.worn then return a.worn == true end
        return a.id < b.id
    end)
    return out
end

-- E.ForSlot behind a pcall, for a display that must stand without it (the planner's squares, the slot card): ok, its data.
-- The guild's crafter list is made in slices (Crafters.lua calls ns.Pause), and Lua 5.1 cannot end a slice inside a pcall: the
-- yield is an error there, and the slot stood without its enchantments. So the list is made before the pcall, and no slice ends
-- inside it (Core/Slices.lua). An error is shown once, not swallowed.
local reported = {}
function E.Safe(slotKey, opts)
    if ns.Crafters then ns.Crafters.Has(0) end
    ns.Slices.Hold()
    local ok, res = pcall(E.ForSlot, slotKey, opts)
    ns.Slices.Release()
    if not ok and not reported[tostring(res)] then
        reported[tostring(res)] = true
        ns.ReportError(res)
    end
    return ok, res
end

function E.GainText(row)
    if not row.scored then return "" end
    if type(row.total) == "number" then return ns.UpgradePct(row.total) end
    if type(row.score) == "number" then return ("%+d"):format(math.floor(row.score + 0.5)) end
    return ""
end

-- The chosen enchantment of a slot (F-364) for a spec (default the one in use): bis.chars[<name>].ench[<spec>][<slot>]; nil without.
function E.Goal(slotKey, spec)
    local c = ns.BisChar()
    spec = spec or ns.BisSpec()
    local t = c and type(c.ench) == "table" and spec and c.ench[spec]
    return type(t) == "table" and t[slotKey] or nil
end

-- Makes an enchantment the goal of a slot; nil lifts it. The page that calls it draws itself again.
function E.SetGoal(slotKey, id)
    local c, spec = ns.BisChar(), ns.BisSpec()
    if not (c and spec and ns.BIS_SLOT_NAME[slotKey]) then return false end
    local all = type(c.ench) == "table" and c.ench or {}
    local t = type(all[spec]) == "table" and all[spec] or {}
    t[slotKey] = id
    all[spec] = next(t) and t or nil
    c.ench = next(all) and all or nil
    return true
end

-- The row of a slot's goal in its data (E.ForSlot): worn = it is on the item. nil without a goal, or when it does not fit the worn item.
function E.GoalRow(ench, slotKey)
    local id = ench and E.Goal(slotKey)
    if not id then return nil end
    for _, row in ipairs(ench.all) do if row.id == id then return row end end
    return nil
end

-- What a row's enchantment takes: the finished item when one lies in the bags (used: how many other goals took already) or nothing
-- else is known, else its recipe's reagents; { { item, n } } or nil.
local function needs(row, used)
    local item, list
    for _, s in ipairs(row.sources) do
        if s.kind == "i" then
            if ns.Prof and ns.Prof.Count(s.id) > (used[s.id] or 0) then
                used[s.id] = (used[s.id] or 0) + 1
                return { { s.id, 1 } }
            end
            item = item or s.id
        elseif not list and ns.Prof and ns.Prof.Reagents then
            list = ns.Prof.Reagents(s.id)
        end
    end
    return list or (item and { { item, 1 } }) or nil
end

-- The goals of every slot (by: { [slot] = E.ForSlot's data }) and what the ones not yet on their item take together:
-- goals = { { slot, name, row, unknown } }, mats = { { id, need, have, names } } (the missing ones first), todo = how many goals are missing.
function E.Plan(by)
    local goals, mats, at, used, todo = {}, {}, {}, {}, 0
    for _, sl in ipairs(Gear.SLOTS) do
        local row = E.GoalRow(by[sl.key], sl.key)
        if row then
            local g = { slot = sl.key, name = sl.name, row = row }
            goals[#goals + 1] = g
            if not row.worn then
                todo = todo + 1
                local list = needs(row, used)
                g.unknown = list == nil or nil
                for _, r in ipairs(list or {}) do
                    local m = at[r[1]]
                    if not m then
                        m = { id = r[1], need = 0, have = ns.Prof and ns.Prof.Count(r[1]) or 0, names = {} }
                        at[r[1]], mats[#mats + 1] = m, m
                    end
                    m.need = m.need + r[2]
                    m.names[#m.names + 1] = sl.name
                end
            end
        end
    end
    table.sort(mats, function(a, b)
        local x, y = a.have >= a.need, b.have >= b.need
        if x ~= y then return y end
        return a.id < b.id
    end)
    return goals, mats, todo
end

-- The rank a recipe needs: the profession data's own (a recipe learned from an item says 1 in the client's skill table), else the source's.
local function rankOf(s)
    local Pr = ns.Prof
    local r = Pr and Pr.Recipe and Pr.Recipe(s.id)
    return math.max(s.level, r and Pr.LearnRank and Pr.LearnRank(r) or 0)
end

-- Who of the guild can make a row's enchantment (the crafters of its first recipe).
function E.Crafters(row)
    for _, s in ipairs(row.sources) do
        if s.kind == "r" then return ns.Crafters and ns.Crafters.ForSpell(s.id) or {} end
    end
    return {}
end

-- What the client says the enchantment does (its recipe's description), else nil.
function E.Describe(row)
    for _, s in ipairs(row.sources) do
        if s.kind == "r" and ns.Prof then return (ns.Prof.SpellDescription(s.id)) end
    end
    return nil
end

-- The source line of a row: "Verzauberkunst 245", "Lederverarbeitung: Mittleres Rüstungsset",
-- "Gegenstand: ..."; with "ab Stufe N" when the item needs a higher level.
function E.SourceText(row)
    local s = row.sources[1]
    local text
    if s.kind == "r" then
        text = ("%s %d"):format(ns.Prof and ns.Prof.NameOf(s.skill) or "?", rankOf(s))
    else
        text = L["Gegenstand"]
    end
    if row.later then text = text .. " · " .. L["ab Stufe %d"]:format(row.later) end
    return text
end

-- Who of the guild can make it, one line each (F-403): by its recipe or as an item; online green, away orange, the others grey.
local TIP_CRAFTERS = 8
local function addCrafters(row)
    local Cr = ns.Crafters
    if not Cr then return end
    local list, seen = {}, {}
    for _, s in ipairs(row.sources) do
        for _, c in ipairs(s.kind == "r" and Cr.ForSpell(s.id) or s.kind == "i" and Cr.ForItem(s.id) or {}) do
            if not seen[c.name] then
                seen[c.name] = true
                list[#list + 1] = c
            end
        end
    end
    GameTooltip:AddLine(" ")
    if #list == 0 then
        GameTooltip:AddLine(L["Niemand aus der Gilde kann es, soweit bekannt."], 0.6, 0.6, 0.6, true)
        return
    end
    local T = ns.Theme
    GameTooltip:AddLine(L["Wer es in der Gilde kann:"], 1, 0.82, 0)
    for i, c in ipairs(list) do
        if i > TIP_CRAFTERS then
            GameTooltip:AddLine("  " .. L["+%d weitere"]:format(#list - TIP_CRAFTERS), 0.6, 0.6, 0.6)
            break
        end
        local col = c.online and (c.away and T.ORANGE or T.GREEN) or T.GREY
        local state = c.own and L["dein Charakter"] or c.online and (c.away and L["abwesend"] or L["online"]) or ""
        GameTooltip:AddDoubleLine(("  %s%s (%d)|r"):format(col, c.name, c.rank), col .. state .. "|r")
    end
end

-- The tooltip of a row: name, stats, what it does, what it brings, who of the guild can make it, every source with its reagents (own of needed); hint: the last line.
function E.Tooltip(owner, row, hint)
    local GREEN, GREY = { 0.31, 0.82, 0.42 }, { 0.6, 0.6, 0.6 }
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(row.name, 1, 0.82, 0)
    if row.text ~= "" then GameTooltip:AddLine(row.text, GREEN[1], GREEN[2], GREEN[3], true) end
    local does = E.Describe(row)
    if does then GameTooltip:AddLine(does, 1, 1, 1, true) end
    if row.worn then
        GameTooltip:AddLine(L["Auf deinem Item."], GREEN[1], GREEN[2], GREEN[3])
    elseif row.scored then
        GameTooltip:AddLine(L["Bringt dir %s gegenüber jetzt."]:format(E.GainText(row)), GREEN[1], GREEN[2], GREEN[3], true)
    end
    if row.worth then
        GameTooltip:AddLine(L["Effekt: wie %d %s (Simulation, Stufe 60)"]:format(math.floor(row.worth + 0.5), Gear.UNIT_LABELS[row.unit]),
            GREY[1], GREY[2], GREY[3], true)
    elseif row.fx then
        GameTooltip:AddLine(L["Hat einen Effekt, den die Wertung nicht zählt."], GREY[1], GREY[2], GREY[3], true)
    end
    addCrafters(row)
    local Pr = ns.Prof
    for _, s in ipairs(row.sources) do
        GameTooltip:AddLine(" ")
        if s.kind == "r" then
            GameTooltip:AddLine(L["Rezept: %s %d"]:format(Pr and Pr.NameOf(s.skill) or "?", rankOf(s)), 1, 0.82, 0)
            local r = Pr and Pr.Recipe and Pr.Recipe(s.id)
            for _, src in ipairs(r and Pr.Sources and Pr.Sources(r) or {}) do
                GameTooltip:AddLine("  " .. src.text, 0.85, 0.85, 0.85, true)
            end
            for _, g in ipairs(Pr and Pr.Reagents and Pr.Reagents(s.id) or {}) do
                local have = Pr.Count(g[1])
                local c = have >= g[2] and GREEN or GREY
                local f = C_Item and C_Item.GetItemIconByID
                local icon = f and ns.Plain(f(g[1]))
                GameTooltip:AddDoubleLine((icon and ("|T%s:14:14|t "):format(icon) or "  ") .. (itemName(g[1]) or ("#" .. g[1])),
                    ("%d/%d"):format(have, g[2]), 1, 1, 1, c[1], c[2], c[3])
            end
        else
            GameTooltip:AddLine(L["Gegenstand: %s"]:format(itemName(s.id) or ("#" .. s.id)), 1, 0.82, 0)
            if s.level > 1 then GameTooltip:AddLine("  " .. L["Mindeststufe %d"]:format(s.level), 0.85, 0.85, 0.85) end
            if Pr then GameTooltip:AddLine("  " .. L["in der Tasche: %d"]:format(Pr.Count(s.id)), 0.85, 0.85, 0.85) end
        end
    end
    if hint then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(hint, GREY[1], GREY[2], GREY[3], true)
    end
    GameTooltip:Show()
end

-- A click on a row: Shift puts the recipe's or item's link into the chat; else the map target on the first source with a place, or on the item's sources.
function E.Click(row)
    local s = row.sources[1]
    if IsShiftKeyDown and IsShiftKeyDown() then
        local link
        if s.kind == "r" then
            local f = C_Spell and C_Spell.GetSpellLink
            link = f and ns.Plain(f(s.id))
        else
            local _, l = C_Item.GetItemInfo(s.id)
            link = ns.Plain(l)
        end
        local CU = _G.ChatFrameUtil
        if link and CU and CU.InsertLink and not CU.InsertLink(link) and CU.OpenChat then CU.OpenChat(link) end
        return
    end
    local Pr = ns.Prof
    for _, src in ipairs(row.sources) do
        if src.kind == "r" and Pr then
            local r = Pr.Recipe and Pr.Recipe(src.id)
            for _, p in ipairs(r and Pr.Sources and Pr.Sources(r) or {}) do
                if p.point and ns.MapSetPoint then
                    local ok, why = ns.MapSetPoint(p.point, p.text)
                    if not ok and why then ns.msg(why) end
                    return
                end
            end
        elseif src.kind == "i" and ns.MapSetTarget then
            local ok = ns.MapSetTarget(src.id)
            if ok then return end
        end
    end
    ns.msg(L["Für diese Verzauberung kennt Amisia keinen Ort."])
end

function E.CardLine(slotKey)
    local ok, res = E.Safe(slotKey)
    if not ok or not res then return nil end
    local now = res.current and res.current.name or (ns.Theme.RED .. L["Keine"] .. "|r")
    local best = res.list[1]
    if best and best.scored and not best.later then
        return L["Verzauberung: %s · besser: %s (%s)"]:format(now, best.name, E.GainText(best))
    end
    return L["Verzauberung: %s"]:format(now)
end
end)
