-- The own auras (F-393, D-300, docs/specs/2026-12-28-modul-auras.md): the list of icons and bars the player made, checked on
-- loading and on every change, and the spells to choose from. Gear/AuraShow.lua draws them, UI/Pages/Auras.lua edits them.
-- Nothing here reads an aura in a fight; what the client says goes through ns.Plain. Nothing comes from or goes to other players.
-- AmisiaDB.auras = { v = 1, next = the next id, list = { a, ... }, groups = { g, ... } }
--   a = { id, kind = "buff"/"debuff"/"cd"/"item"/"weapon"/"boss"/"cast", spell (0 for the last four without one), unit = "player"/"pet"/"target"/"focus"/"boss",
--   show = "on"/"off"/"always" (cd, item: ready, running, always), mine, more = { further spells }, item = 13/14 (a trinket slot) or an item,
--   hand = "main"/"off", look = "icon"/"bar"/"text", size, width, x, y = from the screen's centre, say = own words, sound, soundEnd, group = its id,
--   who = "me"/"class"/"all", owner = the full name or class token, role, fight = "always"/"in"/"out", where, party (the conditions it loads
--   under), off, st = the looks that differ from A.STYLE; kind "boss" (F-395): boss = the encounter's id, first, every, lead = seconds,
--   soundAt = "lead"/"due", src = "auto"/"own"/"mods", sign = "none"/"any"/"target"/"free"/"channel", long = tenths of a second (0: any) (F-397);
--   kind "cast" (what a boss, the target or the focus casts, F-397): sign, onme = only on oneself, aim = the target's name too }
--   g = { id, name, way = "free"/"right"/"left"/"up"/"down", gap, x, y = its first aura's place, off, shut = folded in the list } (F-396)
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local A = {}
ns.Auras = A

local LIM = { max = 60, size = { 16, 128 }, width = { 60, 400 }, place = 3000, found = 100, active = 40,
    more = 10, groups = 20, gap = { -20, 100 }, name = 40,
    first = { 0, 900 }, every = { 0, 900 }, lead = { 0, 60 }, long = { 0, 200 }, say = 60 }
A.LIM = LIM

local KINDS = { buff = true, debuff = true, cd = true, boss = true, item = true, weapon = true, cast = true }
local CHOICES = {
    show = { on = true, off = true, always = true },
    look = { icon = true, bar = true, text = true },
    fight = { always = true, ["in"] = true, out = true },
    who = { me = true, class = true, all = true },
    role = { all = true, tank = true, healer = true, damage = true },
    where = { all = true, world = true, dungeon = true, raid = true, pvp = true },
    party = { any = true, solo = true, group = true, raid = true },
}
-- The looks: key -> { its usual value, the allowed ones: a set, { lowest, highest }, "bool" or "color" (six hex digits; false: the kind's own) }.
-- Only what differs is saved, so a plain aura stays small.
A.STYLE = {
    wide = { 100, { 50, 300 } }, layer = { "mid", { low = true, mid = true, high = true }, set = true }, tint = { "ffffff", "color" }, grey = { false, "bool" },
    enter = { "none", { none = true, fade = true, zoom = true }, set = true }, barUp = { false, "bool" },
    alpha = { 100, { 10, 100 } }, faint = { 35, { 5, 90 } }, zoom = { 7, { 0, 40 } }, swipe = { true, "bool" },
    border = { 0, { 0, 8 } }, borderColor = { "000000", "color" },
    glow = { "none", { none = true, still = true, pulse = true }, set = true }, glowColor = { "ffd24a", "color" },
    barTex = { "classic", { classic = true, flat = true, smooth = true, relief = true }, set = true }, barColor = { false, "color" },
    barBack = { 50, { 0, 100 } }, barIcon = { "left", { left = true, right = true, none = true }, set = true }, barTurn = { false, "bool" },
    time = { true, "bool" }, timeAt = { "center", { center = true, top = true, bottom = true, above = true, below = true }, set = true },
    count = { true, "bool" }, name = { true, "bool" },
    font = { "friz", { friz = true, arial = true, skurri = true, morpheus = true }, set = true }, text = { 100, { 50, 250 } },
    outline = { "thin", { none = true, thin = true, thick = true }, set = true }, shadow = { "none", { none = true, soft = true, strong = true }, set = true },
    textColor = { "ffffff", "color" }, warn = { 0, { 0, 60 } }, warnColor = { "ff3020", "color" },
    -- the name beside an icon; the place (from the usual one) and the size of each text
    nameAt = { "none", { none = true, below = true, above = true, right = true, left = true }, set = true },
    timeX = { 0, { -300, 300 } }, timeY = { 0, { -300, 300 } }, timeSize = { 100, { 50, 250 } },
    countX = { 0, { -300, 300 } }, countY = { 0, { -300, 300 } }, countSize = { 100, { 50, 250 } },
    nameX = { 0, { -300, 300 } }, nameY = { 0, { -300, 300 } }, nameSize = { 100, { 50, 250 } },
}
local UNITS = { buff = { player = true, pet = true, target = true, focus = true }, debuff = { target = true, focus = true }, cd = { player = true },
    boss = { player = true }, item = { player = true }, weapon = { player = true }, cast = { boss = true, target = true, focus = true } }
-- the sounds: the client's sound kit and its file (SoundKitEntry of 1.60.1.71619; the client's own aura sounds want the file)
A.SOUNDS = { none = false, warning = { 8959, 567397 }, ready = { 8960, 567409 }, alarm = { 12889, 567458 }, bell = { 12867, 567399 }, clock = { 18871, 567436 },
    whisper = { 37666, 876098 }, ping = { 3175, 567416 }, emote = { 12197, 567394 }, tick = { 25477, 567474 }, queue = { 8459, 568011 } }
local SOUND_AT = { lead = true, due = true }
local SRC, SIGN = { auto = true, own = true, mods = true }, { none = true, any = true, target = true, free = true, channel = true }
-- seconds between two uses the user named (never a boss mod's, D-299): Infernal Slash of Umbrinoth
A.BOSS_TIMES = { [1295687] = 20 }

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
    if type(a) ~= "table" or not KINDS[a.kind] or not ns.Int(a.spell, (a.kind == "buff" or a.kind == "debuff" or a.kind == "cd") and 1 or 0, 2 ^ 31) then return nil end
    local out = { id = a.id, kind = a.kind, spell = a.spell }
    out.unit = UNITS[a.kind][a.unit] and a.unit or (a.kind == "debuff" and "target" or a.kind == "cast" and "boss" or "player")
    for key, allowed in pairs(CHOICES) do out[key] = allowed[a[key]] and a[key] or nil end
    out.show = out.show or "on"
    out.look = out.look or "icon"
    out.fight = out.fight or "always"
    out.who = out.who or "me"
    out.role, out.where, out.party = out.role or "all", out.where or "all", out.party or "any"
    if out.who ~= "all" then
        if type(a.owner) == "string" and a.owner ~= "" and #a.owner <= 64 then out.owner = a.owner else return nil end
    end
    if a.kind == "boss" then
        if not ns.Int(a.boss, 1, 1e6) then return nil end
        out.boss = a.boss
        out.every = clamp(a.every, LIM.every[1], LIM.every[2], A.BOSS_TIMES[a.spell] or 20)
        out.first = clamp(a.first, LIM.first[1], LIM.first[2], out.every)
        out.lead = clamp(a.lead, LIM.lead[1], LIM.lead[2], 5)
        out.soundAt = SOUND_AT[a.soundAt] and a.soundAt or "lead"
        out.src, out.sign = SRC[a.src] and a.src or "auto", SIGN[a.sign] and a.sign or "none"
        out.long = clamp(a.long, LIM.long[1], LIM.long[2], 0)
        out.show, out.fight = "on", "always"
    elseif a.kind == "cast" then
        out.sign = a.sign ~= "none" and SIGN[a.sign] and a.sign or "any"
        out.onme, out.aim, out.show, out.spell = a.onme == true or nil, a.aim == true or nil, "on", 0
    elseif out.look == "text" then
        out.look = "icon"
    end
    out.say = ns.CleanNote(a.say, LIM.say)
    if a.kind ~= "weapon" then out.sound = A.SOUNDS[a.sound] ~= nil and a.sound or "none" end
    local aura = a.kind == "buff" or a.kind == "debuff"
    if aura then
        out.soundEnd = A.SOUNDS[a.soundEnd] ~= nil and a.soundEnd or "none"
        if type(a.more) == "table" then
            local seen = { [a.spell] = true }
            for _, id in ipairs(a.more) do
                if ns.Int(id, 1, 2 ^ 31) and not seen[id] and #(out.more or {}) < LIM.more then
                    seen[id] = true
                    out.more = out.more or {}
                    out.more[#out.more + 1] = id
                end
            end
        end
    elseif a.kind == "item" then
        if not ns.Int(a.item, 1, 2 ^ 31) then return nil end
        out.item, out.spell = a.item, 0
    elseif a.kind == "weapon" then
        out.hand, out.spell = a.hand == "off" and "off" or "main", 0
    end
    out.group = ns.Int(a.group, 1, 1e9) and a.group or nil
    out.mine = aura and a.mine == true or nil
    out.off = a.off == true or nil
    out.size = clamp(a.size, LIM.size[1], LIM.size[2], out.look == "bar" and 22 or out.look == "text" and 28 or 40)
    out.width = clamp(a.width, LIM.width[1], LIM.width[2], 160)
    out.st = cleanStyle(a.st)
    out.x = clamp(a.x, -LIM.place, LIM.place, 0)
    out.y = clamp(a.y, -LIM.place, LIM.place, 0)
    return out
end

local DIRS = { free = true, right = true, left = true, up = true, down = true }
function A.CleanGroup(g)
    if type(g) ~= "table" then return nil end
    return { id = g.id, name = ns.CleanNote(g.name, LIM.name) or L["Gruppe"], way = DIRS[g.way] and g.way or "free", gap = clamp(g.gap, LIM.gap[1], LIM.gap[2], 4),
        x = clamp(g.x, -LIM.place, LIM.place, 0), y = clamp(g.y, -LIM.place, LIM.place, 0), off = g.off == true or nil, shut = g.shut == true or nil }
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
    local groups, known = {}, {}
    for _, g in ipairs(type(d.groups) == "table" and d.groups or {}) do
        local c = #groups < LIM.groups and A.CleanGroup(g) or nil
        if c and ns.Int(c.id, 1, 1e9) and not known[c.id] then
            known[c.id] = true
            groups[#groups + 1] = c
            top = math.max(top, c.id)
        end
    end
    for _, a in ipairs(list) do if not known[a.group or 0] then a.group = nil end end
    AmisiaDB.auras = { v = 1, next = math.max(top + 1, ns.Int(d.next, 1, 1e9) and d.next or 1), list = list, groups = #groups > 0 and groups or nil }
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

local hold, held = 0, false
local function changed(id)
    if hold > 0 then held = true return end
    ns.Fire("AURAS_CHANGED", id)
end
-- Several changes at once: everybody hears of them once, at the end. Returns what fn returns (two values).
function A.Batch(fn)
    hold = hold + 1
    local ok, x, y = pcall(fn)
    hold = hold - 1
    if hold == 0 and held then
        held = false
        changed()
    end
    if not ok then error(x, 0) end
    return x, y
end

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

-- n leaves the row g (or the row ends): it stays where the row had put it.
function A.Land(n, g)
    if not g or g.way == "free" then return end
    local p = ns.AuraShow and ns.AuraShow.PlaceOf(n.id)
    n.x, n.y = math.floor((p and p[1] or g.x) + 0.5), math.floor((p and p[2] or g.y) + 0.5)
end

-- Changes one field; an unknown value leaves the aura as it is. Returns whether it changed.
function A.Set(id, key, value)
    local a, i = A.Get(id)
    if not a then return false end
    local n = {}
    for k, v in pairs(a) do n[k] = v end
    n[key] = value
    if key == "group" and value ~= a.group then A.Land(n, a.group and A.Group(a.group)) end
    if key == "who" then
        local name, class = A.Me()
        n.owner = value == "class" and class or value == "me" and name or nil
    elseif key == "look" and value ~= a.look then
        n.size = nil   -- the usual height of an icon and of a bar differ
    end
    n = clean(n)
    if not n then return false end
    local same = true
    for _, k in ipairs({ "spell", "unit", "show", "mine", "look", "size", "width", "x", "y", "fight", "who", "owner", "off",
        "boss", "first", "every", "lead", "sound", "soundAt", "role", "say", "src", "sign", "long", "onme", "aim", "soundEnd", "item", "hand", "where", "party", "group" }) do
        if n[k] ~= a[k] then same = false end
    end
    same = same and sameStyle(n.st, a.st) and table.concat(n.more or {}, ",") == table.concat(a.more or {}, ",")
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
function A.NameOf(spell)
    if spell == 0 then return L["Eigener Timer"] end
    return ask(_G.C_Spell, "GetSpellName", spell) or L["Zauber %d"]:format(spell)
end
function A.Known(spell) return type(ask(_G.C_Spell, "GetSpellName", spell)) == "string" end
-- What an aura is called in the list and on the screen: a boss timer's own text, else its spell.
function A.Title(a)
    if a.say then return a.say end
    if a.kind == "item" then return A.ItemName(a.item) end
    if a.kind == "weapon" then return a.hand == "off" and L["Schildhand: Waffenverzauberung"] or L["Waffenhand: Waffenverzauberung"] end
    if a.kind == "cast" then return a.unit == "target" and L["Ziel wirkt gerade"] or a.unit == "focus" and L["Fokus wirkt gerade"] or L["Boss wirkt gerade"] end
    return A.NameOf(a.spell)
end
function A.Icon(a)
    if a.kind == "cast" then return "Interface\\Icons\\Spell_Shadow_ShadowBolt" end
    if a.kind == "item" then
        if a.item <= 19 then return ask(_G, "GetInventoryItemTexture", "player", a.item) or 134400 end
        return ask(_G.C_Item, "GetItemIconByID", a.item) or 134400
    end
    if a.kind == "weapon" then return ask(_G, "GetInventoryItemTexture", "player", a.hand == "off" and 17 or 16) or 135225 end
    return A.IconOf(a.spell)
end
function A.ItemName(item)
    if item == 13 then return L["Schmuckstück 1"] elseif item == 14 then return L["Schmuckstück 2"] end
    return ask(_G.C_Item, "GetItemNameByID", item) or L["Item %d"]:format(item)
end
-- How many of an item lie in the bags (nil for a trinket slot).
function A.ItemCount(item)
    if item <= 19 then return nil end
    return tonumber(ask(_G.C_Item, "GetItemCount", item)) or 0
end
-- The cooldown of an item: start, length (0, 0: ready), or nil when the client does not say. The global cooldown is none.
function A.ItemCooldown(item)
    local ok, from, len
    if item <= 19 then ok, from, len = pcall(_G.GetInventoryItemCooldown or error, "player", item)
    else ok, from, len = pcall(_G.C_Item and _G.C_Item.GetItemCooldown or _G.C_Container and _G.C_Container.GetItemCooldown or error, item) end
    from, len = ok and tonumber(ns.Plain(from)) or nil, ok and tonumber(ns.Plain(len)) or nil
    if not from or not len then return nil end
    if len <= 1.5 or from + len <= GetTime() then return 0, 0 end
    return from, len
end
function A.PlaySound(key)
    local s = A.SOUNDS[key]
    if s and type(PlaySound) == "function" then pcall(PlaySound, s[1], "Master") end
end
function A.IconOf(spell)
    if spell == 0 then return 134376 end   -- a pocket watch
    return ask(_G.C_Spell, "GetSpellTexture", spell) or 134400   -- the question mark
end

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

-- Every number the game may give the aura of a spell: all its ranks. A set { [spell id] = true }, and the same as a list, the
-- chosen and the known rank first.
function A.Spells(a)
    ranks()
    local out, order = {}, {}
    local _, by = spellbook()
    local function add(id) if id and not out[id] then out[id] = true order[#order + 1] = id end end
    local function family(spell)
        add(spell)
        add(by[A.NameOf(spell)])
        local f = familyOf[spell]
        for _, id in ipairs(f and f.ids or {}) do add(id) end
    end
    family(a.spell)
    for _, id in ipairs(a.more or {}) do family(id) end
    return out, order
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

-- The items to choose from: both trinkets, then what lies in the bags and can be used; a number is an item's own.
function A.FindItems(text)
    local want, out, seen = ns.Fold(tostring(text or ""):match("^%s*(.-)%s*$")), {}, {}
    local function add(id, from)
        local name = A.ItemName(id)
        if seen[id] or #out >= LIM.found or (from ~= "id" and want ~= "" and not ns.Fold(name):find(want, 1, true)) then return end
        seen[id] = true
        out[#out + 1] = { id = id, name = name, icon = A.Icon({ kind = "item", item = id }), from = from }
    end
    local number = tonumber(want)
    if ns.Int(number, 20, 2 ^ 31) then add(number, "id") return out end
    add(13, "worn")
    add(14, "worn")
    local C, I = _G.C_Container, _G.C_Item
    for bag = 0, 4 do
        for slot = 1, tonumber(ask(C, "GetContainerNumSlots", bag)) or 0 do
            local id = tonumber(ask(C, "GetContainerItemID", bag, slot))
            if id and not seen[id] and I and I.GetItemSpell and ask(I, "GetItemSpell", id) then add(id, "bag") end
        end
    end
    return out
end

-- What decides whether an aura loads, read once per look at the list: where = world/dungeon/raid/pvp, party = solo/group/raid, role.
local here = { where = "world", party = "solo" }
function A.LookAround()
    local ok, _, kind = pcall(_G.GetInstanceInfo or error)
    kind = ok and ns.Plain(kind) or nil
    local where = kind == "party" and "dungeon" or kind == "raid" and "raid" or (kind == "pvp" or kind == "arena") and "pvp" or "world"
    local party = IsInRaid() and "raid" or IsInGroup() and "group" or "solo"
    local okR, role = pcall(_G.UnitGroupRolesAssigned or error, "player")
    role = okR and ns.Plain(role) or nil
    role = role == "TANK" and "tank" or role == "HEALER" and "healer" or role == "DAMAGER" and "damage" or nil
    local moved = here.where ~= where or here.party ~= party or here.role ~= role
    here.where, here.party, here.role = where, party, role
    return moved
end
function A.Place() return here.where end
-- Whether an aura is loaded: the played character's, switched on with its group, and here is where it belongs. Without a role set every
-- role counts. Being in a fight is not part of it: that only shows and hides (Gear/AuraShow.lua).
function A.Loaded(a)
    if a.off or not A.Mine(a) then return false end
    local g = a.group and A.Group(a.group)
    if g and g.off then return false end
    if a.where ~= "all" and a.where ~= here.where then return false end
    if a.party ~= "any" and a.party ~= here.party then return false end
    return a.role == "all" or here.role == nil or a.role == here.role
end
-- Whether any aura asks for the place, the group or the role.
function A.NeedsPlace()
    for _, a in ipairs(A.List()) do
        if a.where ~= "all" or a.party ~= "any" or a.role ~= "all" then return true end
    end
    return false
end

-- Groups (F-396)
function A.Groups()
    local d = type(AmisiaDB) == "table" and AmisiaDB.auras
    return type(d) == "table" and type(d.groups) == "table" and d.groups or {}
end
function A.Group(id)
    for i, g in ipairs(A.Groups()) do
        if g.id == id then return g, i end
    end
    return nil
end
-- The auras of a group (nil: those in none), in the list's order.
function A.Members(id)
    local out = {}
    for _, a in ipairs(A.List()) do if a.group == id then out[#out + 1] = a end end
    return out
end
function A.AddGroup(name, more)
    if type(AmisiaDB) ~= "table" then return nil end
    if #A.Groups() >= LIM.groups then return nil, L["Mehr als %d Gruppen gehen nicht. Lösche erst eine."]:format(LIM.groups) end
    local d = AmisiaDB.auras
    if type(d) ~= "table" then
        d = { v = 1, next = 1, list = {} }
        AmisiaDB.auras = d
    end
    local g = {}
    for k, v in pairs(more or {}) do g[k] = v end
    g.name, g.id = name, d.next
    g = A.CleanGroup(g)
    d.next = d.next + 1
    d.groups = d.groups or {}
    d.groups[#d.groups + 1] = g
    changed()
    return g
end
function A.SetGroup(id, key, value)
    local g, i = A.Group(id)
    if not g then return false end
    local n = {}
    for k, v in pairs(g) do n[k] = v end
    n[key] = value
    n = A.CleanGroup(n)
    if n[key] == g[key] then return false end
    -- into a row: it starts where the first one stands
    if key == "way" and g.way == "free" and value ~= "free" then
        local first = A.Members(id)[1]
        if first then n.x, n.y = first.x, first.y end
    elseif key == "way" and value == "free" then
        for k, a in ipairs(A.List()) do
            if a.group == id then
                local c = {}
                for f, v in pairs(a) do c[f] = v end
                A.Land(c, g)
                A.List()[k] = clean(c)
            end
        end
    end
    A.Groups()[i] = n
    changed()
    return true
end
-- Moves a whole group: the start of a row, else each of its auras.
function A.MoveGroup(id, dx, dy)
    local g = A.Group(id)
    if not g then return end
    g.x, g.y = clamp(g.x + dx, -LIM.place, LIM.place, 0), clamp(g.y + dy, -LIM.place, LIM.place, 0)
    if g.way == "free" then
        for i, a in ipairs(A.List()) do
            if a.group == id then
                local n = {}
                for k, v in pairs(a) do n[k] = v end
                n.x, n.y = a.x + dx, a.y + dy
                A.List()[i] = clean(n)
            end
        end
    end
    changed()
end
-- Takes a group away; with = its auras too, else they stand alone where they are.
function A.RemoveGroup(id, with)
    local g, i = A.Group(id)
    if not i then return end
    table.remove(A.Groups(), i)
    local list = A.List()
    for k = #list, 1, -1 do
        if list[k].group == id then
            if with then
                table.remove(list, k)
            else
                local n = {}
                for key, v in pairs(list[k]) do n[key] = v end
                n.group = nil
                A.Land(n, g)
                list[k] = clean(n)
            end
        end
    end
    changed()
end
function A.CopyGroup(id)
    local g = A.Group(id)
    if not g then return nil end
    if #A.List() + #A.Members(id) > LIM.max then return nil, L["Mehr als %d Auren gehen nicht. Lösche erst eine."]:format(LIM.max) end
    return A.Batch(function()
        local members = A.Members(id)
        local n, why = A.AddGroup(g.name, { way = g.way, gap = g.gap, x = g.x + 20, y = g.y - 20, off = g.off })
        if not n then return nil, why end
        for _, a in ipairs(members) do
            local c = A.Copy(a.id)
            if c then A.Set(c.id, "group", n.id) end
        end
        return n
    end)
end
-- An aura or a group one step up (-1) or down (1) among its neighbours.
function A.Shift(id, step, group)
    local list = group and A.Groups() or A.List()
    local me, i
    if group then me, i = A.Group(id) else me, i = A.Get(id) end
    if not me then return false end
    local k = i + step
    while list[k] and not group and list[k].group ~= me.group do k = k + step end
    if not list[k] then return false end
    list[i], list[k] = list[k], list[i]
    changed(id)
    return true
end

-- The bosses for a timer (F-395)
local bosses, bossOf
local function bossList()
    if bosses then return bosses end
    bosses, bossOf = {}, {}
    local F = ns.DUNGEON_FACTS
    for _, e in ipairs(F and F.list or {}) do
        local place = ask(_G, "GetRealZoneText", e.inst)
        if type(place) ~= "string" or place == "" then place = e.name end
        for i, name in ipairs(e.order or {}) do
            local enc = tonumber(e.enc and e.enc[i]) or 0
            -- one encounter in two entries (a raid of two sizes): once
            if enc > 0 and not bossOf[enc] then
                local b = { id = enc, name = ns.BossShown(name, e.inst), place = place, npc = tonumber(e.npcs and e.npcs[i]) or 0, raid = e.kind ~= "party" }
                bosses[#bosses + 1], bossOf[enc] = b, b
            end
        end
    end
    -- raids first, newest instance first, the bosses in the game's order
    for i, b in ipairs(bosses) do b.n = i end
    table.sort(bosses, function(a, b)
        if a.raid ~= b.raid then return a.raid end
        return a.n < b.n
    end)
    return bosses
end

-- { id, name, place, npc } of an encounter, or nil.
function A.Boss(enc)
    bossList()
    return bossOf[enc]
end

-- The bosses whose name or place holds text: { { id = encounter, name, place }, ... }.
function A.FindBosses(text)
    local want, out = ns.Fold(tostring(text or ""):match("^%s*(.-)%s*$")), {}
    for _, b in ipairs(bossList()) do
        if want == "" or ns.Fold(b.name):find(want, 1, true) or ns.Fold(b.place):find(want, 1, true) then out[#out + 1] = b end
    end
    return out
end

-- The abilities to time at a boss: what the module Dungeons & Raids knows of it, a spell by its number, and an own timer (0).
function A.FindAbilities(enc, text)
    local want, out, seen = ns.Fold(tostring(text or ""):match("^%s*(.-)%s*$")), {}, {}
    local function add(id, from)
        local name = A.NameOf(id)
        if seen[id] or (from ~= "id" and want ~= "" and not ns.Fold(name):find(want, 1, true)) then return end
        seen[id] = true
        out[#out + 1] = { id = id, name = name, icon = A.IconOf(id), from = from }
    end
    local number = tonumber(want)
    if ns.Int(number, 1, 2 ^ 31) then
        if ask(_G.C_Spell, "GetSpellName", number) then add(number, "id") end
        return out
    end
    local b = A.Boss(enc)
    if b and ns.BossSpells then
        for _, s in ipairs(ns.BossSpells.Of(b.npc)) do add(s.id, "boss") end
    end
    add(0, "own")
    return out
end
end)
