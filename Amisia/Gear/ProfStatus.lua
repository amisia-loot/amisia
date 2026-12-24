-- What the own character still needs for a recipe (F-367, D-278): rank, reputation, specialisation, side; whether one can learn it now, and
-- whether it is in the game at all yet. The page's recipe card, its filter "Lernbar" and the progress of a profession read it.
local ADDON, ns = ...
ns.Load(function()

local L = ns.L
local Pr = ns.Prof
local S = {}
ns.ProfStatus = S

local function data() return ns.Data and ns.Data("PROFESSIONS") or nil end

-- Whether one cannot have the recipe yet: its raid or reputation is not open (data LATER).
function S.Later(spell)
    local d = data()
    return d ~= nil and d.LATER ~= nil and d.LATER[tonumber(spell)] ~= nil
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

local function rankNeed(need, rank, own)
    if rank > own then need[#need + 1] = { kind = "rank", need = rank, have = own } end
end

-- The ways to a recipe, each { kind, need = { what is missing }, item }: kind "T" trainer, "A" with the profession, "Q" quest, "V" a vendor (also for
-- Merchant's Favor), "D" a drop, "B" the recipe item is in the own bags or bank, "?" nobody knows where from. Only the ways open to the own side; the other side's say so in need.
local function ways(r, own)
    local out = {}
    local side = ns.OwnFaction and ns.OwnFaction()
    local function add(kind, item)
        local w = { kind = kind, need = {}, item = item }
        out[#out + 1] = w
        return w
    end
    local trainer = Pr.HasTrainer(r) or Pr.PresumedTrainer(r)
    for _, tok in ipairs(r.src) do
        if tok == "A" then
            rankNeed(add("A").need, Pr.LearnRank(r), own)
        elseif tok == "S" or tok:match("^T%d$") then
            trainer = true
        end
    end
    if trainer then rankNeed(add("T").need, Pr.LearnRank(r), own) end
    if #(r.quests or {}) > 0 then
        local other
        local w = add("Q")
        rankNeed(w.need, Pr.LearnRank(r), own)
        for _, id in ipairs(r.quests) do
            local q = Pr.Quest(id)
            if not side or not q or q.faction == "" or q.faction == side then other = false break end
            other = q.faction
        end
        if other then w.need[#w.need + 1] = { kind = "side", side = other } end
    end
    for _, id in ipairs(r.items) do
        local ri = Pr.RecipeItem(id)
        if ri then
            local kinds, open, other = {}, #ri.sources == 0, nil
            for _, tok in ipairs(ri.sources) do
                local k = tok:sub(1, 1)
                local fac = k == "F" and tok:match("([AH])$") or nil
                if k == "V" then
                    local npc = Pr.Npc(tok:sub(2))
                    fac = npc and npc.faction or nil
                end
                if fac and fac ~= "" and side and fac ~= side then
                    other = fac
                else
                    open = true
                    kinds[(k == "F" and "V") or ((k == "Z" or k == "W") and "D") or k] = true
                end
            end
            local seen = Pr.Observed(id)
            if seen and #seen.vendors > 0 then kinds.V, open = true, true end
            if seen and #seen.drops > 0 then kinds.D, open = true, true end
            local mine = Pr.Count(id) > 0
            open = open or mine
            local w = add(mine and "B" or kinds.V and "V" or kinds.Q and "Q" or kinds.D and "D" or (other and "V") or (ri.faction > 0 and "V") or "?", id)
            rankNeed(w.need, ri.rank > 0 and ri.rank or Pr.LearnRank(r), own)
            if ri.faction > 0 and ri.standing > 1 then
                local have, name = S.Standing(ri.faction)
                if not have or have < ri.standing then
                    w.need[#w.need + 1] = { kind = "rep", faction = ri.faction, name = name, need = ri.standing, have = have }
                end
            end
            if not open then w.need[#w.need + 1] = { kind = "side", side = other } end
        end
    end
    if #out == 0 then rankNeed(add("?").need, Pr.LearnRank(r), own) end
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

local EASE = { B = 0, A = 1, T = 2, Q = 3, V = 4, D = 5, ["?"] = 6 }

-- Where the own character stands with a recipe: { state, way, need, item }. state: "known", "later" (not in the game yet), "none" (not the own
-- profession), "missing" (need: what the easiest way still asks), "ready" (the own bags, a trainer, a vendor or a quest give it now), "find" (everything is
-- met, but it drops), "source" (everything known is met, but nobody knows where it comes from).
function S.Of(r)
    if Pr.Known(r.spell, r.skill) == true then return { state = "known" } end
    if S.Later(r.spell) then return { state = "later" } end
    local own = Pr.Rank(r.skill)
    if not own then return { state = "none" } end
    local best
    for _, w in ipairs(ways(r, own)) do
        if not best or #w.need < #best.need or (#w.need == #best.need and EASE[w.kind] < EASE[best.kind]) then best = w end
    end
    local state = #best.need > 0 and "missing" or best.kind == "D" and "find" or best.kind == "?" and "source" or "ready"
    return { state = state, way = best.kind, need = best.need, item = best.item }
end

-- Whether nothing known stands in the way of learning it now (the page's filter "Lernbar"): a drop still has to be found.
function S.Learnable(r)
    local s = S.Of(r).state
    return s == "ready" or s == "find" or s == "source"
end

-- The progress of a profession: { all (recipes in the game), known, ready, find, missing, later }; nil while its window was never read.
function S.Progress(skill)
    if not Pr.HasSnapshot(skill) then return nil end
    local out = { all = 0, known = 0, ready = 0, find = 0, missing = 0, later = 0, source = 0, none = 0 }
    for _, r in ipairs(Pr.Recipes(skill)) do
        local s = S.Of(r).state
        out[s] = out[s] + 1
        if s ~= "later" then out.all = out.all + 1 end
        if ns.Pause then ns.Pause() end
    end
    return out
end

local WAY = { A = L["kommt mit dem Beruf"], T = L["beim Lehrer"], Q = L["durch eine Quest"], V = L["beim Händler"],
    B = L["das Rezept liegt bei dir, benutze es"] }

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
    if s.state == "find" then return L["Rang reicht. Das Rezept ist ein Drop, vielleicht hat es das Auktionshaus."], "yellow" end
    if s.state == "source" then return L["Rang reicht. Woher es das Rezept gibt, weiß noch niemand."], "yellow" end
    return L["Jetzt lernbar: %s."]:format(WAY[s.way] or "?"), "green"
end
end)
