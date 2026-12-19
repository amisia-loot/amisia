-- Which own character has an item (F-293, D-219): the bags, bank, mail and worn gear Gear/Chars.lua keeps, as one index
-- item -> owners for the item tooltip, the page Gegenstände and the main window's search.
--
-- The index holds every character but the played one and is built at the first question; it stays until one of them
-- changes (hidden, forgotten, its mail expires), which hardly happens while playing. The played character's own texts are
-- read beside it, each text once (PARSED): a tooltip costs two or three table lookups. Hidden characters count nowhere.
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
-- where an item can be, in the order it is named
local PLACES = { "bags", "bank", "mail", "worn" }
I.PLACE_TEXT = { bags = L["Taschen##Charaktere"], bank = L["Bank##Charaktere"], mail = L["Post##Charaktere"], worn = L["angelegt##Charaktere"] }

---------------------------------------------------------------------------
-- The texts read: "item:count,..." -> { [item] = count }
---------------------------------------------------------------------------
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

-- The items of an entry by place: { bags = { [item] = n }, bank, mail, worn }; mail: the letters not expired.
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
    return { bags = parse(e.bags), bank = parse(e.bank), worn = parse(e.worn), mail = m }
end

---------------------------------------------------------------------------
-- The index
---------------------------------------------------------------------------
-- The owner record of a row for one item: { row, n, bags, bank, mail, worn } (nil: it has none).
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

-- Who has an item: { { row (ns.Chars.All), n, bags, bank, mail, worn } }, the played character first, then the most; and
-- the sum.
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

-- "Bank 40", "Taschen 3, Bank 40": the places of an owner with their counts.
function I.PlacesText(o)
    local parts = {}
    for _, p in ipairs(PLACES) do
        if o[p] then parts[#parts + 1] = I.PLACE_TEXT[p] .. " " .. o[p] end
    end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- The item tooltip
---------------------------------------------------------------------------
-- The owners a tooltip names, nil when it says nothing: switched off, nobody has the item, or only the played character
-- in its bags or on its body (that one knows).
local function tipOwners(item)
    if not ns.Get("chars.tooltip") then return nil end
    local list, sum = I.Owners(item)
    local first = list[1]
    if not first or (#list == 1 and first.row.me and not first.bank and not first.mail) then return nil end
    return list, sum
end

-- Another addon that names the owners in the item tooltip goes first (F-327, user 2026-12-19): Amisia then says nothing.
-- It is told by its lines alone, whichever addon it is: one that names an own character that has the item, with a
-- number. Most write after Amisia, so the first such tooltip shows both; AmisiaDB.chars.tipOther remembers it, also over a
-- login. Once the other says nothing for LIM.tipMisses items in a row (it was switched off), Amisia's lines come back.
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

-- Whether a line (its two sides) counts an item for one of the owners in list: the whole name anywhere (a space or "-"
-- before the surname), or the first name alone at the start, and a number beside it.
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

-- Whether tip belongs to a frame of Amisia: its pages add lines of their own, which are nobody else's.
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

-- Whether Amisia leaves the owners of item (list) to another addon in tip; looks again once every addon has written.
local function leftToOther(tip, item, list)
    if onOwnFrame(tip) then return otherShows() end
    local function look() return ns.ItemTooltipOthers(tip, function(a, b) return countsOwner(list, a, b) end) end
    if look() then heard(item, true) return true end
    ns.ItemTooltipSettled(tip, "characters", function() heard(item, look()) end)
    return otherShows()
end

function I.TipShows(item) return not otherShows() and tipOwners(item) ~= nil end
-- The characters those lines (Amisia's or the other addon's) count for the item, { [name] = true }; nil without lines.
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

---------------------------------------------------------------------------
-- Names
---------------------------------------------------------------------------
local names = {}   -- [item] = { name, low, q, icon }: what the client (or Amisia's saved names) told once
local asked = 0

-- The name, quality and symbol of an item as the client holds them now; nil before it does. ask: the client may load it
-- (LIM.names per look, I.NewLook).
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

function I.Icon(item)
    local api = C_Item and C_Item.GetItemIconByID
    if type(api) ~= "function" then return nil end
    local ok, icon = pcall(api, item)
    return ok and ns.Plain(icon) or nil
end

---------------------------------------------------------------------------
-- The page's list
---------------------------------------------------------------------------
-- The items of the shown characters: opts = { text, place = "bags"/"bank"/"mail"/"worn" or nil (all), char = a name or nil
-- (all) }: { { item, name (nil: not loaded yet), q, n, owners = { { row, n, bags, ... } }, guild = count in the guild bank } },
-- by name; second: how many items still have no name.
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
    -- the guild bank as Amisia counted it last: beside the own ones, never in their sum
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
        if q == "" or (info and info.low:find(q, 1, true)) then
            local e = { item = item, name = info and info.name, low = info and info.low, q = info and info.q, n = 0, owners = {} }
            for _, o in ipairs((I.Owners(item))) do
                local n = opts.place and o[opts.place] or (not opts.place and o.n) or nil
                if n and (not opts.char or o.row.name == opts.char) then
                    e.n = e.n + n
                    e.owners[#e.owners + 1] = o
                end
            end
            -- one place: the most there first (else I.Owners' order)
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
        -- names still missing last
        if (a.low ~= nil) ~= (b.low ~= nil) then return a.low ~= nil end
        if a.low ~= b.low then return a.low < b.low end
        return a.item < b.item
    end)
    return out, unnamed
end

-- "Vulo Lager 40 (Bank), Vulo Vultrox 3 (Taschen)", the guild bank last. place: only what is there counts; whole: nothing
-- of the names' colours is left out (they stay: class colours).
function I.OwnersText(e, place)
    local parts = {}
    for _, o in ipairs(e.owners) do
        local where
        if place then
            where = I.PLACE_TEXT[place]
        else
            local only = {}
            for _, p in ipairs(PLACES) do if o[p] then only[#only + 1] = I.PLACE_TEXT[p] end end
            -- one place: its name is enough
            where = #only == 1 and only[1] or I.PlacesText(o)
        end
        parts[#parts + 1] = ("%s %d (%s)"):format(C.NameText(o.row), place and o[place] or o.n, where)
    end
    if e.guild then parts[#parts + 1] = ns.Theme.GREY .. L["Gildenbank %d"]:format(e.guild) .. "|r" end
    return table.concat(parts, ", ")
end

---------------------------------------------------------------------------
-- The main window's search (UI/Search.lua): the group "Deine Charaktere"
---------------------------------------------------------------------------
-- The characters whose name holds q, then the items one of them has (names the client knows already: the search asks the
-- server for none); at most max.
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
