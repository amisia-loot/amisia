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
--   F-405: kind "power" (what = health/mana/..., cut = "none"/"below"/"above" with limit = percent), "combo" (from = that many points), "swing" (hand),
--   "gcd", "totem" (slot), "spell" and "state" (what, Gear/AuraState.lua), "list" (many auras in a row: what, without, longest, order, back, max, line,
--   gap, way, turn); on any aura: pic = own icon, note = a further text, anchor, anchorTo = what its place counts from, talk, channel, the conditions
--   lvMin, lvMax, zone, needs (loading) and mount, alive, foe, form, stealth, enc (showing); few (item), useOnly, gcd (cd), stacks, soundMore, mouse
--   g = { id, name, way = "free"/"right"/"left"/"up"/"down"/"midH"/"midV", gap, wrap = per line, scale, fade, anchor, anchorTo, x, y = its first
--   aura's place, off, shut = folded in the list } (F-396, F-405)
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local A = {}
ns.Auras = A

local LIM = { max = 100, size = { 8, 400 }, width = { 20, 800 }, place = 3000, found = 100, active = 40,
    more = 20, groups = 30, gap = { -20, 100 }, name = 40, wrap = { 0, 40 }, scale = { 40, 250 }, fade = { 10, 100 },
    first = { 0, 900 }, every = { 0, 900 }, lead = { 0, 60 }, long = { 0, 200 }, say = 60, pic = 120, zone = 120, frame = 60,
    limit = { 1, 100 }, from = { 0, 10 }, slot = { 1, 4 }, many = { 1, 40 }, longest = { 1, 3600 }, few = { 0, 999 }, stacks = { 0, 99 },
    level = { 0, 60 }, form = { 0, 9 } }
A.LIM = LIM

local KINDS = { buff = true, debuff = true, cd = true, boss = true, item = true, weapon = true, cast = true,
    power = true, combo = true, swing = true, gcd = true, totem = true, spell = true, state = true, list = true }
-- the kinds that name a spell; the others have 0
local BY_SPELL = { buff = true, debuff = true, cd = true, spell = true }
-- what a kind shows (a.what), the first one is the usual
A.WHAT = {
    power = { "health", "power", "mana", "rage", "energy" },
    spell = { "usable", "glow", "range", "poor", "active" },
    state = { "always", "fight", "stealth", "mount", "rest", "move", "attack", "shot", "aggro", "nopet", "pvp", "repair", "bags" },
    list = { "all", "mine", "short", "dispel", "boss", "control", "important", "defensive", "steal" },
}
local WHAT = {}
for kind, list in pairs(A.WHAT) do
    WHAT[kind] = {}
    for _, w in ipairs(list) do WHAT[kind][w] = true end
end
-- conditions that show and hide an aura that is loaded (Gear/AuraState.lua asks them)
local GATES = { mount = { any = true, yes = true, no = true }, alive = { any = true, yes = true, no = true }, stealth = { any = true, yes = true, no = true },
    foe = { any = true, some = true, enemy = true, friend = true, none = true } }
-- what of a list there is only for harmful (true) or helpful (false) auras
A.LIST_FOR = { dispel = true, control = true, steal = false, defensive = false }
local ANCHOR = { screen = true, mouse = true, plate = true, player = true, target = true, frame = true }
local CUT, ORDER = { none = true, below = true, above = true }, { usual = true, time = true, name = true, new = true }
local LINES = { right = true, left = true, up = true, down = true }
A.CHANNELS = { Master = true, SFX = true, Ambience = true, Music = true, Dialog = true }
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
    wide = { 100, { 20, 500 } }, layer = { "mid", { low = true, mid = true, high = true }, set = true }, tint = { "ffffff", "color" }, grey = { false, "bool" },
    enter = { "none", { none = true, fade = true, zoom = true, slide = true, spin = true }, set = true }, barUp = { false, "bool" },
    alpha = { 100, { 10, 100 } }, faint = { 35, { 5, 90 } }, zoom = { 7, { 0, 40 } }, swipe = { true, "bool" },
    -- F-405: the picture and its swipe
    round = { false, "bool" }, turn = { 0, { -180, 180 } }, flip = { false, "bool" }, add = { false, "bool" },
    swipeColor = { "000000", "color" }, swipeDark = { 80, { 0, 100 } }, swipeTurn = { false, "bool" }, swipeEdge = { false, "bool" },
    -- the colours a cooldown's icon takes while it runs, out of range, without the power for it
    greyRun = { false, "bool" }, tintRange = { false, "bool" }, tintPoor = { false, "bool" },
    move = { "none", { none = true, pulse = true, bob = true, wobble = true, blink = true, spin = true }, set = true }, moveSpeed = { 100, { 20, 400 } },
    border = { 0, { 0, 16 } }, borderColor = { "000000", "color" }, borderPad = { 0, { -20, 30 } }, borderFade = { 100, { 10, 100 } }, dispel = { false, "bool" },
    glow = { "none", { none = true, still = true, pulse = true, proc = true }, set = true }, glowColor = { "ffd24a", "color" }, glowSize = { 100, { 50, 300 } },
    barTex = { "classic", { classic = true, flat = true, smooth = true, relief = true, raid = true, raidlow = true }, set = true }, barColor = { false, "color" },
    barBack = { 50, { 0, 100 } }, barBackColor = { "000000", "color" }, barFill = { false, "bool" }, barSpark = { false, "bool" }, barParts = { 0, { 0, 20 } },
    barFade = { false, "bool" }, barEnd = { "ffffff", "color" }, barGap = { 1, { 0, 20 } },
    barIcon = { "left", { left = true, right = true, none = true }, set = true }, barTurn = { false, "bool" },
    time = { true, "bool" }, timeAt = { "center", { center = true, top = true, bottom = true, above = true, below = true }, set = true },
    timeAs = { "short", { short = true, clock = true, secs = true }, set = true }, timeTenths = { 0, { 0, 60 } }, timeFrom = { 0, { 0, 600 } },
    valueAs = { "percent", { percent = true, number = true, both = true }, set = true },
    count = { true, "bool" }, name = { true, "bool" }, nameColor = { false, "color" }, countColor = { false, "color" },
    countAt = { "br", { br = true, bl = true, tr = true, tl = true, mid = true }, set = true }, nameSide = { "left", { left = true, center = true, right = true }, set = true },
    font = { "friz", { friz = true, arial = true, skurri = true, morpheus = true }, set = true }, text = { 100, { 50, 250 } },
    outline = { "thin", { none = true, thin = true, thick = true }, set = true }, shadow = { "none", { none = true, soft = true, strong = true }, set = true },
    textColor = { "ffffff", "color" }, warn = { 0, { 0, 100 } }, warnColor = { "ff3020", "color" },
    -- the name beside an icon; the place (from the usual one) and the size of each text
    nameAt = { "none", { none = true, below = true, above = true, right = true, left = true, mid = true }, set = true },
    timeX = { 0, { -300, 300 } }, timeY = { 0, { -300, 300 } }, timeSize = { 100, { 50, 250 } },
    countX = { 0, { -300, 300 } }, countY = { 0, { -300, 300 } }, countSize = { 100, { 50, 250 } },
    nameX = { 0, { -300, 300 } }, nameY = { 0, { -300, 300 } }, nameSize = { 100, { 50, 250 } },
    noteAt = { "above", { below = true, above = true, right = true, left = true, mid = true }, set = true }, noteColor = { false, "color" },
    noteX = { 0, { -300, 300 } }, noteY = { 0, { -300, 300 } }, noteSize = { 100, { 50, 400 } },
}
local UNITS = { buff = { player = true, pet = true, target = true, focus = true }, debuff = { target = true, focus = true }, cd = { player = true },
    boss = { player = true }, item = { player = true }, weapon = { player = true }, cast = { boss = true, target = true, focus = true },
    power = { player = true, pet = true, target = true, focus = true }, list = { player = true, pet = true, target = true, focus = true },
    combo = { player = true }, swing = { player = true }, gcd = { player = true }, totem = { player = true }, spell = { player = true }, state = { player = true } }
-- the kinds with the choice between on, off and always (the others are there or not by themselves)
local ALWAYS = { buff = true, debuff = true, weapon = true, cd = true, item = true }
local ON_OFF = { totem = true, spell = true, state = true }
-- the sounds: the client's sound kit and its file (SoundKitEntry of 1.60.1.71619; the client's own aura sounds want the file)
A.SOUNDS = { none = false, warning = { 8959, 567397 }, ready = { 8960, 567409 }, alarm = { 12889, 567458 }, bell = { 12867, 567399 }, clock = { 18871, 567436 },
    whisper = { 37666, 876098 }, ping = { 3175, 567416 }, emote = { 12197, 567394 }, tick = { 25477, 567474 }, queue = { 8459, 568011 },
    quest = { 878, 567439 }, level = { 888, 567431 }, coin = { 865, 567501 }, invite = { 880, 567451 }, tell = { 3081, 567421 }, role = { 17317, 567513 }, loot = { 31578, 642829 } }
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

local function sound(v) return A.SOUNDS[v] ~= nil and v or "none" end
-- An own icon: the client's number of a file, or a path below Interface.
local function picture(v)
    if ns.Int(v, 1, 2 ^ 31) then return v end
    if type(v) ~= "string" or #v > LIM.pic then return nil end
    if v:match("^%d+$") then return picture(tonumber(v)) end
    v = v:gsub("/", "\\")
    return v:lower():match("^interface\\[%w _%-%.\\'()&]+$") and v or nil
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
    if type(a) ~= "table" or not KINDS[a.kind] or not ns.Int(a.spell, BY_SPELL[a.kind] and 1 or 0, 2 ^ 31) then return nil end
    local out = { id = a.id, kind = a.kind, spell = a.spell }
    out.unit = UNITS[a.kind][a.unit] and a.unit or (a.kind == "debuff" and "target" or a.kind == "cast" and "boss" or "player")
    for key, allowed in pairs(CHOICES) do out[key] = allowed[a[key]] and a[key] or nil end
    out.show = (ALWAYS[a.kind] or ON_OFF[a.kind] and out.show ~= "always") and out.show or "on"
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
    elseif a.kind == "list" and out.look == "text" then
        out.look = "icon"
    end
    out.say = ns.CleanNote(a.say, LIM.say)
    if a.kind ~= "weapon" and a.kind ~= "list" and a.kind ~= "power" and a.kind ~= "combo" and a.kind ~= "totem" and a.kind ~= "gcd" then out.sound = sound(a.sound) end
    local aura = a.kind == "buff" or a.kind == "debuff"
    if A.WHAT[a.kind] then out.what = WHAT[a.kind][a.what] and a.what or A.WHAT[a.kind][1] end
    if a.kind == "power" then
        out.cut = CUT[a.cut] and a.cut or "none"
        out.limit = clamp(a.limit, LIM.limit[1], LIM.limit[2], 20)
    elseif a.kind == "state" then
        if out.what == "repair" or out.what == "bags" then out.limit = clamp(a.limit, LIM.limit[1], LIM.limit[2], out.what == "bags" and 4 or 30) end
        if out.what == "always" then out.show = "on" end
    elseif a.kind == "combo" then
        out.from = clamp(a.from, LIM.from[1], LIM.from[2], 0)
        out.gap = clamp(a.gap, 0, LIM.gap[2], 2)
    elseif a.kind == "totem" then
        out.slot = clamp(a.slot, LIM.slot[1], LIM.slot[2], 1)
    elseif a.kind == "swing" then
        out.hand = (a.hand == "off" or a.hand == "ranged") and a.hand or "main"
    elseif a.kind == "list" then
        out.harm = a.harm == true or nil
        if A.LIST_FOR[out.what] ~= nil and A.LIST_FOR[out.what] ~= (a.harm == true) then out.what = "all" end
        out.without = a.without == true or nil
        out.longest = clamp(a.longest, LIM.longest[1], LIM.longest[2], 60)
        out.order, out.back = ORDER[a.order] and a.order or "usual", a.back == true or nil
        out.max, out.line = clamp(a.max, LIM.many[1], LIM.many[2], 8), clamp(a.line, LIM.many[1], LIM.many[2], 8)
        out.gap, out.way, out.turn = clamp(a.gap, LIM.gap[1], LIM.gap[2], 3), LINES[a.way] and a.way or "right", a.turn == true or nil
    elseif a.kind == "cd" then
        out.useOnly, out.gcd = a.useOnly == true or nil, a.gcd == true or nil
    end
    if aura or a.kind == "list" then out.mouse = a.mouse == true or nil end
    if aura then
        out.stacks = clamp(a.stacks, LIM.stacks[1], LIM.stacks[2], 0)
        out.soundEnd, out.soundMore = sound(a.soundEnd), sound(a.soundMore)
    end
    if aura or a.kind == "list" then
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
        out.few = clamp(a.few, LIM.few[1], LIM.few[2], 0)
    elseif a.kind == "weapon" then
        out.hand, out.spell = a.hand == "off" and "off" or "main", 0
    end
    -- F-405: for every kind; only what is not the usual is saved
    out.pic, out.note = picture(a.pic), ns.CleanNote(a.note, LIM.say)
    out.talk = a.talk == true or nil
    out.channel = A.CHANNELS[a.channel] and a.channel ~= "Master" and a.channel or nil
    out.anchor = ANCHOR[a.anchor] and a.anchor ~= "screen" and a.anchor or nil
    out.anchorTo = out.anchor == "frame" and type(a.anchorTo) == "string" and #a.anchorTo <= LIM.frame and a.anchorTo:match("^[%w_]+$") or nil
    if out.anchor == "frame" and not out.anchorTo then out.anchor = nil end
    for key, allowed in pairs(GATES) do out[key] = a[key] ~= "any" and allowed[a[key]] and a[key] or nil end
    for key, lim in pairs({ lvMin = "level", lvMax = "level", form = "form" }) do
        local v = clamp(a[key], LIM[lim][1], LIM[lim][2], 0)
        out[key] = v > 0 and v or nil
    end
    out.zone = ns.CleanNote(a.zone, LIM.zone)
    out.needs = ns.Int(a.needs, 1, 2 ^ 31) and a.needs or nil
    out.enc = ns.Int(a.enc, 1, 1e6) and a.enc or nil
    out.group = ns.Int(a.group, 1, 1e9) and a.group or nil
    out.mine = aura and a.mine == true or nil
    out.off = a.off == true or nil
    out.size = clamp(a.size, LIM.size[1], LIM.size[2], out.look == "bar" and 22 or out.look == "text" and 28 or a.kind == "list" and 28 or 40)
    out.width = clamp(a.width, LIM.width[1], LIM.width[2], 160)
    out.st = cleanStyle(a.st)
    out.x = clamp(a.x, -LIM.place, LIM.place, 0)
    out.y = clamp(a.y, -LIM.place, LIM.place, 0)
    return out
end

local DIRS = { free = true, right = true, left = true, up = true, down = true, midH = true, midV = true }
function A.CleanGroup(g)
    if type(g) ~= "table" then return nil end
    local anchor = ANCHOR[g.anchor] and g.anchor ~= "screen" and g.anchor or nil
    local to = anchor == "frame" and type(g.anchorTo) == "string" and #g.anchorTo <= LIM.frame and g.anchorTo:match("^[%w_]+$") or nil
    if anchor == "frame" and not to then anchor = nil end
    return { anchor = anchor, anchorTo = to, wrap = clamp(g.wrap, LIM.wrap[1], LIM.wrap[2], 0), scale = clamp(g.scale, LIM.scale[1], LIM.scale[2], 100),
        fade = clamp(g.fade, LIM.fade[1], LIM.fade[2], 100), id = g.id, name = ns.CleanNote(g.name, LIM.name) or L["Gruppe"], way = DIRS[g.way] and g.way or "free", gap = clamp(g.gap, LIM.gap[1], LIM.gap[2], 4),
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
    AmisiaDB.auras = { v = 1, next = math.max(top + 1, ns.Int(d.next, 1, 1e9) and d.next or 1), list = list, groups = #groups > 0 and groups or nil, snap = d.snap == true or nil }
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

-- Undo (F-405): what the list and the groups held before each change. An aura or group is never changed in place, only replaced, so a step is two
-- short lists of the same tables. Steps within a moment (a held arrow) are one. Not saved.
local STEPS, MOMENT = 20, 0.7
local back, now, last = {}, nil, -10
local function picked(list) local out = {} for i, x in ipairs(list) do out[i] = x end return out end
local function look() return { a = picked(A.List()), g = picked(A.Groups()) } end
local function remember(quiet)
    local t = GetTime()
    if quiet then now = look() return end
    if now and t - last > MOMENT then
        back[#back + 1] = now
        if #back > STEPS then table.remove(back, 1) end
    end
    now, last = look(), t
end
function A.CanUndo() return #back > 0 end
ns.OnEvent("PLAYER_LOGIN", function() now = look() end)

local hold, held = 0, false
local function changed(id, quiet)
    if hold > 0 then held = true return end
    remember(quiet)
    ns.Fire("AURAS_CHANGED", id)
end
function A.Undo()
    local s = table.remove(back)
    if not s or type(AmisiaDB.auras) ~= "table" then return false end
    AmisiaDB.auras.list, AmisiaDB.auras.groups = s.a, #s.g > 0 and s.g or nil
    now, last = look(), -10
    ns.Fire("AURAS_CHANGED")
    return true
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

-- Whether two auras are the same in every field but those in except (a set).
function A.Same(a, b, except)
    for _, t in ipairs({ a, b }) do
        for k in pairs(t) do
            if k ~= "st" and k ~= "more" and a[k] ~= b[k] and not (except and except[k]) then return false end
        end
    end
    return sameStyle(a.st, b.st) and table.concat(a.more or {}, ",") == table.concat(b.more or {}, ",")
end

-- n leaves the row g (or the row ends): it stays where the row had put it.
function A.Land(n, g)
    if not g or g.way == "free" then return end
    local p = ns.AuraShow and ns.AuraShow.PlaceOf(n.id)
    n.x, n.y = math.floor((p and p[1] or g.x) + 0.5), math.floor((p and p[2] or g.y) + 0.5)
    n.anchor, n.anchorTo = g.anchor, g.anchorTo
end

-- The aura as it is drawn: the size and the alpha of its group in it (the aura itself when the group changes neither).
local views = setmetatable({}, { __mode = "k" })
function A.View(a)
    local g = a.group and A.Group(a.group)
    if not g or g.scale == 100 and g.fade == 100 then return a end
    local v = views[a]
    if v and v.scale == g.scale and v.fade == g.fade then return v.a end
    local n, st = {}, {}
    for k, x in pairs(a) do n[k] = x end
    for k, x in pairs(a.st or {}) do st[k] = x end
    n.size, n.width = math.max(4, a.size * g.scale / 100), a.width * g.scale / 100
    st.alpha = (st.alpha or A.STYLE.alpha[1]) * g.fade / 100
    n.st = st
    views[a] = { scale = g.scale, fade = g.fade, a = n }
    return n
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
    elseif key == "what" and a.kind == "state" then
        n.limit = nil   -- a share of durability and a number of slots
    elseif key == "look" and value ~= a.look then
        n.size = nil   -- the usual height of an icon and of a bar differ
    end
    n = clean(n)
    if not n or A.Same(n, a) then return false end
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

-- Hangs an aura (or a group) on the frame called name.
function A.SetAnchor(id, name, group)
    local list = group and A.Groups() or A.List()
    local x, i
    if group then x, i = A.Group(id) else x, i = A.Get(id) end
    if not x then return false end
    local n = {}
    for k, v in pairs(x) do n[k] = v end
    n.anchor, n.anchorTo = "frame", name
    n = group and A.CleanGroup(n) or clean(n)
    if not n then return false end
    list[i] = n
    changed(not group and id or nil)
    return true
end

-- Dragged displays snap to each other and to the middle of the screen (F-405).
function A.Snap() return type(AmisiaDB) == "table" and type(AmisiaDB.auras) == "table" and AmisiaDB.auras.snap == true end
function A.SetSnap(on) if type(AmisiaDB) == "table" and type(AmisiaDB.auras) == "table" then AmisiaDB.auras.snap = on and true or nil end end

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
A.UNIT_NAME = { player = L["Ich"], pet = L["Begleiter"], target = L["Ziel"], focus = L["Fokus"] }
A.WHAT_NAME = {
    power = { health = L["Leben"], power = L["Ressource"], mana = "Mana", rage = L["Wut"], energy = L["Energie"] },
    spell = { usable = L["einsetzbar"], glow = L["leuchtet auf"], range = L["außer Reichweite"], poor = L["zu wenig Mana, Wut oder Energie"], active = L["läuft oder ist vorgemerkt"] },
    state = { always = L["Fester Text oder Bild"], fight = L["Im Kampf"], stealth = L["Getarnt"], mount = L["Beritten"], rest = L["In Gasthaus oder Stadt"], move = L["In Bewegung"],
        attack = L["Autoangriff läuft"], shot = L["Automatischer Schuss läuft"], aggro = L["Aggro vom Ziel"], nopet = L["Kein Begleiter"], pvp = L["Für PvP markiert"],
        repair = L["Haltbarkeit niedrig"], bags = L["Taschen fast voll"] },
    list = { all = L["alle"], mine = L["nur eigene"], short = L["nur kurze"], dispel = L["von mir entfernbare"], boss = L["vom Boss"], control = L["Kontrollverlust"],
        important = L["wichtige"], defensive = L["große Schutzzauber"], steal = L["raubbare"] },
}
local ICONS = { combo = "Ability_Rogue_Eviscerate", swing = "INV_Sword_04", gcd = "INV_Misc_PocketWatch_01", totem = "Spell_Nature_EarthBindTotem", list = "Spell_Holy_MagicalSentry",
    health = "INV_Potion_54", power = "INV_Potion_76", mana = "INV_Potion_76", rage = "Ability_Warrior_InnerRage", energy = "Ability_Rogue_Sprint",
    always = "INV_Misc_Note_01", fight = "Ability_DualWield", stealth = "Ability_Stealth", mount = "Ability_Mount_RidingHorse", rest = "Spell_Nature_Sleep", move = "Ability_Rogue_Sprint",
    attack = "INV_Sword_04", shot = "INV_Weapon_Bow_07", aggro = "Ability_Warrior_Taunt", nopet = "Ability_Hunter_BeastCall", pvp = "INV_BannerPVP_02", repair = "Trade_BlackSmithing",
    bags = "INV_Misc_Bag_08" }
-- What an aura is called in the list and on the screen: a boss timer's own text, else its spell.
function A.Title(a)
    if a.say then return a.say end
    if a.kind == "item" then return A.ItemName(a.item) end
    if a.kind == "weapon" then return a.hand == "off" and L["Schildhand: Waffenverzauberung"] or L["Waffenhand: Waffenverzauberung"] end
    if a.kind == "power" then return ("%s: %s"):format(A.UNIT_NAME[a.unit], A.WHAT_NAME.power[a.what]) end
    if a.kind == "combo" then return L["Combopunkte"] end
    if a.kind == "swing" then return a.hand == "ranged" and L["Schwungtimer: Fernkampf"] or a.hand == "off" and L["Schwungtimer: Schildhand"] or L["Schwungtimer: Waffenhand"] end
    if a.kind == "gcd" then return L["Globale Abklingzeit"] end
    if a.kind == "totem" then return L["Totem %d"]:format(a.slot) end
    if a.kind == "spell" then return ("%s: %s"):format(A.NameOf(a.spell), A.WHAT_NAME.spell[a.what]) end
    if a.kind == "state" then return A.WHAT_NAME.state[a.what] end
    if a.kind == "list" then return ("%s: %s"):format(A.UNIT_NAME[a.unit], a.harm and L["Schwächungszauber"] or L["Stärkungszauber"]) end
    if a.kind == "cast" then return a.unit == "target" and L["Ziel wirkt gerade"] or a.unit == "focus" and L["Fokus wirkt gerade"] or L["Boss wirkt gerade"] end
    return A.NameOf(a.spell)
end
function A.Icon(a)
    if a.pic then return a.pic end
    local own = ICONS[a.kind] or a.kind ~= "spell" and ICONS[a.what or ""]
    if own then return "Interface\\Icons\\" .. own end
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
function A.PlaySound(key, channel)
    local s = A.SOUNDS[key]
    if s and type(PlaySound) == "function" then pcall(PlaySound, s[1], channel or "Master") end
end
-- Whether there is a value, secret or not: a secret one is never compared or tested, not even with nil.
function A.There(v)
    local secret = _G.issecretvalue
    if type(secret) == "function" and secret(v) then return true end
    return v ~= nil
end
-- What an aura does when it comes: its sound, and its text read out (text: what to read instead of its name, may be secret).
function A.Alert(a, text)
    A.PlaySound(a.sound, a.channel)
    if not a.talk then return end
    if a.say or not A.There(text) then A.Speak(A.Title(a)) else A.Speak(text) end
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
function A.Book() return (spellbook()) end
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
    if a.spell > 0 then family(a.spell) end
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
    if kind == "cd" or kind == "spell" or kind == "needs" or kind == "pic" then return true end
    local f = familyOf[id]
    if not f then return false end
    return f.mark == "*" or f.mark == (kind == "buff" and "+" or "-")
end

-- The auras on unit now (outside a fight; in one they are secret and the list is empty).
local function active(kind, unit, add)
    if kind ~= "buff" and kind ~= "debuff" then return end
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
    if kind ~= "cd" and kind ~= "spell" and kind ~= "needs" and #want >= 2 then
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

-- The pictures for an own icon: those of the spells, and the path or number of a file typed in.
function A.FindPictures(text)
    local want = tostring(text or ""):match("^%s*(.-)%s*$")
    local file = picture(want)
    if file then return { { id = file, name = tostring(file), icon = file, from = "file" } } end
    local out = A.Find("pic", "player", text)
    for _, x in ipairs(out) do x.id = x.icon end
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
local here = { where = "world", party = "solo", level = 0, zone = "" }
function A.LookAround()
    local ok, _, kind = pcall(_G.GetInstanceInfo or error)
    kind = ok and ns.Plain(kind) or nil
    local where = kind == "party" and "dungeon" or kind == "raid" and "raid" or (kind == "pvp" or kind == "arena") and "pvp" or "world"
    local party = IsInRaid() and "raid" or IsInGroup() and "group" or "solo"
    local okR, role = pcall(_G.UnitGroupRolesAssigned or error, "player")
    role = okR and ns.Plain(role) or nil
    role = role == "TANK" and "tank" or role == "HEALER" and "healer" or role == "DAMAGER" and "damage" or nil
    local level = tonumber(ask(_G, "UnitLevel", "player")) or 0
    -- the zone, the part of it and the instance, folded, each between bars
    local zone = "|"
    for _, fn in ipairs({ "GetRealZoneText", "GetSubZoneText", "GetMinimapZoneText" }) do zone = zone .. ns.Fold(ask(_G, fn) or "") .. "|" end
    local moved = here.where ~= where or here.party ~= party or here.role ~= role or here.level ~= level or here.zone ~= zone
    here.where, here.party, here.role, here.level, here.zone = where, party, role, level, zone
    return moved
end
function A.Place() return here.where end
-- Whether one of the names in text (a comma between them) is the zone or the part of it one is in.
function A.InZone(text)
    for name in text:gmatch("[^,;]+") do
        name = ns.Fold(name:match("^%s*(.-)%s*$"))
        if name ~= "" and here.zone:find("|" .. name .. "|", 1, true) then return true end
    end
    return false
end
-- Whether an aura is loaded: the played character's, switched on with its group, and here is where it belongs. Without a role set every
-- role counts. Being in a fight is not part of it: that only shows and hides (Gear/AuraShow.lua).
function A.Loaded(a)
    if a.off or not A.Mine(a) then return false end
    local g = a.group and A.Group(a.group)
    if g and g.off then return false end
    if a.where ~= "all" and a.where ~= here.where then return false end
    if a.party ~= "any" and a.party ~= here.party then return false end
    if a.lvMin and here.level < a.lvMin or a.lvMax and here.level > a.lvMax then return false end
    if a.zone and not A.InZone(a.zone) then return false end
    if a.needs and not A.CastSpell({ spell = a.needs }) then return false end
    return a.role == "all" or here.role == nil or a.role == here.role
end
-- What the auras' conditions ask for: the group or the role, the zone, the level.
function A.NeedsPlace()
    local group, zone, level = false, false, false
    for _, a in ipairs(A.List()) do
        group = group or a.where ~= "all" or a.party ~= "any" or a.role ~= "all"
        zone, level = zone or a.zone ~= nil, level or a.lvMin ~= nil or a.lvMax ~= nil
    end
    return group, zone, level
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
        if first then n.x, n.y, n.anchor, n.anchorTo = first.x, first.y, first.anchor, first.anchorTo end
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
    changed(nil, key == "shut")
    return true
end
-- Moves a whole group: the start of a row, else each of its auras.
function A.MoveGroup(id, dx, dy)
    local g = A.Group(id)
    if not g then return end
    local m, _, at = {}, A.Group(id)
    for k, v in pairs(g) do m[k] = v end
    m.x, m.y = clamp(g.x + dx, -LIM.place, LIM.place, 0), clamp(g.y + dy, -LIM.place, LIM.place, 0)
    A.Groups()[at] = m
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
        local n, why = A.AddGroup(g.name, { way = g.way, gap = g.gap, wrap = g.wrap, scale = g.scale, fade = g.fade, anchor = g.anchor, anchorTo = g.anchorTo,
            x = g.x + 20, y = g.y - 20, off = g.off })
        if not n then return nil, why end
        for _, a in ipairs(members) do
            local c = A.Copy(a.id)
            if c then A.Set(c.id, "group", n.id) end
        end
        return n
    end)
end
-- Whether a group stands among the loaded ones in the page's list: one of its auras is loaded, or it is empty and on.
function A.GroupLoaded(g)
    local members = A.Members(g.id)
    for _, a in ipairs(members) do if A.Loaded(a) then return true end end
    return #members == 0 and not g.off
end
-- An aura or a group one step up (-1) or down (1) among its neighbours: those the page shows beside it (auras outside groups and the groups
-- stand apart by being loaded or not). The ones in between keep their order.
function A.Shift(id, step, group)
    local list = group and A.Groups() or A.List()
    local me, i
    if group then me, i = A.Group(id) else me, i = A.Get(id) end
    if not me then return false end
    local function beside(x)
        if group then return A.GroupLoaded(x) == A.GroupLoaded(me) end
        return x.group == me.group and (me.group ~= nil or A.Loaded(x) == A.Loaded(me))
    end
    local k = i + step
    while list[k] and not beside(list[k]) do k = k + step end
    if not list[k] then return false end
    table.insert(list, k, table.remove(list, i))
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
