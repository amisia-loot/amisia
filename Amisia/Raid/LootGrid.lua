-- The loot table (F-417, D-316): every character with the items it was awarded, by slot, from all raids of the guild: the own recordings, what other
-- officers recorded of them and the other groups' raids (Raid/RaidShare.lua). A set token counts for the slot of the piece it buys. Builds only,
-- saves nothing; the page is UI/Pages/LootGrid.lua.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Gear = ns.Gear

local LG = {}
ns.LootGrid = LG

local DAY = 86400
LG.WEEKS4 = 28 * DAY
-- the columns; both rings and both trinkets share one
LG.SLOTS = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET", "FINGER", "TRINKET", "MAINHAND", "OFFHAND", "RANGED", "OTHER" }
LG.SLOT_NAME = { FINGER = L["Finger"], TRINKET = L["Schmuck"], OTHER = L["Sonstiges##Platz"] }
for _, s in ipairs(Gear.SLOTS) do LG.SLOT_NAME[s.key] = LG.SLOT_NAME[s.key] or s.name end
LG.SLOT_NAME.MAINHAND = L["Waffe##Platz"]
local COLUMN = { ["2H"] = "MAINHAND", ["1H"] = "MAINHAND", MH = "MAINHAND", OHW = "OFFHAND", SHIELD = "OFFHAND", HELD = "OFFHAND" }
for _, k in ipairs(LG.SLOTS) do COLUMN[k] = COLUMN[k] or k end

-- The column of an item by its equip location: the client's own table, else the item data (many items only the server describes, D-59).
local function placeOf(item)
    local f = C_Item and C_Item.GetItemInfoInstant
    local loc
    if type(f) == "function" then
        local ok, _, _, _, l = pcall(f, item)
        loc = ok and ns.Plain(l) or nil
    end
    local group = type(loc) == "string" and Gear.GROUP[(loc:gsub("^INVTYPE_", ""))]
    if not group then
        local row = Gear.Item(item)
        group = row and Gear.GROUP[row[1]]
    end
    return group and COLUMN[group] or nil
end

-- The set piece a token stands for: the winner's class first, else any (all pieces of a token share the slot).
local function pieceOf(item, class)
    local TT = ns.TierTokens
    local list = TT and TT.Pieces and TT.Pieces(item)
    if not list then return nil end
    for _, p in ipairs(list) do if p.class == class then return p.id end end
    return list[1] and list[1].id
end

local function levelOf(item)
    local lvl
    local f = C_Item and C_Item.GetDetailedItemLevelInfo
    if type(f) == "function" then
        local ok, v = pcall(f, item)
        lvl = ok and tonumber(ns.Plain(v)) or nil
    end
    if not lvl or lvl <= 0 then lvl = tonumber(ns.Plain((select(4, ns.ItemInfo(item))))) end
    if not lvl or lvl <= 0 then
        local row = Gear.Item(item)
        lvl = row and tonumber(row[7]) or nil
    end
    return lvl and lvl > 0 and lvl or nil
end

-- slot, item level (nil without one: recipes, quest items) and the set piece of a token for a winner of that class.
function LG.Place(item, class)
    local slot, piece = placeOf(item), nil
    if not slot then
        piece = pieceOf(item, class)
        slot = piece and placeOf(piece)
    end
    if not slot then return "OTHER", nil, nil end
    return slot, levelOf(piece or item), piece
end

-- The raids that count: finished or running, of this guild; a raider has only the own recordings.
local function raids()
    local out, officer = {}, ns.IsOfficerView()
    for _, s in ipairs(ns.Sessions()) do
        if type(s) == "table" and not ns.OtherGuildRaid(s) and ns.GuildRaids.Counts(s) then
            out[#out + 1] = { s = s, raid = s }
            local more = officer and ns.GuildRaids.More(s)
            if more then out[#out + 1] = { s = more, raid = s } end
        end
    end
    for _, s in ipairs(officer and ns.GuildRaids.Raids() or {}) do out[#out + 1] = { s = s, raid = s } end
    return out
end

local NOBODY = { unknown = true, unbekannt = true }

-- The table. opts: range ("4w", else all), inst (instance id or nil), class (token or nil), text (name or item), now. Returns { chars, raids = how many,
-- items = how many, zones = { { id, name } }, classes = { [token] = true }, slots = { [slot] = { items, chars } } }; a char is { key, name, class, raids,
-- items = { { item, slot, lvl, piece, kind, src, inst, t } newest first }, by = { [slot] = items, highest level first }, n, avg }.
function LG.Build(opts)
    opts = opts or {}
    local from = opts.range == "4w" and (opts.now or time()) - LG.WEEKS4 or 0
    local res = { chars = {}, raids = 0, items = 0, zones = {}, classes = {}, slots = {} }
    for _, k in ipairs(LG.SLOTS) do res.slots[k] = { items = 0, chars = 0 } end
    local all, known, zones, seen, counted = {}, {}, {}, {}, {}
    local byFirst = {}   -- [lower first name] = its characters: ns.SameName never joins two others
    local function charOf(raw)
        if type(raw) ~= "string" or raw == "" or raw == "-" then return nil end
        if known[raw] ~= nil then return known[raw] or nil end
        local name = ns.FullName(raw)
        local c
        if name and not NOBODY[name:lower()] then
            local first = name:match("^%S+"):lower()
            local list = byFirst[first] or {}
            byFirst[first] = list
            for _, o in ipairs(list) do
                if ns.SameName(o.name, name) then
                    if #name > #o.name then o.name = name end
                    c = o
                    break
                end
            end
            if not c then
                c = { name = name, raids = 0, items = {}, by = {}, n = 0 }
                all[#all + 1], list[#list + 1] = c, c
            end
        end
        known[raw] = c or false
        return c
    end
    for _, r in ipairs(raids()) do
        local s, inst = r.s, tonumber(r.raid.instanceID) or 0
        if inst > 0 and not zones[inst] and s.zone then
            zones[inst] = true
            res.zones[#res.zones + 1] = { id = inst, name = s.zone }
        end
        if (r.raid.start or 0) >= from and (not opts.inst or inst == opts.inst) then
            if not counted[r.raid] then
                counted[r.raid] = {}
                res.raids = res.raids + 1
            end
            for name, m in pairs(type(s.members) == "table" and s.members or {}) do
                local c = charOf(name)
                if c then
                    if type(m) == "table" and type(m.class) == "string" and m.class ~= "" and m.class ~= "UNKNOWN" then c.class = m.class end
                    if not counted[r.raid][c] then
                        counted[r.raid][c] = true
                        c.raids = c.raids + 1
                    end
                end
            end
            for _, a in ipairs(type(s.awards) == "table" and s.awards or {}) do
                if type(a) == "table" and (a.to == nil or a.to == "player") and tonumber(a.item) and not (a.id and seen[a.id]) then
                    local c = charOf(a.name)
                    if c then
                        if a.id then seen[a.id] = true end
                        local kind = s.foreign and a.kind or ns.AwardKind(s, a)
                        c.items[#c.items + 1] = { item = tonumber(a.item), t = tonumber(a.t) or r.raid.start or 0, kind = kind, inst = inst,
                                                  src = s.foreign and (a.src ~= "" and a.src or "?") or ns.AwardSource(s, a) }
                    end
                end
            end
        end
    end
    table.sort(res.zones, function(a, b) return a.name < b.name end)

    local officer, mine = ns.IsOfficerView(), ns.UnitFullName("player")
    local q = (opts.text or ""):lower():match("^%s*(.-)%s*$")
    for _, c in ipairs(all) do
        if c.class then res.classes[c.class] = true end
        local show = (officer or (mine and ns.SameMain(c.name, mine))) and (not opts.class or c.class == opts.class)
        if show and q ~= "" and not c.name:lower():find(q, 1, true) then
            show = false
            for _, e in ipairs(c.items) do
                if tostring(ns.ItemName(e.item) or ""):lower():find(q, 1, true) then
                    e.hit, show = true, true
                end
            end
        end
        if show then
            c.key = c.name:lower()
            local sum, n = 0, 0
            for _, e in ipairs(c.items) do
                e.slot, e.lvl, e.piece = LG.Place(e.item, c.class)
                if not c.by[e.slot] then
                    c.by[e.slot] = {}
                    res.slots[e.slot].chars = res.slots[e.slot].chars + 1
                end
                table.insert(c.by[e.slot], e)
                res.slots[e.slot].items = res.slots[e.slot].items + 1
                if e.lvl then sum, n = sum + e.lvl, n + 1 end
            end
            local function newer(a, b)
                if a.t ~= b.t then return a.t > b.t end
                return a.item < b.item
            end
            table.sort(c.items, newer)
            for _, list in pairs(c.by) do
                table.sort(list, function(a, b)
                    if (a.lvl or 0) ~= (b.lvl or 0) then return (a.lvl or 0) > (b.lvl or 0) end
                    return newer(a, b)
                end)
            end
            c.n, c.avg = #c.items, n > 0 and sum / n or nil
            res.items = res.items + c.n
            res.chars[#res.chars + 1] = c
        end
    end
    return res
end

-- Sorts by "name", "n" (items), "avg" (item level) or a slot (how many there, then the highest level); ties by name.
function LG.Sort(chars, col, desc)
    local function value(c)
        if col == "n" then return c.n end
        if col == "avg" then return c.avg or 0 end
        local list = c.by[col]
        return list and #list * 1000 + (list[1].lvl or 0) or 0
    end
    table.sort(chars, function(a, b)
        if col ~= "name" then
            local x, y = value(a), value(b)
            if x ~= y then
                if desc then return x > y end
                return x < y
            end
        elseif desc and a.name ~= b.name then
            return a.name > b.name
        end
        return a.name < b.name
    end)
    return chars
end

local function csvField(v)
    v = tostring(v == nil and "" or v)
    if v:find('[,;"\r\n]') then v = '"' .. v:gsub('"', '""') .. '"' end
    return v
end

-- The shown characters for a spreadsheet: a line each, the items of a slot as "Name (level)" with " + " between them.
function LG.CSV(chars, className)
    local head = { L["Spieler"], L["Klasse"], L["Raids da"], "Items", L["Ø Itemstufe"] }
    for _, k in ipairs(LG.SLOTS) do head[#head + 1] = LG.SLOT_NAME[k] end
    for i, h in ipairs(head) do head[i] = csvField(h) end
    local lines = { table.concat(head, ",") }
    for _, c in ipairs(chars) do
        local row = { c.name, className(c.class), c.raids, c.n, c.avg and ("%.1f"):format(c.avg) or "" }
        for _, k in ipairs(LG.SLOTS) do
            local parts = {}
            for _, e in ipairs(c.by[k] or {}) do parts[#parts + 1] = ns.ItemName(e.item) .. (e.lvl and (" (%d)"):format(e.lvl) or "") end
            row[#row + 1] = table.concat(parts, " + ")
        end
        for i, v in ipairs(row) do row[i] = csvField(v) end
        lines[#lines + 1] = table.concat(row, ",")
    end
    return table.concat(lines, "\n")
end
end)
