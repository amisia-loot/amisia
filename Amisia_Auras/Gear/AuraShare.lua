-- Own auras as a text to copy (F-396, D-304): one aura, one group or all of them, packed by the client (CBOR, Deflate, Base64). Only data ever:
-- a pasted text is untrusted, so of it only what A.Add and A.AddGroup check field by field gets in, at most as many as there is room for.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local A = ns.Auras

local HEAD = "AMISIA-AURAS1:"
local MAX_TEXT = 60000

-- An aura without what is only this character's.
local function plain(a, group)
    local out = {}
    for k, v in pairs(a) do out[k] = v end
    out.id, out.owner, out.who, out.off = nil, nil, nil, nil
    -- without the word a new debuff would count only one's own again
    if a.kind == "debuff" then out.mine = a.mine or false end
    out.group = group
    return out
end

-- The text of what = "aura" or "group" with its id, or "all". nil and why not.
function A.Export(what, id)
    local data = { v = 1, a = {}, g = {} }
    local at = {}
    local function group(g)
        data.g[#data.g + 1] = { name = g.name, way = g.way, gap = g.gap, x = g.x, y = g.y, wrap = g.wrap, scale = g.scale, fade = g.fade, anchor = g.anchor, anchorTo = g.anchorTo }
        at[g.id] = #data.g
    end
    if what == "aura" then
        local a = A.Get(id)
        if a then data.a[1] = plain(a) end
    else
        for _, g in ipairs(A.Groups()) do if what == "all" or g.id == id then group(g) end end
        for _, a in ipairs(A.List()) do
            if a.group and at[a.group] or what == "all" and not a.group then data.a[#data.a + 1] = plain(a, a.group and at[a.group]) end
        end
    end
    if #data.a == 0 then return nil, L["Hier gibt es nichts zu teilen."] end
    local text, why = ns.CommPack(data)
    if not text then return nil, why end
    return HEAD .. text
end

-- Makes auras of a pasted text, those without a group in a new one. Returns how many and the first group's id, or nil and why not.
function A.Import(text)
    text = tostring(text or ""):gsub("%s+", "")
    if text:sub(1, #HEAD) ~= HEAD then return nil, L["Das ist kein Text von Auras."] end
    local data = #text <= MAX_TEXT and ns.CommUnpack(text:sub(#HEAD + 1)) or nil
    if type(data) ~= "table" or data.v ~= 1 or type(data.a) ~= "table" then return nil, L["Der Text ist unvollständig oder beschädigt. Kopiere ihn noch einmal ganz."] end
    local groups, n, first, why = {}, 0, nil, nil
    local function groupOf(i)
        i = ns.Int(i, 1, 100) and i or 0
        if groups[i] == nil then
            local g = type(data.g) == "table" and data.g[i]
            if type(g) ~= "table" then g = {} end
            local made
            made, why = A.AddGroup(ns.CleanNote(g.name, A.LIM.name) or L["Eingefügt"], { way = g.way, gap = g.gap, x = g.x, y = g.y, wrap = g.wrap, scale = g.scale, fade = g.fade,
                anchor = g.anchor, anchorTo = g.anchorTo })
            groups[i] = made and made.id or false
            first = first or groups[i] or nil
        end
        return groups[i] or nil
    end
    A.Batch(function() for i = 1, math.min(#data.a, A.LIM.max) do
        local a = data.a[i]
        if type(a) == "table" and #A.List() < A.LIM.max then
            local more = {}
            for k, v in pairs(a) do if type(k) == "string" then more[k] = v end end
            more.id, more.who, more.owner, more.off, more.group = nil, "me", (A.Me()), nil, nil
            local made = A.Add(a.kind, a.spell, more)
            if made then
                n = n + 1
                A.Set(made.id, "group", groupOf(a.group))
            end
        end
    end end)
    if n == 0 then return nil, why or L["In dem Text ist keine Aura, die hier geht."] end
    return n, first
end
end)
