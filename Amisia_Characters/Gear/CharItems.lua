-- Which own character has an item (F-293, D-219): bags, bank, mail and worn gear from Gear/Chars.lua as an index
-- item -> owners, for the item tooltip, the page Gegenstände and the main window's search.
-- The index holds every character but the played one, is built at the first question and stays until one changes;
-- the played character's texts are read beside it, each once (PARSED). Hidden characters count nowhere.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local C = ns.Chars

local I = {}
ns.CharItems = I

local LIM = {
    tipRows = 6,          -- characters named in a tooltip
    parsed = 400,         -- texts kept in their read form
    names = 150,          -- item names asked of the client per look at the page
    tipMisses = 5,        -- items in a row another addon says nothing about until Amisia's lines come back
}
I.LIM = LIM
local PLACES = { "bags", "bank", "mail", "ah", "worn" }
I.PLACE_TEXT = { bags = L["Taschen##Charaktere"], bank = L["Bank##Charaktere"], mail = L["Post##Charaktere"], ah = L["Auktionshaus##Charaktere"], worn = L["angelegt##Charaktere"] }

local PARSED, parsedN = {}, 0
local EMPTY = {}
local function parse(text)
    if type(text) ~= "string" or text == "" then return EMPTY end
    local t = PARSED[text]
    if t then return t end
    t = {}
    for item, n in text:gmatch("(%d+):(%d+)") do
        item = tonumber(item)
        t[item] = (t[item] or 0) + tonumber(n)
    end
    if parsedN >= LIM.parsed then PARSED, parsedN = {}, 0 end
    PARSED[text], parsedN = t, parsedN + 1
    return t
end

local function places(e)
    local mail = C.Mail(e)
    local m = EMPTY
    if #mail == 1 then
        m = parse(mail[1][3])
    elseif #mail > 1 then
        m = {}
        for _, x in ipairs(mail) do
            for item, n in pairs(parse(x[3])) do m[item] = (m[item] or 0) + n end
        end
    end
    local a = EMPTY
    for _, x in ipairs((C.Auctions(e))) do
        a = a == EMPTY and {} or a
        a[x[2]] = (a[x[2]] or 0) + x[3]
    end
    return { bags = parse(e.bags), bank = parse(e.bank), worn = parse(e.worn), mail = m, ah = a }
end

-- The index
-- Owner record of a row for one item: { row, n, bags, bank, mail, ah, worn } (nil: none).
local function owner(row, at, item)
    local o
    for _, p in ipairs(PLACES) do
        local n = at[p][item]
        if n then
            o = o or { row = row, n = 0 }
            o[p] = n
            o.n = o.n + n
        end
    end
    return o
end

local index, indexKey, indexDb, indexTill
local function others()
    local rev = C.Rev()
    local key = rev .. ":" .. tostring(C.Me())
    if index and indexKey == key and indexDb == AmisiaDB and (not indexTill or indexTill > time()) then return index end
    index, indexKey, indexDb, indexTill = {}, key, AmisiaDB, nil
    for _, r in ipairs(C.All()) do
        if r.e and not r.me then
            local at, seen = places(r.e), {}
            for _, m in ipairs(C.Mail(r.e)) do indexTill = math.min(indexTill or m[1], m[1]) end
            for _, a in ipairs((C.Auctions(r.e))) do indexTill = math.min(indexTill or a[1], a[1]) end
            for _, p in ipairs(PLACES) do
                for item in pairs(at[p]) do
                    if not seen[item] then
                        seen[item] = true
                        index[item] = index[item] or {}
                        index[item][#index[item] + 1] = owner(r, at, item)
                    end
                end
            end
        end
    end
    I.builds = (I.builds or 0) + 1   -- for the tests
    return index
end

local mine, mineKey, mineDb
local function own()
    local rev, ownRev = C.Rev()
    local key = rev .. ":" .. ownRev .. ":" .. math.floor(time() / 60)
    if mine and mineKey == key and mineDb == AmisiaDB then return mine end
    mine, mineKey, mineDb = {}, key, AmisiaDB
    for _, r in ipairs(C.All()) do
        if r.me and r.e then mine = { row = r, at = places(r.e) } end
    end
    return mine
end

local function bySize(a, b)
    if a.row.me ~= b.row.me then return a.row.me end
    if a.n ~= b.n then return a.n > b.n end
    return a.row.name < b.row.name
end

-- Who has an item: { { row (ns.Chars.All), n, bags, bank, mail, worn } }, the played character first, then the most; and the sum.
function I.Owners(item)
    item = tonumber(item)
    local out, sum = {}, 0
    if not item then return out, 0 end
    local m = own()
    local o = m.row and owner(m.row, m.at, item)
    if o then out[1] = o end
    for _, x in ipairs(others()[item] or EMPTY) do out[#out + 1] = x end
    for _, x in ipairs(out) do sum = sum + x.n end
    if #out > 1 then table.sort(out, bySize) end
    return out, sum
end

function I.PlacesText(o)
    local parts = {}
    for _, p in ipairs(PLACES) do
        if o[p] then parts[#parts + 1] = I.PLACE_TEXT[p] .. " " .. o[p] end
    end
    return table.concat(parts, ", ")
end

-- The item tooltip
-- Owners a tooltip names, nil when it says nothing: switched off, nobody has it, or only the played character does.
local function tipOwners(item)
    if not ns.Get("chars.tooltip") then return nil end
    local list, sum = I.Owners(item)
    local first = list[1]
    if not first or (#list == 1 and first.row.me and not first.bank and not first.mail and not first.ah) then return nil end
    return list, sum
end

-- Another addon that names the owners in the tooltip goes first (F-327): Amisia then says nothing. It is told by its
-- lines alone: one that names an own character with a number. AmisiaDB.chars.tipOther remembers it over a login; after
-- LIM.tipMisses items in a row without such lines Amisia's lines come back.
local missed, missedN = {}, 0
local function otherShows()
    local d = AmisiaDB and AmisiaDB.chars
    return type(d) == "table" and d.tipOther == true
end
I.OtherShows = otherShows

local function plainText(s)
    s = s:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h", ""):gsub("|h", "")
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", ""):lower())
end

-- Whether a line counts an item for one of the owners: the whole name anywhere, or the first name at the start, and a number beside it.
local function countsOwner(list, left, right)
    local line = plainText(left):match("^%s*(.-)%s*$") .. " " .. plainText(right)
    if not line:find("%d") then return false end
    for _, o in ipairs(list) do
        local name = o.row.name:lower()
        local first = name:match("^(%S+)")
        local from, to = line:find(name, 1, true)
        if not from then from, to = line:find((name:gsub(" ", "-")), 1, true) end
        if not from and line:sub(1, #first) == first and not line:sub(#first + 1, #first + 1):find("[%a\128-\255]") then
            from, to = 1, #first
        end
        if from and (line:sub(1, from - 1) .. " " .. line:sub(to + 1)):find("%d") then return true end
    end
    return false
end

-- Whether tip belongs to a frame of Amisia (its pages add lines of their own).
local function onOwnFrame(tip)
    local ok, f = pcall(function() return tip.GetOwner and tip:GetOwner() end)
    f = ok and f or nil
    for _ = 1, 15 do
        if type(f) ~= "table" or type(f.GetParent) ~= "function" then return false end
        local okN, name = pcall(f.GetName, f)
        if okN and type(name) == "string" and name:find("^Amisia") then return true end
        local okP, parent = pcall(f.GetParent, f)
        f = okP and parent or nil
    end
    return false
end

local function heard(item, other)
    local d = AmisiaDB and AmisiaDB.chars
    if type(d) ~= "table" then return end
    if other then
        d.tipOther, missed, missedN = true, {}, 0
    elseif d.tipOther and not missed[item] and not InCombatLockdown() then
        missed[item], missedN = true, missedN + 1
        if missedN >= LIM.tipMisses then d.tipOther, missed, missedN = nil, {}, 0 end
    end
end

-- Whether Amisia leaves the owners of item to another addon in tip; looks again once every addon has written.
local function leftToOther(tip, item, list)
    if onOwnFrame(tip) then return otherShows() end
    local function look() return ns.ItemTooltipOthers(tip, function(a, b) return countsOwner(list, a, b) end) end
    if look() then heard(item, true) return true end
    ns.ItemTooltipSettled(tip, "characters", function() heard(item, look()) end)
    return otherShows()
end

function I.TipShows(item) return not otherShows() and tipOwners(item) ~= nil end
function I.TipNames(item)
    local list = tipOwners(item)
    if not list then return nil end
    local out = {}
    for _, o in ipairs(list) do out[o.row.name] = true end
    return out
end

ns.OnItemTooltip("characters", function(tip, _, id)
    local list, sum = tipOwners(id)
    if not list or leftToOther(tip, id, list) then return false end
    local g = ns.Theme.CHARS.TIP
    tip:AddLine(L["Deine Charaktere: %d"]:format(sum), g[1], g[2], g[3])
    for i, o in ipairs(list) do
        if i > LIM.tipRows then
            local n = #list - LIM.tipRows
            tip:AddLine("  " .. (n == 1 and L["und 1 weiterer"] or L["und %d weitere"]:format(n)), g[1], g[2], g[3])
            break
        end
        tip:AddDoubleLine("  " .. C.NameText(o.row), ("%d (%s)"):format(o.n, I.PlacesText(o)), 1, 1, 1, g[1], g[2], g[3])
    end
    return true
end)

-- Names
local names = {}   -- [item] = { name, low, q, icon }: what the client (or Amisia's saved names) told once
local asked = 0

local function nameOf(item, ask)
    local e = names[item]
    if e then return e end
    local cached = C_Item and C_Item.IsItemDataCachedByID
    local known = type(cached) ~= "function" or ns.Plain(cached(item)) == true
    local name, q, _
    if known or (ask and asked < LIM.names) then
        if not known then asked = asked + 1 end
        name, _, q = ns.ItemInfo(item)
        name = ns.Plain(name)
    end
    if type(name) ~= "string" or name == "" then
        local saved = AmisiaDB and type(AmisiaDB.itemNames) == "table" and AmisiaDB.itemNames[item]
        name, q = type(saved) == "table" and saved.n or nil, type(saved) == "table" and tonumber(saved.q) or nil
        if type(name) ~= "string" or name == "" or name == ("Item " .. item) then return nil end
    end
    e = { name = name, low = ns.SearchIndex.Norm(name), q = tonumber(ns.Plain(q)) }
    names[item] = e
    return e
end
I.NameOf = nameOf
function I.NewLook() asked = 0 end
function I._forgetNames() names = {} end   -- for the tests

function I.Icon(item)
    local api = C_Item and C_Item.GetItemIconByID
    if type(api) ~= "function" then return nil end
    local ok, icon = pcall(api, item)
    return ok and ns.Plain(icon) or nil
end

-- The items of one place of a character's entry: { { item, n } }, the best quality first, then by name; second: items still without a name.
function I.PlaceItems(e, place)
    local out, unnamed = {}, 0
    for item, n in pairs(type(e) == "table" and parse(e[place]) or EMPTY) do
        local info = nameOf(item, true)
        if not info then unnamed = unnamed + 1 end
        out[#out + 1] = { item = item, n = n, q = info and info.q or 1, low = info and info.low or "\255" }
    end
    table.sort(out, function(a, b)
        if a.q ~= b.q then return a.q > b.q end
        if a.low ~= b.low then return a.low < b.low end
        return a.item < b.item
    end)
    return out, unnamed
end

-- Where an item is worn, without "INVTYPE_" ("CHEST", "FINGER", "2HWEAPON"): the client's word, else the gear data's; nil when neither knows.
local function equipLoc(item)
    local f = C_Item and C_Item.GetItemInfoInstant
    local ok, _, _, _, loc = false, nil, nil, nil, nil
    if type(f) == "function" then ok, _, _, _, loc = pcall(f, item) end
    loc = ok and ns.Plain(loc) or nil
    if type(loc) == "string" and loc ~= "" then return (loc:gsub("^INVTYPE_", "")) end
    local row = ns.Gear and ns.Gear.Item and ns.Gear.Item(item)
    return row and type(row[1]) == "string" and row[1] or nil
end

-- The places an item can be worn at, for the page's filter: groups of ns.Gear.GROUP.
local SLOT = { ["2H"] = "WEAPON", ["1H"] = "WEAPON", MH = "WEAPON", OHW = "WEAPON", SHIELD = "OFFHAND", HELD = "OFFHAND" }
function I.SlotOf(item)
    local f = C_Item and C_Item.GetItemInfoInstant
    if type(f) ~= "function" then return nil end
    local ok, _, _, _, loc = pcall(f, item)
    loc = ok and ns.Plain(loc) or nil
    local group = type(loc) == "string" and ns.Gear.GROUP[(loc:gsub("^INVTYPE_", ""))] or nil
    return SLOT[group] or group
end

-- An item's kind, for the groups of the page's icons (F-414): the client's class number, its subclass number and its own word for
-- the class ("Handwerkswaren"); 99 and "Sonstiges" where the client does not know the item. I.KIND_ORDER: the classes in the
-- order of the groups (weapons, armour, consumables, trade goods, reagents, recipes, quest items, bags, the rest by number).
I.KIND_ORDER = { [2] = 1, [4] = 2, [0] = 3, [7] = 4, [5] = 5, [9] = 6, [12] = 7, [1] = 8, [11] = 9, [6] = 10, [13] = 11, [15] = 12 }
function I.KindOf(item)
    local f = C_Item and C_Item.GetItemInfoInstant
    if type(f) == "function" then
        local ok, _, kind, _, _, _, class, sub = pcall(f, item)
        class, kind = ok and tonumber(ns.Plain(class)) or nil, ok and ns.Plain(kind) or nil
        if class then
            return class, ok and tonumber(ns.Plain(sub)) or 0, type(kind) == "string" and kind ~= "" and kind or L["Sonstiges##Charaktere"]
        end
    end
    return 99, 0, L["Sonstiges##Charaktere"]
end

-- The worn gear by slot (F-410): the slots in the order of the character window, and which of them an item of an equip location
-- takes (the first free one: the second ring, the weapon in the off hand).
I.WORN_SLOTS = { "HEAD", "NECK", "SHOULDER", "SHIRT", "CHEST", "WAIST", "LEGS", "FEET", "WRIST", "HANDS", "FINGER1", "FINGER2",
    "TRINKET1", "TRINKET2", "BACK", "MAINHAND", "OFFHAND", "RANGED", "TABARD" }
local WORN_AT = { HEAD = { "HEAD" }, NECK = { "NECK" }, SHOULDER = { "SHOULDER" }, BODY = { "SHIRT" }, CHEST = { "CHEST" }, ROBE = { "CHEST" },
    WAIST = { "WAIST" }, LEGS = { "LEGS" }, FEET = { "FEET" }, WRIST = { "WRIST" }, HAND = { "HANDS" }, FINGER = { "FINGER1", "FINGER2" },
    TRINKET = { "TRINKET1", "TRINKET2" }, CLOAK = { "BACK" }, WEAPON = { "MAINHAND", "OFFHAND" }, ["2HWEAPON"] = { "MAINHAND" },
    WEAPONMAINHAND = { "MAINHAND" }, WEAPONOFFHAND = { "OFFHAND" }, SHIELD = { "OFFHAND" }, HOLDABLE = { "OFFHAND" },
    RANGED = { "RANGED" }, RANGEDRIGHT = { "RANGED" }, THROWN = { "RANGED" }, RELIC = { "RANGED" }, TABARD = { "TABARD" } }
local WORN, wornN = {}, 0
-- What a character's entry wears: { [slot of I.WORN_SLOTS] = item }. The saved text names the items in the order of the character
-- window without their slots (Gear/Chars.lua), so each goes where its kind is worn; one the client does not know yet is left out
-- and asked again next time.
function I.WornBySlot(e)
    local text = type(e) == "table" and e.worn or nil
    if type(text) ~= "string" or text == "" then return EMPTY end
    if WORN[text] then return WORN[text] end
    local out, whole = {}, true
    for item, n in text:gmatch("(%d+):(%d+)") do
        item = tonumber(item)
        local at = WORN_AT[equipLoc(item) or ""]
        if not at then whole = false end
        for _ = 1, math.min(tonumber(n), 2) do
            for _, key in ipairs(at or EMPTY) do
                if not out[key] then
                    out[key] = item
                    break
                end
            end
        end
    end
    if whole then
        if wornN >= LIM.parsed then WORN, wornN = {}, 0 end
        WORN[text], wornN = out, wornN + 1
    end
    return out
end

-- An item's level: the client's, else the gear data's; nil when neither knows it.
function I.ItemLevel(item)
    local lvl
    local f = C_Item and C_Item.GetDetailedItemLevelInfo
    if type(f) == "function" then
        local ok, v = pcall(f, item)
        lvl = ok and tonumber(ns.Plain(v)) or nil
    end
    if not (lvl and lvl > 0) then
        local g = C_Item and C_Item.GetItemInfo
        if type(g) == "function" then
            local ok, _, _, _, v = pcall(g, item)
            lvl = ok and tonumber(ns.Plain(v)) or nil
        end
    end
    if not (lvl and lvl > 0) then
        local row = ns.Gear and ns.Gear.Item and ns.Gear.Item(item)
        lvl = row and tonumber(row[7]) or nil
    end
    return lvl and lvl > 0 and lvl or nil
end

-- The page's list
-- Items of the shown characters: opts = { text, place = "bags"/"bank"/"mail"/"ah"/"worn" or nil, char = a name or nil,
-- quality = the lowest one or "grey", slot = I.SlotOf or nil }:
-- { { item, name (nil: not loaded), q, n, owners, guild = count in the guild bank } } by name; second: items still without a name.
function I.List(opts)
    local q = ns.SearchIndex.Norm(tostring(opts.text or ""):match("^%s*(.-)%s*$") or "")
    if #q < ns.Theme.MAIN.SEARCH_MIN then q = "" end
    local seen, order = {}, {}
    local function add(item)
        if not seen[item] then
            seen[item] = true
            order[#order + 1] = item
        end
    end
    local m = own()
    for _, p in ipairs(m.row and PLACES or EMPTY) do
        for item in pairs(m.at[p]) do add(item) end
    end
    for item in pairs(others()) do add(item) end
    local guild = EMPTY
    if not opts.char and (not opts.place or opts.place == "bank") then
        local bank = ns.BankShown()
        guild = bank and type(bank.counts) == "table" and bank.counts or EMPTY
        for item, n in pairs(guild) do if type(item) == "number" and (tonumber(n) or 0) > 0 then add(item) end end
    end
    I.NewLook()
    local out, unnamed = {}, 0
    for _, item in ipairs(order) do
        local info = nameOf(item, true)
        if not info then unnamed = unnamed + 1 end
        local fits = q == "" or (info and info.low:find(q, 1, true))
        if fits and opts.quality then
            local has = info and info.q
            fits = has and (opts.quality == "grey" and has == 0 or opts.quality ~= "grey" and has >= opts.quality)
        end
        if fits and opts.slot then fits = I.SlotOf(item) == opts.slot end
        if fits then
            local e = { item = item, name = info and info.name, low = info and info.low, q = info and info.q, n = 0, owners = {} }
            for _, o in ipairs((I.Owners(item))) do
                local n = opts.place and o[opts.place] or (not opts.place and o.n) or nil
                if n and (not opts.char or o.row.name == opts.char) then
                    e.n = e.n + n
                    e.owners[#e.owners + 1] = o
                end
            end
            if opts.place and #e.owners > 1 then
                table.sort(e.owners, function(a, b)
                    if a[opts.place] ~= b[opts.place] then return a[opts.place] > b[opts.place] end
                    return a.row.name < b.row.name
                end)
            end
            local g = tonumber(guild[item]) or 0
            e.guild = g > 0 and g or nil
            if #e.owners > 0 or e.guild then out[#out + 1] = e end
        end
    end
    table.sort(out, function(a, b)
        if (a.low ~= nil) ~= (b.low ~= nil) then return a.low ~= nil end
        if a.low ~= b.low then return a.low < b.low end
        return a.item < b.item
    end)
    return out, unnamed
end

-- "Vulo Lager 40, Vulo Vultrox 3", the guild bank last; where it lies stands in the tooltip. place: only what is there counts.
function I.OwnersText(e, place)
    local parts = {}
    for _, o in ipairs(e.owners) do
        parts[#parts + 1] = ("%s %d"):format(C.NameText(o.row), place and o[place] or o.n)
    end
    if e.guild then parts[#parts + 1] = ns.Theme.GREY .. L["Gildenbank %d"]:format(e.guild) .. "|r" end
    return table.concat(parts, ", ")
end

-- The main window's search (UI/Search.lua): the group "Deine Charaktere"
-- Characters whose name holds q, then the items one of them has (names the client knows already); at most max.
function I.SearchHits(q, max)
    local out = {}
    for _, r in ipairs(C.All()) do
        if #out < max and ns.SearchIndex.Norm(r.name):find(q, 1, true) then
            out[#out + 1] = { text = r.name, label = C.NameText(r), tip = L["Dein Charakter. Öffnet seine Einzelheiten."],
                run = function() ns.ShowCharacter(r.name) end }
        end
    end
    local items, seen = {}, {}
    local function look(item)
        if seen[item] then return end
        seen[item] = true
        local info = nameOf(item)
        if info and info.low:find(q, 1, true) then items[#items + 1] = { item = item, info = info } end
    end
    local m = own()
    for _, p in ipairs(m.row and PLACES or EMPTY) do
        for item in pairs(m.at[p]) do look(item) end
    end
    for item in pairs(others()) do look(item) end
    table.sort(items, function(a, b)
        if a.info.low ~= b.info.low then return a.info.low < b.info.low end
        return a.item < b.item
    end)
    for _, x in ipairs(items) do
        if #out >= max then break end
        local _, n = I.Owners(x.item)
        local hex = ns.Theme.QUALITY_HEX[x.info.q or 1] or "ffffffff"
        out[#out + 1] = { text = x.info.name, label = ("|c%s%s|r %s%d|r"):format(hex, x.info.name, ns.Theme.GREY, n), item = x.item,
            run = function() ns.ShowCharItems(x.info.name) end }
    end
    return out
end
end)
