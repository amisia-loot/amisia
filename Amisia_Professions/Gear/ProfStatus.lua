-- What the own character still needs for a recipe (F-367, D-278): rank, reputation, specialisation, side; whether one can learn it now, and
-- whether it is in the game at all yet. The page's recipe card, its filter "Lernbar" and the progress of a profession read it.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local Pr = ns.Prof
local S = {}
ns.ProfStatus = S

local function data() return ns.Data and ns.Data("PROFESSIONS") or nil end

-- Whether nobody can have the recipe now (data LATER): 1 its raid or reputation is not open yet, 2 no source names it and nobody has seen it (3: Classic had
-- it at the Lunar Festival); nil when it is in the game. What the player holds, saw at a vendor or knows of the guild proves more than the data.
function S.Later(r)
    local d = data()
    local mark = d and d.LATER and d.LATER[r.spell]
    if not mark then return nil end
    if Pr.Known(r.spell, r.skill) == true or (ns.Crafters and ns.Crafters.Has(r.spell)) then return nil end
    for _, id in ipairs(r.items) do
        if Pr.Count(id) > 0 then return nil end
        local seen = Pr.Observed(id)
        if seen and (#seen.vendors > 0 or #seen.drops > 0) then return nil end
    end
    return mark
end

-- The own standing with a faction 1 (hated) .. 8 (exalted) and its name in the player's language; nil, name while the client does not say (never met).
function S.Standing(faction)
    local names = data() and data().FN and data().FN[faction]
    local en, de = tostring(names or ""):match("^([^|]*)|(.*)$")
    local name = ns.GERMAN and de or en
    local C = _G.C_Reputation
    local standing, said
    if type(C) == "table" and type(C.GetFactionDataByID) == "function" then
        local ok, info = pcall(C.GetFactionDataByID, faction)
        if ok and type(info) == "table" then standing, said = tonumber(ns.Plain(info.reaction)), ns.Plain(info.name) end
    end
    if not standing and type(_G.GetFactionInfoByID) == "function" then
        local ok, n, _, st = pcall(_G.GetFactionInfoByID, faction)
        if ok then standing, said = tonumber(ns.Plain(st)), ns.Plain(n) end
    end
    if standing and (standing < 1 or standing > 8) then standing = nil end
    if not name or name == "" then name = type(said) == "string" and said ~= "" and said or ("#" .. tostring(faction)) end
    return standing, name
end

-- The specialisations that teach a recipe: { [recipe] = { spell, ... } }, once per data table.
local paths
local function pathsOf(spell)
    local d = data()
    if not paths or paths.data ~= d then
        paths = { data = d, of = {} }
        for path, s in pairs(d and d.SPEC or {}) do
            for r in tostring(s):match("([%d.]*)$"):gmatch("%d+") do
                r = tonumber(r)
                paths.of[r] = paths.of[r] or {}
                table.insert(paths.of[r], path)
            end
        end
        for _, list in pairs(paths.of) do table.sort(list) end
    end
    return paths.of[spell]
end

-- Whether the character has a specialisation that teaches the recipe: true, false, or nil for a recipe no specialisation teaches.
function S.PathKnown(spell)
    local list = pathsOf(spell)
    if not list then return nil end
    for _, path in ipairs(list) do
        if ns.ProfFavor and ns.ProfFavor.Known(path) == true then return true end
    end
    return false
end

local NEUTRAL = 4

local function rankNeed(need, rank, own)
    if rank > own then need[#need + 1] = { kind = "rank", need = rank, have = own } end
end

local function repNeed(need, faction, standing)
    local have, name = S.Standing(faction)
    if not have or have < standing then need[#need + 1] = { kind = "rep", faction = faction, name = name, need = standing, have = have } end
end

-- The ways to a recipe, each { kind, need = { what is missing }, item, npc, price, event }: kind "B" the recipe item is in the own bags or bank, "A"
-- with the profession, "T" trainer, "Q" quest, "V" a vendor, "F" a vendor for price Merchant's Favor, "E" a vendor only a festival brings (event),
-- "D" a drop, "P" presumably a trainer (nothing says so), "?" nobody knows where from. The other side's ways say so in need.
local function ways(r, own)
    local out = {}
    local side = ns.OwnFaction and ns.OwnFaction()
    local learn = Pr.LearnRank(r)
    local d = data()
    local function add(kind, rank, fac)
        local w = { kind = kind, need = {} }
        rankNeed(w.need, rank, own)
        if fac and fac ~= "" and side and fac ~= side then w.need[#w.need + 1] = { kind = "side", side = fac } end
        out[#out + 1] = w
        return w
    end
    local trainer = Pr.HasTrainer(r)
    for _, tok in ipairs(r.src) do
        if tok == "A" then add("A", learn) end
        if tok == "S" or tok:match("^T%d$") then trainer = true end
    end
    if trainer then add("T", learn) end
    for _, id in ipairs(r.quests or {}) do
        local q = Pr.Quest(id)
        add("Q", learn, q and q.faction)
    end
    for _, id in ipairs(r.items) do
        local ri = Pr.RecipeItem(id)
        if ri then
            local rank = ri.rank > 0 and ri.rank or learn
            local function item(kind, fac)
                local w = add(kind, rank, fac)
                w.item = id
                if ri.faction > 0 and ri.standing > 1 then repNeed(w.need, ri.faction, ri.standing) end
                return w
            end
            if Pr.Count(id) > 0 then item("B") end
            local sold, loot = false, false   -- the data names a vendor or a mob
            for _, tok in ipairs(ri.sources) do
                local k = tok:sub(1, 1)
                if k == "F" then
                    local price, standing, fac = tok:match("^F(%d+)@(%d)([AH])$")
                    if price then
                        sold = true
                        local w = item("F", fac)
                        w.price = tonumber(price)
                        local trade = d and d.TFAC and d.TFAC[fac]
                        if trade and tonumber(standing) > NEUTRAL then repNeed(w.need, trade, tonumber(standing)) end
                    end
                elseif k == "V" then
                    local id_ = tonumber(tok:sub(2))
                    local npc = Pr.Npc(id_)
                    local event = d and d.EV and d.EV[id_]
                    local w = item(event and "E" or "V", npc and npc.faction)
                    w.npc, w.event, sold = id_, event, true
                    w.cost = select(2, S.Cost(id, id_)) or 0
                elseif k == "Q" then
                    local q = Pr.Quest(tonumber(tok:sub(2)))
                    item("Q", q and q.faction)
                else
                    item("D")
                    loot = true
                end
            end
            local seen = Pr.Observed(id)
            -- a sighting of one's own knows neither price nor standing: it only counts where the data names nobody
            if seen and #seen.vendors > 0 and not sold then item("V") end
            if seen and #seen.drops > 0 and not loot then item("D") end
            if #ri.sources == 0 and not seen then item(ri.faction > 0 and "V" or "?") end
        end
    end
    if #out == 0 then add(Pr.PresumedTrainer(r) and "P" or "?", learn) end
    -- a path's recipe needs the path, whichever way it comes
    local list = pathsOf(r.spell)
    if list then
        local any = false
        for _, path in ipairs(list) do any = any or ns.ProfFavor ~= nil and ns.ProfFavor.Known(path) == true end
        if not any then
            for _, w in ipairs(out) do w.need[#w.need + 1] = { kind = "path", paths = list } end
        end
    end
    return out
end

local EASE = { B = 0, A = 1, T = 2, V = 3, Q = 4, F = 5, E = 6, D = 7, P = 8, ["?"] = 9 }
local OPEN = { D = "find", E = "find", P = "source", ["?"] = "source" }   -- the state of a way with nothing missing; else "ready"

-- Where the own character stands with a recipe: { state, way, need, item, npc, price, event }. state: "known", "later" (not in the game yet), "unsure"
-- (nobody has seen it, no source names it), "none" (not the own profession), "missing" (need: what the easiest way still asks), "ready" (the own
-- bags, a trainer, a vendor or a quest give it now), "find" (everything is met, but it drops or its vendor comes with a festival), "source"
-- (everything known is met, but nobody knows for sure where it comes from).
function S.Of(r)
    if Pr.Known(r.spell, r.skill) == true then return { state = "known" } end
    local mark = S.Later(r)
    if mark then return { state = mark == 1 and "later" or "unsure", event = mark == 3 and "L" or nil } end
    local own = Pr.Rank(r.skill)
    if not own then return { state = "none" } end
    local best
    for _, w in ipairs(ways(r, own)) do
        local better = not best or #w.need < #best.need
        if best and #w.need == #best.need then
            better = EASE[w.kind] < EASE[best.kind] or (w.kind == best.kind and (w.cost or 0) < (best.cost or 0))
        end
        if better then best = w end
    end
    local state = #best.need > 0 and "missing" or OPEN[best.kind] or "ready"
    return { state = state, way = best.kind, need = best.need, item = best.item, npc = best.npc, price = best.price, event = best.event }
end

-- Whether nothing known stands in the way of learning it now (the page's filter "Lernbar"): a drop still has to be found.
function S.Learnable(r)
    local s = S.Of(r).state
    return s == "ready" or s == "find" or s == "source"
end

-- The progress of a profession: { all (recipes in the game), known, ready, find, source, missing, later, unsure }; nil while its window was never read.
function S.Progress(skill)
    if not Pr.HasSnapshot(skill) then return nil end
    local out = { all = 0, known = 0, ready = 0, find = 0, missing = 0, later = 0, source = 0, none = 0, unsure = 0 }
    for _, r in ipairs(Pr.Recipes(skill)) do
        local s = S.Of(r).state
        out[s] = out[s] + 1
        if s ~= "later" and s ~= "unsure" then out.all = out.all + 1 end
        if ns.Pause then ns.Pause() end
    end
    return out
end

local WAY = { A = L["kommt mit dem Beruf"], T = L["beim Lehrer"], Q = L["durch eine Quest"], V = L["beim Händler"],
    B = L["das Rezept liegt bei dir, benutze es"] }

local EVENT = { W = L["Winterhauchfest"], D = L["Dunkelmond-Jahrmarkt"] }

-- What a vendor asks for a recipe item besides gold (data VC): "8x Item name" and the number of pieces, nil for gold or Merchant's Favor.
function S.Cost(item, npc)
    local d = data()
    local line = d and d.VC and d.VC[tonumber(item)]
    for who, asks in tostring(line or ""):gmatch("(%d+)=([^,]+)") do
        if tonumber(who) == tonumber(npc) then
            local out, sum = {}, 0
            for kind, id, n in asks:gmatch("([ci])(%d+):(%d+)") do
                local name
                id = tonumber(id)
                if kind == "i" then
                    name = ns.ItemName and ns.ItemName(id) or Pr.ItemInfo(id) or ("Item " .. id)
                else
                    local C = _G.C_CurrencyInfo
                    local ok, info = pcall(function() return C.GetCurrencyInfo(id) end)
                    name = ok and type(info) == "table" and ns.Plain(info.name) or L["einer besonderen Währung"]
                end
                out[#out + 1] = ("%sx %s"):format(n, tostring(name))
                sum = sum + tonumber(n)
            end
            if #out > 0 then return table.concat(out, " + "), sum end
            return nil
        end
    end
end

-- What stands behind a vendor in the recipe's sources: " (8x Item name, nur Winterhauchfest)", "" for a plain one.
function S.VendorNote(item, npc)
    local d = data()
    local event = d and d.EV and EVENT[d.EV[tonumber(npc)]]
    local parts = { (S.Cost(item, npc)) }
    if event then parts[#parts + 1] = L["nur %s"]:format(event) end
    return #parts > 0 and (" (%s)"):format(table.concat(parts, ", ")) or ""
end

-- One missing thing as text: "Rang 285 (du: 270)" (the other side's recipe has its own sentence, S.Text).
function S.NeedText(n)
    if n.kind == "rank" then return L["Rang %d (du: %d)"]:format(n.need, n.have) end
    if n.kind == "rep" then
        local want = Pr.STANDING[n.need] or "?"
        if not n.have then return L["Ruf %s: %s"]:format(n.name, want) end
        return L["Ruf %s: %s (du: %s)"]:format(n.name, want, Pr.STANDING[n.have] or "?")
    end
    local names = {}
    for _, spell in ipairs(n.paths) do names[#names + 1] = Pr.SpellName(spell) or ("#" .. spell) end
    return L["Spezialisierung %s"]:format(table.concat(names, L[" oder "]))
end

-- The card's line: text and colour name ("green", "orange", "yellow", "grey"); nil for a known recipe.
function S.Text(r)
    local s = S.Of(r)
    if s.state == "known" then return nil end
    if s.state == "later" then return L["Noch nicht im Spiel: kommt mit einem späteren Raid oder Ruf."], "grey" end
    if s.state == "unsure" and s.event then
        return L["Unbestätigt: in Classic gab es das beim Mondfest, in Forever hat es noch niemand gesehen."], "grey"
    end
    if s.state == "unsure" then return L["Unbestätigt: keine Quelle nennt es, und niemand hat es im Spiel gesehen."], "grey" end
    if s.state == "none" then return L["Diesen Beruf hast du nicht."], "grey" end
    if s.state == "missing" then
        local parts = {}
        for _, n in ipairs(s.need) do
            if n.kind == "side" then
                return L["Das Rezept gibt es nur auf der anderen Seite (%s), vielleicht hat es das Auktionshaus."]:format(
                    Pr.FACTION_NAME[n.side] or tostring(n.side)), "orange"
            end
        end
        for _, n in ipairs(s.need) do parts[#parts + 1] = S.NeedText(n) end
        return L["Dir fehlt noch: %s"]:format(table.concat(parts, ", ")), "orange"
    end
    if s.event then return L["Rang reicht. Den Händler gibt es nur zeitweise: %s."]:format(EVENT[s.event] or "?"), "yellow" end
    if s.state == "find" then return L["Rang reicht. Das Rezept ist ein Drop, vielleicht hat es das Auktionshaus."], "yellow" end
    if s.way == "P" then return L["Rang reicht. Vermutlich bringt es ein Lehrer bei, sicher ist das nicht."], "yellow" end
    if s.state == "source" then return L["Rang reicht. Woher es das Rezept gibt, weiß noch niemand."], "yellow" end
    if s.way == "F" then return L["Jetzt lernbar: beim Händler für %d Händlergunst."]:format(s.price), "green" end
    local cost = s.way == "V" and S.Cost(s.item, s.npc)
    if cost then return L["Jetzt lernbar: beim Händler für %s."]:format(cost), "green" end
    return L["Jetzt lernbar: %s."]:format(WAY[s.way] or "?"), "green"
end
end)
