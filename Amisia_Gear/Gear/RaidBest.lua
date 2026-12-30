-- The best upgrades of a list of items for the own character (F-422, D-320), for the SR window's view "Beste Upgrades":
-- ns.RaidBest.Rank(rows, n) says which n items bring the own spec the most over what is worn, in the bags or in the bank.
-- Points per stat: the WoWSims template of the spec (GEAR_WEIGHTS.SIM), without one Amisia's weights for the raid. Within a slot the
-- simulation's BiS sets of the spec (GEAR_WEIGHTS.SETS) decide: their item comes before any other, and while it is worn nothing
-- else is an upgrade there; between slots the gain decides. Only reads and reckons: nothing is reserved, saved or sent.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Gear = ns.Gear

local RB = {}
ns.RaidBest = RB

local KEEP = 30                 -- seconds an answer is kept at most while nothing changed
local LEAST = 0.5               -- points from which an item counts as an upgrade
local DROPS = 0.25              -- how likely a reserved item drops, roughly: so much an item of the best n counts as if those before it were won
local SLOTS, INV = {}, {}
for _, sl in ipairs(Gear.SLOTS) do SLOTS[#SLOTS + 1], INV[sl.key] = sl.key, sl.inv end
local PAIR = { FINGER = { "FINGER1", "FINGER2" }, TRINKET = { "TRINKET1", "TRINKET2" } }
local OFF = { OHW = true, SHIELD = true, HELD = true }

local stamp = 0
local function changed() stamp = stamp + 1 end
RB.Changed = changed

-- What counts

-- A set of the simulation without raid gear ("Pre-BiS", the cheap ones).
local function early(name) return name:find("Pre%-BiS") ~= nil or name:find("günstig", 1, true) ~= nil end   -- l10n-ok: part of the data's set names

-- The simulation's template for a spec: raid gear before pre-raid gear, the two-hander's own set with a two-hander, "Raid" before
-- "Einzelziel" for healers; nil without one.
local function template(class, spec, two)
    local G = ns.GEAR_WEIGHTS
    local best, bestCost
    for _, t in ipairs(type(G) == "table" and type(G.SIM) == "table" and G.SIM[class] or {}) do
        if t.spec == spec then
            local cost = (early(t.name) and 4 or 0) + ((t.name:find("Zweihand", 1, true) ~= nil) ~= two and 2 or 0)
                + (t.name:find("Einzelziel", 1, true) and 1 or 0)
            if not best or cost < bestCost then best, bestCost = t, cost end
        end
    end
    return best
end

-- The items of the simulation's BiS sets of a spec: { [id] = true }, and whether there is a set.
local function bisItems(class, spec)
    local G = ns.GEAR_WEIGHTS
    local out, any = {}, false
    for _, t in ipairs(type(G) == "table" and type(G.SETS) == "table" and G.SETS[class] or {}) do
        if t.spec == spec and not early(t.name) then
            any = true
            for _, id in pairs(t.items) do out[id] = true end
        end
    end
    return out, any
end

-- The own character as the ranking sees it: class, spec, level, weights w, bis, the weapon plan, the hit that still counts.
local function setup()
    if not Gear.Available() then return nil end
    local o = ns.BisOpts()
    if not o.class or not o.spec then return nil end
    local sp = Gear.SpecInfo(o.class, o.spec)
    if not sp then return nil end
    local link = ns.Plain(GetInventoryItemLink("player", INV.MAINHAND))
    local t = template(o.class, o.spec, type(link) == "string" and ns.BisGroup(ns.ItemID(link)) == "2H")
    local w = t and Gear.PointWeights(t.w, sp.model, o.level) or Gear.Weights(o.class, o.spec, "Raid", o.level)   -- l10n-ok: setting key
    if not w then return nil end
    local c = { class = o.class, spec = o.spec, level = o.level, guessed = o.guessed, w = w, sim = t and true or false, name = L[sp.name], unread = {} }
    c.bis, c.hasSets = bisItems(o.class, o.spec)
    c.plan = o.plan or "auto"
    if c.plan == "auto" and type(sp.p) == "table" and sp.p.block then c.plan = "SHIELD" end
    -- hit over the boss's cap counts nothing: which side the spec needs, what it has without its gear, the cap
    local melee, spell = ns.BisHitNow(o)
    local meleeCap, spellCap = ns.BisHitCap({ class = o.class, spec = o.spec, kind = "Raid", level = o.level })   -- l10n-ok: setting key
    if (w.SHIT or 0) > 0 then c.hitKey, c.hit, c.hitCap = "SHIT", spell, spellCap
    elseif (w.HIT or 0) > 0 then c.hitKey, c.hit, c.hitCap = "HIT", melee, meleeCap end
    return c
end

-- Items

-- { id, group, s, hit, set } of an item (id or link), scored per weapon place when asked; nil and "loading" or nil (cannot be worn, no gear).
-- isWorn: a worn weapon counts even where the spec wants another kind (Gear.WrongWeapon).
local function read(c, item, isWorn)
    local id = tonumber(item) or ns.ItemID(item)
    local group = id and ns.BisGroup(id)
    if not group then return nil end
    local row = Gear.Item(id)
    local loc, classID, sub = row and row[1], row and row[2], row and row[3]
    if not loc or loc == "" then
        local _
        _, _, _, loc, _, classID, sub = C_Item.GetItemInfoInstant(id)
        loc = type(loc) == "string" and loc:gsub("^INVTYPE_", "") or nil
    end
    if not loc or not (classID == 2 or classID == 4) then return nil end
    if not Gear.Usable(c.class, { loc, classID, sub or 0 }, c.level, c.spec) then return nil end
    if row and (row[8] or 0) > 0 and not Gear.HasClassBit(row[8], c.class) then return nil end
    if not isWorn and Gear.WrongWeapon(c.class, c.spec, c.level, group, classID, sub or 0) then return nil end
    local s = type(item) == "string" and Gear.ReadStats(item) or nil
    if not s then
        local failed
        s, failed = Gear.Stats(id)
        if not s then return nil, not failed and "loading" or nil end
    end
    if s.CLASSES and not s.CLASSES[c.class] then return nil end
    local e = { id = id, group = group, s = s, set = Gear.SetOf(id), pts = {}, bis = c.bis[id] }
    if c.hitKey then
        e.hit = ((s.HIT or 0) + ((c.hitKey == "SHIT" and s.SHIT or c.hitKey == "HIT" and s.MHIT) or 0)) * Gear.RatingPerPoint(c.hitKey, c.level)
    end
    return e
end

local function points(c, e, slot)
    local place = Gear.WeaponPlace(slot, e.group)
    local k = place or ""
    if not e.pts[k] then e.pts[k] = Gear.Score(Gear.FxStats(e.id, e.s, c.class, c.spec, c.level, place), c.w, c.level, place, c.class) end
    return e.pts[k]
end

-- The worth of a whole outfit { [slot] = item }: its items, the set bonuses that can be scored, less the hit over the cap.
local function worth(c, fit)
    local sum, hit, sets = 0, 0, {}
    for _, slot in ipairs(SLOTS) do
        local e = fit[slot]
        if e then
            sum = sum + points(c, e, slot)
            hit = hit + (e.hit or 0)
            if e.set then sets[e.set] = (sets[e.set] or 0) + 1 end
        end
    end
    for sid, n in pairs(sets) do
        for thr, stats in pairs(Gear.SetBonusesOf(sid, c.class, c.spec, c.level)) do
            if stats and n >= thr then sum = sum + Gear.Score(stats, c.w, c.level, nil, c.class) end
        end
    end
    if c.hitBase then sum = sum - math.max(0, c.hitBase + hit - c.hitCap) * c.w[c.hitKey] end
    return sum
end

local function slotsOf(c, e)
    local g = e.group
    if PAIR[g] then return PAIR[g] end
    if g == "2H" then return (c.plan == "auto" or c.plan == "2H") and { "MAINHAND" } or {} end
    if g == "MH" then return c.plan ~= "2H" and { "MAINHAND" } or {} end
    if g == "1H" then
        if c.plan == "2H" then return {} end
        return c.plan ~= "SHIELD" and Gear.CanDualWield(c.class, c.level, c.spec) and { "MAINHAND", "OFFHAND" } or { "MAINHAND" }
    end
    if OFF[g] then
        if c.plan == "2H" or (g == "OHW" and c.plan == "SHIELD") or (g ~= "OHW" and c.plan == "DW") then return {} end
        return { "OFFHAND" }
    end
    return { Gear.CAP_ROW[g] }
end

-- The best owned partner for the other hand, when a two-hander goes: by its points alone.
local function partner(c, owned, slot, not_)
    local best, bestPts
    for _, e in ipairs(owned) do
        if e ~= not_ and e.group ~= "2H" then
            for _, s in ipairs(slotsOf(c, e)) do
                if s == slot then
                    local p = points(c, e, slot)
                    if not best or p > bestPts then best, bestPts = e, p end
                end
            end
        end
    end
    return best
end

-- The outfit with e in it where it is worth the most: gain over fit, the new outfit, the slot, the item it replaces; nil when it fits
-- nowhere. A slot with an item of the simulation's BiS set takes no other than one of the sets, a worn item without stats yet none at all
-- (it would count as an empty slot).
local function put(c, fit, e, owned)
    local now = worth(c, fit)
    local gain, out, at
    for _, slot in ipairs(slotsOf(c, e)) do
        local old = fit[slot]
        if not (old and old.bis and not e.bis) and not (c.unread[slot] or e.group == "2H" and c.unread.OFFHAND) then
            local new = Gear.Copy(fit)
            new[slot] = e
            local mh = fit.MAINHAND
            local ok = true
            if e.group == "2H" then
                new.OFFHAND = nil
            elseif mh and mh.group == "2H" and slot == "MAINHAND" then
                new.OFFHAND = partner(c, owned, "OFFHAND", e)
            elseif mh and mh.group == "2H" and slot == "OFFHAND" then
                new.MAINHAND = partner(c, owned, "MAINHAND", e)
                ok = new.MAINHAND ~= nil
            end
            local g = ok and worth(c, new) - now
            if g and (not gain or g > gain) then gain, out, at = g, new, slot end
        end
    end
    -- an off-hand in the place of a two-hander takes that one away
    local mh = fit.MAINHAND
    return gain, out, at, at and (at == "OFFHAND" and mh and mh.group == "2H" and mh or fit[at])
end

-- What is worn and what lies in bags (as links, with their suffix) and bank, as items; { [id] = true } of all; whether stats are missing.
local function possessions(c)
    local fit, list, ids, loading = {}, {}, {}, false
    local hit = 0
    for _, slot in ipairs(SLOTS) do
        local link = ns.Plain(GetInventoryItemLink("player", INV[slot]))
        if type(link) == "string" then
            local id = ns.ItemID(link)
            if id then ids[id] = true end
            local e, why = read(c, link, true)
            if why then c.unread[slot] = true end
            if e then
                fit[slot] = e
                list[#list + 1] = e
                hit = hit + (e.hit or 0)
            end
            loading = loading or why ~= nil
        end
    end
    -- the character sheet's hit less that of the worn items: talents, enchantments, buffs
    if c.hit and c.hitCap then c.hitBase = math.max(0, c.hit - hit) end
    local function add(item)
        local id = tonumber(item) or ns.ItemID(item)
        if not id or ids[id] then return end
        local e, why = read(c, item)
        ids[id] = true
        if e then list[#list + 1] = e end
        loading = loading or why ~= nil
    end
    local C = _G.C_Container
    if type(C) == "table" and C.GetContainerNumSlots and C.GetContainerItemLink then
        for bag = 0, tonumber(_G.NUM_BAG_SLOTS) or 4 do
            for slot = 1, tonumber(C.GetContainerNumSlots(bag)) or 0 do
                local link = ns.Plain(C.GetContainerItemLink(bag, slot))
                if type(link) == "string" then add(link) end
            end
        end
    end
    local char = ns.BisChar()
    for id in pairs(char and type(char.bank) == "table" and char.bank or {}) do add(id) end
    return fit, list, ids, loading
end

-- The best outfit of the own items: the better ones of bags and bank go in, the most useful first.
local function bestOwned(c, fit, list)
    for _ = 1, #SLOTS do
        local gain, out = 0.01, nil
        for _, e in ipairs(list) do
            local there = false
            for _, x in pairs(fit) do there = there or x.id == e.id end
            if not there then
                local g, new = put(c, fit, e, list)
                if g and g > gain then gain, out = g, new end
            end
        end
        if not out then return fit end
        fit = out
    end
    return fit
end

-- The list

-- What a row's item is for the spec: itself, for a set token the piece of the spec (R.Pieces of the SR round).
local function pieceFor(c, id)
    local TT = ns.TierTokens
    if not TT or not TT.Pieces or not TT.Pieces(id) then return id end
    local p = TT.Piece(id, c.class, c.spec)
    return p and p.id or nil
end

local kept
-- rows: { { id, boss } } (an id twice counts once). Returns nil without data or a spec, else { list, spec (its name), who (the same, "geraten" when guessed), sim (the
-- simulation's weights), sets (it has BiS sets), unit, loading }; list = { { id, item (the token's piece), gain (points), slot, old (the item id it
-- replaces), bis, boss, rank (1..n: the best n, one after the other) } }: the best n first, the other upgrades by their gain, then items of
-- the BiS sets whose worth cannot be reckoned (gain nil).
function RB.Rank(rows, n)
    local t, key = GetTime(), {}
    for i, r in ipairs(rows) do key[i] = r.id end
    key = table.concat({ stamp, n, table.concat(key, ",") }, "|")
    if kept and kept.key == key and t - kept.t < KEEP and t >= kept.t then return kept.res end
    local c = setup()
    if not c then return nil end
    local worn, owned, ids, loading = possessions(c)
    local fit = bestOwned(c, worn, owned)
    local all, seen = {}, {}
    for _, r in ipairs(rows) do
        local id = not seen[r.id] and pieceFor(c, r.id)
        seen[r.id] = true
        if id and not ids[id] then
            local e, why = read(c, id)
            loading = loading or why ~= nil
            if e then
                local gain, _, slot, old = put(c, fit, e, owned)
                all[#all + 1] = { id = r.id, item = id, boss = r.boss, e = e, gain = gain, slot = slot, old = old and old.id, bis = e.bis }
            end
        end
    end
    local function better(a, b)
        if a.g ~= b.g then return a.g > b.g end
        if (a.bis or false) ~= (b.bis or false) then return a.bis == true end
        return a.id < b.id
    end
    -- the best n: a second item for the slot of the first still counts when the first does not drop (DROPS)
    local list = {}
    for rank = 1, n do
        local left, listed = {}, {}
        for _, x in ipairs(all) do
            if not x.rank then
                local after
                after, x.fit = put(c, fit, x.e, owned)
                x.g = (1 - DROPS) * (x.gain or 0) + DROPS * math.max(0, after or 0)
                if (x.gain or 0) >= LEAST then
                    left[#left + 1] = x
                    if x.bis then listed[x.e.group] = true end
                end
            end
        end
        local best
        for _, x in ipairs(left) do
            if (x.bis or not listed[x.e.group]) and (not best or better(x, best)) then best = x end
        end
        if not best then break end
        best.rank, fit = rank, best.fit or fit
        list[rank] = best
    end
    local rest, unknown = {}, {}
    for _, x in ipairs(all) do
        x.g, x.fit = x.gain, nil
        if not x.rank then
            if x.gain and x.gain >= LEAST then rest[#rest + 1] = x
            elseif x.bis and x.gain and Gear.EffectText(x.item) and not Gear.EffectPoints(x.item, c.class, c.spec, c.level) then unknown[#unknown + 1] = x end
        end
    end
    table.sort(rest, better)
    for _, x in ipairs(rest) do list[#list + 1] = x end
    for _, x in ipairs(unknown) do
        x.gain = nil
        list[#list + 1] = x
    end
    local res = { list = list, spec = c.name, who = c.guessed and L["%s, geraten"]:format(c.name) or c.name, sim = c.sim, sets = c.hasSets, unit = Gear.Unit(c.w), loading = loading }
    kept = not loading and { key = key, t = t, res = res } or nil
    return res
end

-- "+38 Zauberschaden", without a unit of the weights "+38 Punkte"; the item's worth in the spec's main stat.
function RB.GainText(res, gain)
    local v = math.floor(gain + 0.5)
    if res.unit then return ("+%d %s"):format(v, Gear.UNIT_LABELS[res.unit]) end
    return L["%+d Punkte"]:format(v)
end

ns.Listen("BIS_CHANGED", changed)
ns.BisOnOwned(changed)
Gear.OnData(changed)
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED" }) do ns.OnEvent(ev, changed) end
end)
