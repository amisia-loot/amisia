-- What is to be done now to level a profession (F-376, docs/specs/2026-12-25-levelfenster.md), for the window beside the profession window
-- (UI/LevelWindow.lua): one single thing out of the way Gear/ProfRoute.lua planned, the rank and the bags. No frames, nothing saved, nothing sent.
-- LS.State(skill, route, vendor, main): { kind, label, name, sub, tone, icon = { item, spell }, mats, note, next, action, recipe, rank, max, skill }.
-- kind: "top" (nothing left), "level" (the character's level holds the limit), "trainer" (the next tier), "use" (a bought recipe still in the bags),
-- "buy", "learn", "craft", "part" (material for some of it), "bank" (enough, but not in the bags), "missing", "gap" (no planned recipe gives a point),
-- "none" (no route). An intermediate the way planned comes first (pre = true); other materials that could be crafted are only missing ones.
-- main: the spell of the recipe one already crafts from its intermediate (what the last state gave as main): it stays while the bags hold enough of the
-- intermediate for one more craft, else a craft without a point sent one back to the intermediate and forth again.
-- unnamed: a recipe's name is not loaded yet.
-- mats: { { item, need, bags, bank, twinks } }. action: { kind = "craft", spell } (F-379: LS.Crafts says how many) | { kind = "open", spell } (an enchantment needs its item chosen) | { kind = "way", point, name } | { kind = "tour" } | { kind = "vendor" }.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Pr, Route = ns.Prof, ns.ProfRoute

local LS = {}
ns.LevelStep = LS

local GAIN = { orange = L["sicher ein Skillpunkt"], yellow = L["oft ein Skillpunkt"], green = L["selten ein Skillpunkt"], grey = L["kein Skillpunkt mehr"] }

local unnamed = false
local function nameOf(r)
    if not Pr.SpellName(r.spell) then
        unnamed = true
        Pr.LoadSpell(r.spell)
    end
    return Pr.RecipeName(r)
end

local function whole(n) return math.max(0, math.ceil((tonumber(n) or 0) - 1e-6)) end

-- The own pieces in the bags alone (the way counts the bank too, but one crafts from the bags).
local function inBags(item)
    local f = C_Item and C_Item.GetItemCount
    if type(f) ~= "function" then return 0 end
    local ok, n = pcall(f, item, false)
    return ok and tonumber(ns.Plain(n)) or 0
end
LS.InBags = inBags

-- What times crafts of an entry take, and for how many of them the bags and all own pieces are enough.
local function materials(parts, times)
    local out, now, all = {}, times, times
    for _, p in ipairs(parts or {}) do
        local bags, have = inBags(p.item), Route.Have(p.item)
        have = math.max(have, bags)
        local each = math.max(1, p.n)
        now, all = math.min(now, math.floor(bags / each)), math.min(all, math.floor(have / each))
        out[#out + 1] = { item = p.item, need = whole(p.n * times), bags = bags, bank = have - bags, twinks = Route.Twinks(p.item) }
    end
    return out, now, all
end

local function placeName(npc)
    if not npc then return nil end
    local zone = npc.point and Pr.ZoneName(npc.point.map) or (npc.zone and Pr.ZoneName(npc.zone))
    return (npc.name or ("NPC " .. tostring(npc.id))) .. (zone and (", " .. zone) or "")
end

-- The nearest of some NPCs with a place, else the first one.
local function nearest(list)
    local points, owner = {}, {}
    for _, npc in ipairs(list or {}) do
        if npc.point then
            points[#points + 1] = npc.point
            owner[npc.point] = npc
        end
    end
    local point = ns.MapNearest and ns.MapNearest(points) or points[1]
    return point and owner[point] or (list and list[1]) or nil
end

-- The trainer tier of a recipe's list (its source token T1..T4), nil for a recipe of no such list.
local function recipeTier(r)
    local tier
    for _, tok in ipairs(r and r.src or {}) do
        local t = tonumber(tostring(tok):match("^T([1-4])$"))
        if t then tier = tier and math.min(tier, t) or t end
    end
    return tier
end
LS.RecipeTier = recipeTier

-- Who teaches a recipe: the trainers the data names for it (own side or neutral), else the nearest of the profession who teaches the recipe's tier; true where
-- the data does not say which trainer teaches what (whether he does is open then).
local function teacher(r)
    local mine, list = ns.OwnFaction and ns.OwnFaction(), {}
    for _, id in ipairs(r.trainers or {}) do
        local n = Pr.Npc(id)
        if n and n.point and (not mine or not n.faction or n.faction == "" or n.faction == mine) then list[#list + 1] = n end
    end
    if #list > 0 then return nearest(list) end
    local tier = recipeTier(r)
    return Pr.NearestTrainer(r.skill, tier), not (tier and Pr.HasTrainerTiers(r.skill))
end

-- Who teaches a tier (F-412, D-313): the nearest trainer of the own side or a neutral one whom the data names for that tier; nobody else, however near. Data
-- without the trainers' tiers: as before, from the third tier on those in the capitals first.
local function tierTeacher(skill, tier)
    tier = tonumber(tier)
    if Pr.HasTrainerTiers(skill) then return Pr.NearestTrainer(skill, tier) end
    local list = {}
    if (tier or 0) >= 3 then
        for _, n in ipairs(Pr.Trainers(skill)) do if n.order == 1 then list[#list + 1] = n end end
    end
    return nearest(list) or Pr.NearestTrainer(skill)
end

LS.TierTeacher = tierTeacher

-- Where a tier is learned: { kind = "trainer", npc } | { kind = "book", item, npc (who sells it), price } | { kind = "quest", quest, npc (its giver),
-- point } | nil. Cooking, first aid and fishing have a book for the third tier and a quest for the fourth; no trainer teaches those.
function LS.TierWhere(skill, tier)
    local npc = tierTeacher(skill, tier)
    if npc then return { kind = "trainer", npc = npc } end
    local src = Pr.TierSource(skill, tier)
    if not src then return nil end
    local mine = ns.OwnFaction and ns.OwnFaction()
    local function own(side) return not mine or not side or side == "" or side == mine end
    for _, item in ipairs(src.items) do
        local price, vendors = Route.RecipePrice(item)
        local list = {}
        for _, n in ipairs(vendors or {}) do if n.point then list[#list + 1] = n end end
        if #list > 0 then return { kind = "book", item = item, npc = nearest(list), price = price } end
    end
    for _, id in ipairs(src.quests) do
        local q = Pr.Quest(id)
        if q and own(q.faction) then
            local giver = q.giver and Pr.Npc(q.giver) or nil
            local point = q.point or giver and giver.point
            return { kind = "quest", quest = id, npc = { id = q.giver, name = giver and giver.name or nil, point = point }, point = point }
        end
    end
    if src.items[1] then return { kind = "book", item = src.items[1] } end
    return nil
end

-- Whether a trainer or vendor recipe follows a gap, so it is no end of the way.
local function goesOn(route, i)
    for k = i + 1, #route.steps do if route.steps[k].kind == "recipe" then return true end end
    return false
end

local function gapText(s, vendor)
    if s.why == "low" then
        return vendor and L["Von %d bis %d geben die planbaren Rezepte kaum noch Punkte."]:format(s.from, s.to)
            or L["Von %d bis %d geben Lehrerrezepte kaum noch Punkte."]:format(s.from, s.to)
    end
    return vendor and L["Von %d bis %d gibt kein planbares Rezept Punkte."]:format(s.from, s.to)
        or L["Von %d bis %d gibt kein Lehrerrezept Punkte."]:format(s.from, s.to)
end

local function way(npc) return npc and npc.point and { kind = "way", point = npc.point, name = npc.name } or nil end

-- The grey line about the step after this one.
local function after(route, i, vendor)
    for k = i + 1, #route.steps do
        local s = route.steps[k]
        if not s.done then
            if s.kind == "recipe" then return L["Danach: etwa %dx %s"]:format(s.times, nameOf(s.recipe)) end
            if s.kind == "trainer" then return L["Danach: zum Lehrer, %s lernen"]:format(s.name or L["nächste Stufe"]) end
            if s.kind == "buy" then return L["Danach: Rezept kaufen, %s"]:format(nameOf(s.recipe)) end
            if s.kind == "gap" then
                if vendor then return L["Danach: von %d bis %d kaum Punkte"]:format(s.from, s.to) end
                return goesOn(route, k) and L["Danach: von %d bis %d Rezepte vom Händler"]:format(s.from, s.to)
                    or L["Danach: ab %d nur noch Rezepte vom Händler"]:format(s.from)
            end
        end
    end
    if route.levelCap then return L["Danach: mehr geht erst mit höherer Stufe"] end
    return L["Danach: geschafft, Höchstrang %d"]:format(route.top)
end

-- What a trainer teaches for this step: one recipe, or the intermediate and the recipe in one visit.
local function learn(out, list, guess)
    local r, names, cost = list[1], {}, 0
    local npc, open
    for i, x in ipairs(list) do
        names[i] = nameOf(x)
        -- one price unknown: no sum, it would be too low
        local c = Route.LearnCost(x.spell)
        cost = cost and c and cost + c or nil
        local who, unsure = teacher(x)
        npc, open = npc or who, open or unsure
    end
    out.kind, out.label, out.name = "learn", L["Beim Lehrer lernen"], table.concat(names, L[" und "])
    out.icon = { item = r.item, spell = r.spell }
    local parts = {}
    if cost and cost > 0 then parts[#parts + 1] = Pr.Money(math.floor(cost + 0.5)) end
    parts[#parts + 1] = placeName(npc)
    out.sub = table.concat(parts, " · ")
    out.action = way(npc)
    if guess then
        out.note = L["Lehrer unbestätigt. Kennt er es nicht, nimm ein anderes Rezept."]
    elseif open and npc then
        out.note = L["Ob dieser Lehrer es beibringt, sagen die Daten nicht."]
    end
    return out
end

-- How many crafts one click may start (F-379, D-289): as many as the bags allow and the rank needs. stop: a series can be ended when the rank is reached, so it is
-- long enough for the rank in LS.SURE of the cases; else it is only so long that its last piece comes after the rank is reached in LS.WASTE of them, and no
-- longer than the step plans. An orange recipe ends exactly at the rank either way; an intermediate (no st.to) is made in full.
LS.WASTE, LS.SURE = 0.1, 0.95
function LS.Crafts(st, stop)
    if not (st and st.parts and st.times) then return 0 end
    local most = stop and st.to and math.huge or st.times
    local enough = stop and LS.SURE or LS.WASTE
    for _, p in ipairs(st.parts) do most = math.min(most, math.floor(inBags(p.item) / math.max(1, p.n))) end
    if most <= 0 or not st.to then return math.max(0, most) end
    local rank = Pr.Rank(st.skill) or st.rank
    local left = st.to - rank
    if left <= 0 then return 0 end
    if most == math.huge then most = st.times end   -- (a recipe without materials)
    -- at[k]: the chance of k points after n crafts; n more only while the rank is hardly reached yet
    local at, n = { [0] = 1 }, 0
    while n < most and (at[left] or 0) <= enough do
        for k = math.min(left, n + 1), 1, -1 do
            local up = (at[k - 1] or 0) * Route.Chance(st.recipe, rank + k - 1)
            at[k] = (at[k] or 0) + up
            at[k - 1] = at[k - 1] - up
        end
        n = n + 1
    end
    return n
end

-- One craft step: entry's recipe times times, as an intermediate (pre) or the recipe itself.
local function craft(out, s, entry, times, pre)
    local r = entry.r
    local mats, now, all = materials(entry.parts, times)
    local name = nameOf(r)
    out.mats, out.times, out.pre = mats, times, pre or nil
    out.icon = { item = r.item, spell = r.spell }
    out.action = { kind = r.item > 0 and "craft" or "open", spell = r.spell }
    out.parts, out.to = entry.parts, not pre and s.to or nil
    if now >= times then
        out.kind, out.label = "craft", pre and L["Zuerst"] or L["Jetzt"]
        out.name = pre and L["%dx %s"]:format(times, name) or L["noch etwa %dx %s"]:format(times, name)
    elseif now > 0 then
        out.kind, out.label = "part", pre and L["Zuerst"] or L["Jetzt"]
        out.name = L["%d von etwa %dx %s"]:format(now, times, name)
    elseif all > 0 then
        out.kind, out.label, out.name = "bank", L["Material aus der Bank holen"], L["für %dx %s"]:format(math.min(all, times), name)
        out.action = nil
    else
        out.kind, out.label, out.name = "missing", L["Es fehlt Material"], L["für etwa %dx %s"]:format(times, name)
        out.action = { kind = "tour" }
    end
    if pre then
        out.sub = L["dann etwa %dx %s"]:format(s.times, nameOf(s.recipe))
    else
        local d = Pr.Difficulty(r, out.rank, true)
        out.tone = GAIN[d] and d or nil
        out.sub = (GAIN[d] and (GAIN[d] .. " · ") or "") .. L["bis Rang %d"]:format(s.to)
    end
    out.luck = not pre and s.luck or nil
    if entry.station then out.station, out.note = entry.station, L["Braucht eine Station: %s"]:format(entry.station) end
    return out
end

local function stateOf(skill, route, vendor, main)
    local rank, max = Pr.Rank(skill)
    local out = { skill = skill, rank = rank or 0, max = max or 0 }
    if not route or not rank then
        out.kind = "none"
        return out
    end
    local i = Route.Current(route)
    local s = i and route.steps[i]
    if not s then
        if route.levelCap and rank >= route.levelCap then
            out.kind, out.label, out.name = "level", L["Für deine Stufe fertig"], L["Mehr geht erst mit höherer Stufe."]
        else
            out.kind, out.label, out.name = "top", L["Geschafft"], L["Höchstrang %d"]:format(math.max(rank, route.top))
        end
        return out
    end
    out.next = after(route, i, vendor)
    if s.kind == "trainer" then
        -- only a trainer who teaches this tier; cooking, first aid and fishing learn the upper ones from a book or a quest (F-412)
        local w = LS.TierWhere(skill, s.tier)
        local npc = w and w.npc
        out.kind, out.label, out.name = "trainer", L["Zum Lehrer"], L["%s lernen (bis %d)"]:format(s.name or L["nächste Stufe"], s.cap)
        local parts = {}
        if w and w.kind == "book" then
            out.label, out.icon = L["Buch kaufen"], { item = w.item }
            parts[1] = ns.ItemName and ns.ItemName(w.item) or ("Item " .. w.item)
            if w.price and w.price > 0 then parts[#parts + 1] = Pr.Money(w.price) end
        elseif w and w.kind == "quest" then
            out.label = L["Quest machen"]
            parts[1] = Pr.QuestName(w.quest)
        elseif not Pr.HasTrainerTiers(skill) and npc then
            out.note = L["Ob dieser Lehrer es beibringt, sagen die Daten nicht."]
        end
        parts[#parts + 1] = npc and npc.point and placeName(npc) or (w and w.kind ~= "trainer" and L["Ort unbekannt"] or L["Kein Lehrer mit bekanntem Ort."])
        out.sub, out.action = table.concat(parts, " · "), way(npc)
        return out
    end
    if s.kind == "gap" then
        out.kind, out.label = "gap", L["Hier fehlt ein Rezept"]
        out.name = gapText(s, vendor)
        if not vendor then out.action = { kind = "vendor" } end
        out.next = nil
        return out
    end
    out.recipe = s.recipe
    if s.kind == "buy" then
        out.icon = { item = s.item }
        if s.own or Pr.Count(s.item) > 0 then
            out.kind, out.label, out.name = "use", L["Rezept benutzen"], nameOf(s.recipe)
            if s.own == "mail" and Pr.Count(s.item) == 0 then
                out.label, out.sub, out.action = L["Rezept abholen"], L["Es ist noch in der Post."], way(Route.Service("M"))
                return out
            end
            out.sub = inBags(s.item) > 0 and L["Es liegt in deiner Tasche: Rechtsklick lernt es."] or L["Es liegt in deiner Bank."]
            return out
        end
        local npc = s.market and Route.Service("A") or nearest(s.vendors)
        out.kind, out.label, out.name = "buy", L["Rezept kaufen"], nameOf(s.recipe)
        local parts = { s.market and L["etwa %s (%s)"]:format(Pr.Money(s.price), ns.AhPrices.AgeText(s.age)) or Pr.Money(s.price) }
        parts[#parts + 1] = placeName(npc)
        out.sub, out.action = table.concat(parts, " · "), way(npc)
        return out
    end
    local pre = s.preEntry
    -- first what a trainer still teaches, both in one visit; then an intermediate that must be crafted; then the recipe
    local teach = {}
    if pre and s.preTimes > 0 and not s.preKnown then teach[1] = pre.r end
    if not s.known then teach[#teach + 1] = s.recipe end
    if #teach > 0 then return learn(out, teach, s.guess) end
    if pre and s.preTimes > 0 then
        local each = 1
        for _, p in ipairs(s.entry.parts) do if p.item == pre.r.item then each = math.max(1, p.n) end end
        if main ~= s.recipe.spell or inBags(pre.r.item) < each then return craft(out, s, pre, s.preTimes, true) end
    end
    out.main = pre and s.recipe.spell or nil
    return craft(out, s, s.entry, s.times)
end

function LS.State(skill, route, vendor, main)
    unnamed = false
    local out = stateOf(skill, route, vendor, main)
    out.unnamed = unnamed or nil
    return out
end
end)
