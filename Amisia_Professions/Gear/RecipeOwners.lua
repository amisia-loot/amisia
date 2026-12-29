-- The item tooltip's lines on a recipe (F-400, D-306, prof.recipeOwners, on): which own characters know it, can learn it at their rank, can learn
-- it later, and whose recipes were never read. Read from what is kept already: the ranks (ns.AccountChars) and the known recipes of
-- every character whose profession window was open once (AmisiaDB.prof.chars). Only a recipe item loads the profession data, and only out of combat.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Pr = ns.Prof
local O = {}
ns.RecipeOwners = O

local MAX = 6           -- names in a line
local RECIPE = 9        -- Enum.ItemClass.Recipe

local function isRecipe(id)
    local f = C_Item and C_Item.GetItemInfoInstant
    if type(f) ~= "function" then return false end
    local ok, _, _, _, _, _, class = pcall(f, id)
    return ok and tonumber(ns.Plain(class)) == RECIPE
end

-- The own characters with the recipe's profession: { spell, need = the rank it takes, know, can, later, unread }, each a list of
-- { name, class, rank } (the highest rank first); nil for an item that is no known recipe.
function O.Of(item)
    local ri = Pr.RecipeItem(item)
    local r = ri and Pr.Recipe(ri.spell)
    if not r then return nil end
    local need = ri.rank > 0 and ri.rank or Pr.EarliestRank(r)
    local out = { spell = ri.spell, need = need, know = {}, can = {}, later = {}, unread = {} }
    local saved = AmisiaDB and type(AmisiaDB.prof) == "table" and type(AmisiaDB.prof.chars) == "table" and AmisiaDB.prof.chars or {}
    local C = ns.Chars
    for name, a in pairs(ns.AccountChars()) do
        local rank
        for _, p in ipairs(a.profs) do if p.skill == r.skill then rank = p.rank end end
        local row = rank and C and C.Find(name)
        if rank and not (C and (not row or row.hidden)) then
            local s = type(saved[name]) == "table" and saved[name][r.skill]
            local known = type(s) == "table" and type(s.known) == "table" and s.known or nil
            local list = known and known[ri.spell] == true and out.know or rank < need and out.later or known and out.can or out.unread
            list[#list + 1] = { name = name, class = a.class, rank = rank }
        end
    end
    for _, k in ipairs({ "know", "can", "later", "unread" }) do
        table.sort(out[k], function(x, y)
            if x.rank ~= y.rank then return x.rank > y.rank end
            return x.name < y.name
        end)
    end
    return out
end

local function names(list, ranks)
    local parts = {}
    for i, x in ipairs(list) do
        if i > MAX then
            parts[#parts + 1] = "+" .. (#list - MAX)
            break
        end
        parts[i] = ns.ClassColored(x.name, x.class) .. (ranks and (" (%d)"):format(x.rank) or "")
    end
    return table.concat(parts, ", ")
end

-- The lines as { text, color key of the theme }, none when nobody has the profession.
function O.Lines(item)
    local o = O.Of(item)
    local out = {}
    if not o then return out end
    local T = ns.Theme
    local function add(list, color, label, ranks)
        if #list > 0 then out[#out + 1] = color .. label .. "|r " .. names(list, ranks) end
    end
    add(o.know, T.GREEN, L["Kennt schon:"])
    add(o.can, T.LABEL, L["Kann es lernen:"], true)
    add(o.later, T.ORANGE, L["Später, ab %d:"]:format(o.need), true)
    add(o.unread, T.GREY, L["Skill reicht, Rezepte noch nicht gelesen:"])
    return out
end

ns.OnItemTooltip("recipeowners", function(tip, _, id)
    id = tonumber(id)
    if not id or not ns.Get("prof.recipeOwners") or not isRecipe(id) then return false end
    if not ns.DataLoaded("PROFESSIONS") and InCombatLockdown() then return false end
    local lines = O.Lines(id)
    for _, s in ipairs(lines) do tip:AddLine(s, 1, 1, 1, true) end
    return #lines > 0
end)
end)
