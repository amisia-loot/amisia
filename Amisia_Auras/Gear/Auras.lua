-- The own auras (F-393, D-300, docs/specs/2026-12-28-modul-auras.md): the list of icons and bars the player made, checked on
-- loading and on every change, and the spells to choose from. Gear/AuraShow.lua draws them, UI/Pages/Auras.lua edits them.
-- Nothing here reads an aura in a fight; what the client says goes through ns.Plain. Nothing comes from or goes to other players.
-- AmisiaDB.auras = { v = 1, next = the next id, list = { a, ... } }, a = { id, kind = "buff"/"debuff"/"cd", spell, unit = "player"/"pet"/"target",
--   show = "on"/"off"/"always" (cd: ready, running, always), mine, look = "icon"/"bar", size, width, x, y = from the screen's centre,
--   fight = "always"/"in"/"out", who = "me"/"class"/"all", owner = the full name or class token, off, st = the looks that differ from A.STYLE }.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local A = {}
ns.Auras = A

local LIM = { max = 60, size = { 16, 128 }, width = { 60, 400 }, place = 3000, found = 100, active = 40 }
A.LIM = LIM

local KINDS = { buff = true, debuff = true, cd = true }
local CHOICES = {
    show = { on = true, off = true, always = true },
    look = { icon = true, bar = true },
    fight = { always = true, ["in"] = true, out = true },
    who = { me = true, class = true, all = true },
}
-- The looks: key -> { its usual value, the allowed ones: a set, { lowest, highest }, "bool" or "color" (six hex digits; false: the kind's own) }.
-- Only what differs is saved, so a plain aura stays small.
A.STYLE = {
    alpha = { 100, { 10, 100 } }, faint = { 35, { 5, 90 } }, zoom = { 7, { 0, 40 } }, swipe = { true, "bool" },
    border = { 0, { 0, 8 } }, borderColor = { "000000", "color" },
    glow = { "none", { none = true, still = true, pulse = true }, set = true }, glowColor = { "ffd24a", "color" },
    barTex = { "classic", { classic = true, flat = true, smooth = true, relief = true }, set = true }, barColor = { false, "color" },
    barBack = { 50, { 0, 100 } }, barIcon = { "left", { left = true, right = true, none = true }, set = true }, barTurn = { false, "bool" },
    time = { true, "bool" }, timeAt = { "center", { center = true, top = true, bottom = true, above = true, below = true }, set = true },
    count = { true, "bool" }, name = { true, "bool" },
    font = { "friz", { friz = true, arial = true, skurri = true, morpheus = true }, set = true }, text = { 100, { 50, 250 } },
    outline = { "thin", { none = true, thin = true, thick = true }, set = true }, shadow = { "none", { none = true, soft = true, strong = true }, set = true },
    textColor = { "ffffff", "color" },
}
local UNITS = { buff = { player = true, pet = true, target = true }, debuff = { target = true }, cd = { player = true } }

-- What a client function answers, plain, or nil (no function, an error, a secret value).
local function ask(space, key, ...)
    local fn = space and space[key]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok then return nil end
    return ns.Plain(v)
end

function A.Me()
    local ok, _, token = pcall(UnitClass, "player")
    return ns.UnitFullName("player"), ok and ns.Plain(token) or nil
end

local function clamp(v, lo, hi, default)
    v = tonumber(v)
    if not v or v ~= v then return default end
    return math.max(lo, math.min(hi, math.floor(v + 0.5)))
end

-- The looks st without unknown, wrong and usual ones; nil when nothing is left.
local function cleanStyle(st)
    if type(st) ~= "table" then return nil end
    local out
    for key, d in pairs(A.STYLE) do
        local v, ok = st[key], nil
        if v ~= nil then
            if d.set then ok = d[2][v] and v or nil
            elseif d[2] == "bool" then if type(v) == "boolean" then ok = v end
            elseif d[2] == "color" then ok = type(v) == "string" and v:lower():match("^%x%x%x%x%x%x$") or nil
            else ok = clamp(v, d[2][1], d[2][2], nil) end
            if ok ~= nil and ok ~= d[1] then
                out = out or {}
                out[key] = ok
            end
        end
    end
    return out
end

-- a with every field allowed and in its bounds, or nil when it names no spell or kind.
local function clean(a)
    if type(a) ~= "table" or not KINDS[a.kind] or not ns.Int(a.spell, 1, 2 ^ 31) then return nil end
    local out = { id = a.id, kind = a.kind, spell = a.spell }
    out.unit = UNITS[a.kind][a.unit] and a.unit or (a.kind == "debuff" and "target" or "player")
    for key, allowed in pairs(CHOICES) do out[key] = allowed[a[key]] and a[key] or nil end
    out.show = out.show or "on"
    out.look = out.look or "icon"
    out.fight = out.fight or "always"
    out.who = out.who or "me"
    if out.who ~= "all" then
        if type(a.owner) == "string" and a.owner ~= "" and #a.owner <= 64 then out.owner = a.owner else return nil end
    end
    out.mine = a.kind ~= "cd" and a.mine == true or nil
    out.off = a.off == true or nil
    out.size = clamp(a.size, LIM.size[1], LIM.size[2], out.look == "bar" and 22 or 40)
    out.width = clamp(a.width, LIM.width[1], LIM.width[2], 160)
    out.st = cleanStyle(a.st)
    out.x = clamp(a.x, -LIM.place, LIM.place, 0)
    out.y = clamp(a.y, -LIM.place, LIM.place, 0)
    return out
end

-- The saved list, checked once per login (what is broken goes, the rest stays).
local function check()
    if type(AmisiaDB) ~= "table" then return end
    local d = AmisiaDB.auras
    if d == nil then return end
    if type(d) ~= "table" then AmisiaDB.auras = nil return end
    local list, top, seen = {}, 0, {}
    for _, a in ipairs(type(d.list) == "table" and d.list or {}) do
        local c = #list < LIM.max and clean(a) or nil
        if c and ns.Int(c.id, 1, 1e9) and not seen[c.id] then
            seen[c.id] = true
            list[#list + 1] = c
            top = math.max(top, c.id)
        end
    end
    AmisiaDB.auras = { v = 1, next = math.max(top + 1, ns.Int(d.next, 1, 1e9) and d.next or 1), list = list }
end
ns.OnEvent("ADDON_LOADED", function(name) if name == ns.ADDON then check() end end)

function A.List()
    local d = type(AmisiaDB) == "table" and AmisiaDB.auras
    return type(d) == "table" and type(d.list) == "table" and d.list or {}
end

function A.Get(id)
    for i, a in ipairs(A.List()) do
        if a.id == id then return a, i end
    end
    return nil
end

-- Whether an aura belongs to the played character.
function A.Mine(a)
    if a.who == "all" then return true end
    local name, class = A.Me()
    if a.who == "class" then return a.owner == class end
    return a.owner == name or name ~= nil and ns.SameName(a.owner, name)
end

local function changed(id) ns.Fire("AURAS_CHANGED", id) end

-- A new aura of kind on spell; more: further fields. Returns it, or nil and why not.
function A.Add(kind, spell, more)
    if type(AmisiaDB) ~= "table" then return nil end
    if #A.List() >= LIM.max then return nil, L["Mehr als %d Auren gehen nicht. Lösche erst eine."]:format(LIM.max) end
    local d = AmisiaDB.auras
    if type(d) ~= "table" then
        d = { v = 1, next = 1, list = {} }
        AmisiaDB.auras = d
    end
    local a = { kind = kind, spell = spell, who = "me", owner = (A.Me()) }
    -- a debuff on an enemy: mostly the own one is meant
    if kind == "debuff" then a.mine = true end
    for k, v in pairs(more or {}) do a[k] = v end
    a.id = d.next
    a = clean(a)
    if not a then return nil, L["Diesen Zauber kennt das Spiel nicht."] end
    d.next = d.next + 1
    d.list[#d.list + 1] = a
    changed(a.id)
    return a
end

-- One look of an aura (A.STYLE), the usual value when it has no own.
function A.Look(a, key)
    local v = a.st and a.st[key]
    if v == nil then return A.STYLE[key][1] end
    return v
end

local function sameStyle(a, b)
    for key in pairs(A.STYLE) do
        if (a and a[key]) ~= (b and b[key]) then return false end
    end
    return true
end

-- Changes one field; an unknown value leaves the aura as it is. Returns whether it changed.
function A.Set(id, key, value)
    local a, i = A.Get(id)
    if not a then return false end
    local n = {}
    for k, v in pairs(a) do n[k] = v end
    n[key] = value
    if key == "who" then
        local name, class = A.Me()
        n.owner = value == "class" and class or value == "me" and name or nil
    elseif key == "look" and value ~= a.look then
        n.size = nil   -- the usual height of an icon and of a bar differ
    end
    n = clean(n)
    if not n then return false end
    local same = true
    for _, k in ipairs({ "spell", "unit", "show", "mine", "look", "size", "width", "x", "y", "fight", "who", "owner", "off" }) do
        if n[k] ~= a[k] then same = false end
    end
    same = same and sameStyle(n.st, a.st)
    if same then return false end
    A.List()[i] = n
    changed(id)
    return true
end

function A.SetLook(id, key, value)
    local a = A.Get(id)
    if not a or not A.STYLE[key] then return false end
    local st = {}
    for k, v in pairs(a.st or {}) do st[k] = v end
    st[key] = value
    return A.Set(id, "st", st)
end

-- The looks of one aura for every other one of the played character (not size, width and place). Returns how many changed.
function A.LookForAll(id)
    local a, n = A.Get(id), 0
    if not a then return 0 end
    for i, o in ipairs(A.List()) do
        if o.id ~= id and A.Mine(o) and not sameStyle(o.st, a.st) then
            local c = {}
            for k, v in pairs(o) do c[k] = v end
            c.st = a.st
            A.List()[i] = clean(c)
            n = n + 1
        end
    end
    if n > 0 then changed(id) end
    return n
end

function A.Remove(id)
    local _, i = A.Get(id)
    if not i then return end
    table.remove(A.List(), i)
    changed(id)
end

-- A copy next to the first one.
function A.Copy(id)
    local a = A.Get(id)
    if not a then return nil end
    local more = {}
    for k, v in pairs(a) do more[k] = v end
    more.mine = a.mine or false
    more.x, more.y = a.x + 20, a.y - 20
    -- another character's: the copy is for this one
    if not A.Mine(a) then more.who, more.owner = "me", (A.Me()) end
    return A.Add(a.kind, a.spell, more)
end

-- The spells
function A.NameOf(spell) return ask(_G.C_Spell, "GetSpellName", spell) or L["Zauber %d"]:format(spell) end
function A.IconOf(spell) return ask(_G.C_Spell, "GetSpellTexture", spell) or 134400 end   -- the question mark

-- The families of Data/AuraData.lua: spell -> { mark, list of its ranks }
local families, familyOf
local function ranks()
    if familyOf then return end
    families, familyOf = {}, {}
    local d = ns.Data("AURA_RANKS")
    for _, text in ipairs(d and d.F or {}) do
        local f = { mark = text:sub(1, 1), ids = {} }
        for n in text:sub(2):gmatch("%d+") do
            local id = tonumber(n)
            f.ids[#f.ids + 1] = id
            familyOf[id] = f
        end
        families[#families + 1] = f
    end
end

-- The played character's spells: { { id, name } ... } without passive ones, and the highest rank by name (the book lists the ranks upwards).
local book, bookByName
local function spellbook()
    if book then return book, bookByName end
    book, bookByName = {}, {}
    local B, E = _G.C_SpellBook, _G.Enum
    local bank = E and E.SpellBookSpellBank and E.SpellBookSpellBank.Player or 0
    local spellType = E and E.SpellBookItemType and E.SpellBookItemType.Spell or 1
    for i = 1, tonumber(ask(B, "GetNumSpellBookSkillLines")) or 0 do
        local line = ask(B, "GetSpellBookSkillLineInfo", i)
        if type(line) == "table" then
            local from = tonumber(line.itemIndexOffset) or 0
            for s = from + 1, from + (tonumber(line.numSpellBookItems) or 0) do
                local it = ask(B, "GetSpellBookItemInfo", s, bank)
                if type(it) == "table" and it.itemType == spellType and not it.isPassive then
                    local id, name = tonumber(it.spellID) or tonumber(it.actionID), ns.Plain(it.name)
                    if id and type(name) == "string" and name ~= "" then
                        if not bookByName[name] then book[#book + 1] = { name = name } end
                        bookByName[name] = id
                    end
                end
            end
        end
    end
    for _, b in ipairs(book) do b.id = bookByName[b.name] end
    return book, bookByName
end
ns.OnEvent("SPELLS_CHANGED", function()
    book, bookByName = nil, nil
    ns.FireSoon("AURAS_BOOK")
end)

-- Every number the game may give the aura of a spell: all its ranks. A set { [spell id] = true }.
function A.Spells(a)
    ranks()
    local out = { [a.spell] = true }
    local f = familyOf[a.spell]
    for _, id in ipairs(f and f.ids or {}) do out[id] = true end
    local _, by = spellbook()
    local known = by[A.NameOf(a.spell)]
    if known then out[known] = true end
    return out
end

-- The rank of a cooldown's spell the character casts; nil when the spell is not in the book.
function A.CastSpell(a)
    local _, by = spellbook()
    local known = by[A.NameOf(a.spell)]
    if known then return known end
    return ask(_G.C_SpellBook, "IsSpellKnown", a.spell) == true and a.spell or nil
end

local function fits(kind, id)
    if kind == "cd" then return true end
    local f = familyOf[id]
    if not f then return false end
    return f.mark == "*" or f.mark == (kind == "buff" and "+" or "-")
end

-- The auras on unit now (outside a fight; in one they are secret and the list is empty).
local function active(kind, unit, add)
    if kind == "cd" then return end
    local get = _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataByIndex
    if type(get) ~= "function" then return end
    for i = 1, LIM.active do
        local ok, e = pcall(get, unit, i, kind == "buff" and "HELPFUL" or "HARMFUL")
        e = ok and ns.Plain(e) or nil
        if type(e) ~= "table" then return end
        local id, name = ns.Plain(e.spellId), ns.Plain(e.name)
        if type(id) == "number" and type(name) == "string" then add(id, name, "now", ns.Plain(e.icon)) end
    end
end

-- The spells to choose from for kind on unit, matching text: { { id, name, icon, from = "now"/"book"/"class"/"id" }, ... }. Without a text
-- what is on the unit now and the own book; with one (two letters) also every class spell; a number is a spell's own number.
function A.Find(kind, unit, text)
    ranks()
    local out, seen = {}, {}
    local want = ns.Fold(tostring(text or ""):match("^%s*(.-)%s*$"))
    local function add(id, name, from, icon)
        local low = ns.Fold(name)
        if seen[low] or #out >= LIM.found then return end
        if want ~= "" and from ~= "id" and not low:find(want, 1, true) then return end
        seen[low] = true
        out[#out + 1] = { id = id, name = name, icon = icon or A.IconOf(id), from = from }
    end
    local number = tonumber(want)
    if ns.Int(number, 1, 2 ^ 31) then
        local name = ask(_G.C_Spell, "GetSpellName", number)
        if type(name) == "string" and name ~= "" then add(number, name, "id") end
        return out
    end
    active(kind, unit, add)
    local own = {}
    for _, b in ipairs((spellbook())) do
        if fits(kind, b.id) then own[#own + 1] = b end
    end
    table.sort(own, function(a, b) return ns.Fold(a.name) < ns.Fold(b.name) end)
    for _, b in ipairs(own) do add(b.id, b.name, "book") end
    if kind ~= "cd" and #want >= 2 then
        local more = {}
        for _, f in ipairs(families) do
            if fits(kind, f.ids[1]) then
                local name = ask(_G.C_Spell, "GetSpellName", f.ids[1])
                if type(name) == "string" and ns.Fold(name):find(want, 1, true) then more[#more + 1] = { f.ids[1], name } end
            end
        end
        table.sort(more, function(a, b) return ns.Fold(a[2]) < ns.Fold(b[2]) end)
        for _, m in ipairs(more) do add(m[1], m[2], "class") end
    end
    return out
end
end)
