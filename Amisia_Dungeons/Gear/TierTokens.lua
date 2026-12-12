-- The raids' set tokens (F-295, D-221): which set pieces "Verderbter Helm der Schildwache" stands for, for which class
-- and spec, from the generated Data/TierTokens.lua. The boss's loot (Gear/Dungeons.lua, UI/Pages/Dungeons.lua) lists them
-- under the token.
local ADDON, ns = ...
ns.Load(function()
local TT = {}
ns.TierTokens = TT

local read, readOf = {}, nil

-- The pieces of a token: { { id, class, specs = { [spec key] = true } (nil: every spec of the class), list = { spec keys } } },
-- nil for any other item.
function TT.Pieces(token)
    if not token or not ns.HasData("TIER_TOKENS") then return nil end
    local data = ns.Data("TIER_TOKENS")
    if readOf ~= data then read, readOf = {}, data end
    local text = data[token]
    if type(text) ~= "string" then return nil end
    local out = read[token]
    if out then return out end
    out = {}
    for class, specs, id in text:gmatch("(%u+):([%w%+%-]+):(%d+)") do
        local p = { id = tonumber(id), class = class, list = {} }
        for key in specs:gmatch("%w+") do
            p.specs = p.specs or {}
            p.specs[key] = true
            p.list[#p.list + 1] = key
        end
        out[#out + 1] = p
    end
    read[token] = out
    return out
end

-- Whether a piece is made for a class and spec (spec nil or "": any of the class).
function TT.For(p, class, spec)
    return p.class == class and (p.specs == nil or spec == nil or spec == "" or p.specs[spec] == true)
end

-- The piece of a token for a class and spec; nil for another item or a token of other classes.
function TT.Piece(token, class, spec)
    for _, p in ipairs(TT.Pieces(token) or {}) do
        if TT.For(p, class, spec) then return p end
    end
    return nil
end

-- The specs a piece is made for, as the gear pages name them: "Schatten", "Disziplin, Heilig"; "" for every spec.
function TT.SpecText(p)
    local names = {}
    for _, key in ipairs(p.list) do
        for _, sp in ipairs(ns.Gear.Specs(p.class)) do
            if sp.key == key then names[#names + 1] = ns.L[sp.name] end
        end
    end
    return table.concat(names, ", ")
end
end)
