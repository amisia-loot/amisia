-- The abilities of a dungeon or raid boss (F-352, D-256): the spells Data/BossSpellData.lua names per NPC (the most
-- important first, at most five), each with the client's own name, icon and description in its language
-- (C_Spell; the data's icon where the client has none yet). A spell whose data the client has not loaded yet is asked
-- for once (C_Spell.RequestLoadSpellData); its answer (SPELL_DATA_LOAD_RESULT) fires BOSS_SPELLS_LOADED, and the page
-- that shows it fills again.
--
--   ns.BossSpells.Of(npc) -> { { id, icon, name, text, loading } } (empty without data)
--   ns.BossSpells.Has(npc) -> whether the data names spells for it
local ADDON, ns = ...
ns.Load(function()
local BS = {}
ns.BossSpells = BS

local function plain(v) return ns.Plain and ns.Plain(v) or v end
local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, a = pcall(f, ...)
    if ok then return a end
    return nil
end

local parsed, parsedData = {}, nil

-- The data's spells of an NPC: { { id, icon } } or nil.
local function rowOf(npc)
    local d = ns.Data and ns.Data("BOSS_SPELLS")
    if type(d) ~= "table" or type(d.B) ~= "table" then return nil end
    if parsedData ~= d then parsed, parsedData = {}, d end
    npc = tonumber(npc)
    if not npc then return nil end
    local kept = parsed[npc]
    if kept ~= nil then return kept or nil end
    local s = d.B[npc]
    local out = {}
    if type(s) == "string" then
        for id, icon in s:gmatch("(%d+):(%d+)") do out[#out + 1] = { id = tonumber(id), icon = tonumber(icon) } end
    end
    parsed[npc] = #out > 0 and out or false
    return parsed[npc] or nil
end

function BS.Has(npc) return rowOf(npc) ~= nil end

local asked = {}   -- spell -> "asked" until the client answered, then "done" (never asked again)

local function load(id)
    local api = _G.C_Spell
    if type(api) ~= "table" or type(api.RequestLoadSpellData) ~= "function" or asked[id] == "done" then return false end
    if type(api.IsSpellDataCached) == "function" and plain(call(api.IsSpellDataCached, id)) == true then return false end
    if asked[id] == "asked" then return true end
    asked[id] = "asked"
    call(api.RequestLoadSpellData, id)
    return true
end

ns.OnEvent("SPELL_DATA_LOAD_RESULT", function(id)
    id = tonumber(plain(id))
    if id and asked[id] == "asked" then
        asked[id] = "done"
        if ns.Fire then ns.Fire("BOSS_SPELLS_LOADED", id) end
    end
end)

-- The abilities of an NPC with the client's name, icon and text.
function BS.Of(npc)
    local row = rowOf(npc)
    local out = {}
    if not row then return out end
    local api = _G.C_Spell
    for _, e in ipairs(row) do
        local name = plain(call(api and api.GetSpellName, e.id))
        if type(name) ~= "string" or name == "" then name = plain(call(_G.GetSpellInfo, e.id)) end
        local text = plain(call(api and api.GetSpellDescription, e.id))
        local icon = plain(call(api and api.GetSpellTexture, e.id))
        local loading = false
        if type(name) ~= "string" or name == "" or type(text) ~= "string" or text == "" then loading = load(e.id) end
        out[#out + 1] = { id = e.id, icon = icon or (e.icon ~= 0 and e.icon) or 134400,
            name = (type(name) == "string" and name ~= "") and name or ("#" .. e.id),
            text = type(text) == "string" and text or "", loading = loading }
    end
    return out
end
end)
