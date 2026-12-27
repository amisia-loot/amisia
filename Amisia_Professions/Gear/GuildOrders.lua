-- Amisia guild orders (F-231, D-164, docs/specs/2026-11-23-gildenauftraege.md): a member asks the guild to craft a recipe
-- ("Gildenauftrag", never "Handwerksauftrag": that is the game's Merchant's Favor), a member who knows it accepts, says done,
-- and the requester closes it once received. Amisia only passes the word: no gold, trade or mail.
-- The requester's client is the one source: it keeps its own orders (AmisiaDB.orders.own, at most 5 open) and tells the guild
-- every change as OA (GUILD, a new revision; per order id, at most every 2 s), once 20-60 s after login (low) and by whisper
-- as the answer to OQ. A crafter's step goes to the requester only (OT by whisper: T accept, R give back, D done); the
-- requester takes the first T of an open order, a later one gets the order's state back. The crafter needs the requester
-- online. OQ: every client asks the guild once 30-60 s after login (low); requesters with orders answer by whisper (0-10 s).
-- Trust: only members of the own guild by the roster; the requester is the server's sender, never a field; an OA changes only
-- its sender's orders; an OT only an own order of the receiver. Caps: 5 open per requester, 100 heard in all (the oldest
-- falls), note 60 bytes without bar or control characters, count 1-20; an order of a recipe the profession data lacks is
-- dropped once that data is built (never built for it, D-28). An order unchanged for 14 days closes; one not heard for 14 days falls out.
-- Like the recipe exchange (D-12, F-035): nothing in the chat lockdown or a battleground; inside an instance it waits until 5-15 s after the way out. Combat holds nothing back.
-- OR (F-382, D-293): after an OQ the members also tell the guild the orders they heard whose requester is offline, 3-25 s later and only what nobody
-- else told since; whoever knows such an order is closed answers with an X. A relayed state never outweighs what the requester says itself.
-- gone = { [requester] = { [id] = when it closed } } (14 days, 100), heard entries told by another member carry via = its name.
-- AmisiaDB.orders = { v = 1, own = { [id] = { rev, spell, item, n, mats, state, by, at, changed, note } },
-- heard = { [sender] = { [id] = { rev, spell, item, n, mats, state, by, at, changed, note, seen } } } }
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local GO = {}
ns.GuildOrders = GO

-- the caps and times; a table so a test can lower one
local LIM = {
    ownMax = 5,
    perSender = 5,
    heardMax = 100,
    nMax = 20,
    noteBytes = 60,
    sayBytes = 210,
    days = 14,
    closedKeep = 3 * 86400,
    revMax = 999999,
    ageMax = 99999999,
    chatHour = 6,
    gapOA = 2.1, gapOT = 3.1,
    announceMin = 20, announceSpread = 40,
    askMin = 30, askSpread = 30,
    answerJitter = 10,
    answersMax = 20,
    backGap = 30,
    closedMax = 5,
    askedFor = 120,
    outWait = 5, outSpread = 10,
    loginLine = 110,        -- after the question (30-60 s), the wait for the relay (3-25 s) and its up to 20 messages
    loginLate = 120,
    relayMin = 3, relaySpread = 22,
    relayMax = 20,          -- orders one member passes on per round, and at most kept from one member
    relayDrop = 180,        -- seconds a requester is back online after which what others told of it falls: it spoke for itself
    relayGap = 60,         -- seconds between two rounds of one member
    goneMax = 100, gonePer = 20,
    killMinute = 10,        -- deletions of one officer taken in a minute
    tick = 1,
    sweep = 60,
}
GO.LIM = LIM

GO.MATS = { "B", "H", "A" }
GO.MAT_NAMES = { B = L["bringe ich mit"], H = L["vom Hersteller"], A = L["nach Absprache"] }
-- the same as others read it in a requester's order
local MAT_THEIRS = { B = L["bringt der Auftraggeber"], H = GO.MAT_NAMES.H, A = GO.MAT_NAMES.A }
function GO.MatText(o, own) return L["Material: %s"]:format((own and GO.MAT_NAMES or MAT_THEIRS)[o.mats] or "?") end
local VALID_MAT = { B = true, H = true, A = true }
local VALID_STATE = { O = true, T = true, D = true, X = true }

local function now() return math.floor(time()) end
local function whole(v, lo, hi) return ns.Int(v, lo or 0, hi or 1e10) end
local function validName(v) return type(v) == "string" and v ~= "" and #v <= 48 and not v:find("[%c,:|%d]") end
local function validNote(v) return type(v) == "string" and v ~= "" and #v <= LIM.noteBytes and not v:find("[%c|]") end
local function validId(v) return type(v) == "string" and #v == 4 and v:match("^%x+$") ~= nil end

local function changed()
    ns.FireSoon("GUILD_ORDERS")
end

local function on() return ns.Get("orders.on") ~= false end

-- The saved table
local function store(create)
    if type(AmisiaDB) ~= "table" then return nil end
    local o = AmisiaDB.orders
    if type(o) ~= "table" then
        if not create then return nil end
        o = { v = 1, own = {}, heard = {} }
        AmisiaDB.orders = o
    end
    if type(o.own) ~= "table" then o.own = {} end
    if type(o.heard) ~= "table" then o.heard = {} end
    return o
end
GO._store = store

local function myName() return ns.UnitFullName and ns.UnitFullName("player") or nil end

-- Texts
-- A note as the player typed it: no codes, bars or control characters, single spaces, at most 60 bytes (never inside a character); nil when nothing is left.
function GO.CleanNote(text)
    if type(text) ~= "string" then return nil end
    text = ns.StripCodes(text):gsub("[%c]", " "):gsub("%s+", " ")
    return ns.CleanNote(text, LIM.noteBytes)
end

local function itemOf(o)
    local Pr = ns.Prof
    if Pr and ns.DataLoaded("PROFESSIONS") then
        local r = Pr.Recipe(o.spell)
        if r and (r.item or 0) > 0 then return r.item end
    end
    return tonumber(o.item) or 0
end
GO.ItemOf = itemOf

function GO.ItemText(o)
    local item = itemOf(o)
    if item > 0 and C_Item and C_Item.GetItemInfo then
        local ok, name, link = pcall(C_Item.GetItemInfo, item)
        link = ok and ns.Plain(link) or nil
        if type(link) == "string" and link ~= "" then return link end
        name = ok and ns.Plain(name) or nil
        if type(name) == "string" and name ~= "" then return "[" .. name .. "]" end
    end
    local Pr = ns.Prof
    local name = Pr and Pr.SpellName and Pr.SpellName(o.spell)
    return "[" .. (name or L["Rezept %s"]:format(tostring(o.spell))) .. "]"
end

function GO.What(o) return ("%dx %s"):format(o.n or 1, GO.ItemText(o)) end

GO.AgeText = ns.AgeText

-- Who of the own characters knows a recipe
-- The own characters of this guild (the current one first), from the account's list.
local function ownNames()
    local me = myName()
    local out, seen = {}, {}
    if me then
        out[1] = me
        seen[me] = true
    end
    local list = ns.GuildCharsOwn and ns.GuildCharsOwn() or {}
    for _, c in ipairs(list) do
        if not seen[c.name] then
            out[#out + 1] = c.name
            seen[c.name] = true
        end
    end
    return out
end

function GO.Crafter(spell)
    local p = type(AmisiaDB) == "table" and AmisiaDB.prof
    local chars = type(p) == "table" and type(p.chars) == "table" and p.chars or nil
    if not chars then return nil end
    for _, name in ipairs(ownNames()) do
        local c = chars[name]
        if type(c) == "table" then
            for _, s in pairs(c) do
                if type(s) == "table" and type(s.known) == "table" and s.known[spell] == true then return name end
            end
        end
    end
    return nil
end

local function isOwn(name)
    for _, n in ipairs(ownNames()) do
        if ns.SameName(n, name) then return true end
    end
    return false
end

-- A guild member as the roster has it: { name, class, online }; nil when not in the roster. While the roster cannot be read, the name counts as online.
local function member(name)
    local m, why = ns.GuildMember(name)
    if m then return { name = m.name, class = m.class ~= "" and m.class or nil, online = m.online ~= false } end
    if why == "unknown" then return { name = name, online = true } end
    return nil
end

-- When anything may go: the feature on, messages, a guild, no lockdown; never in a battleground or inside an instance, and 5 to 15 s after leaving one (D-12)
-- A fraction 0 to 1 from the own name and the clock: the spreads after the login and the way out without math.random (the other timers keep their random numbers, as GuildCalls.lua)
local function spread(salt)
    local n = math.floor((GetTime() or 0) * 1000) + (salt or 0)
    local me = myName() or ""
    for i = 1, #me do n = n + me:byte(i) * i end
    return (n % 1000) / 1000
end

local function inside()
    if type(IsInInstance) == "function" and ns.Plain((IsInInstance())) == true then return true end
    local _, kind = GetInstanceInfo()
    kind = ns.Plain(kind)
    if kind ~= nil and kind ~= "none" then return true end
    return ns.InBattlefield and ns.InBattlefield() or false
end
local wasInside, outAt = false, nil
local function away()
    if inside() then
        wasInside, outAt = true, nil
        return true
    end
    if wasInside then
        wasInside = false
        outAt = GetTime() + LIM.outWait + spread(7) * LIM.outSpread
    end
    if outAt and GetTime() >= outAt then outAt = nil end
    return outAt ~= nil
end
ns.OnEvent("PLAYER_ENTERING_WORLD", function() away() end)
ns.OnEvent("ZONE_CHANGED_NEW_AREA", function() away() end)

function GO.CanTalk()
    local out = away()
    if not AmisiaDB or not on() then return false end
    if not ns.CommAvailable() or not ns.InGuild() then return false end
    if ns.CommHeld() then return false end
    return not out
end
local canTalk = function() return GO.CanTalk() end

-- The own orders
local due = {}
local sentAt = {}
local answers = {}
local backs = {}
-- F-373: what crafting an order's recipe gives the own character that knows it: "orange" (a skill point for sure), "yellow", "green", or nil
-- (none, or the profession data is not built).
local GAIN = { orange = 1, yellow = 2, green = 3 }
function GO.Gain(spell, name)
    local Pr = ns.Prof
    local r = Pr and ns.DataLoaded("PROFESSIONS") and Pr.Recipe(spell)
    if not r or not name then return nil end
    local rank
    if name == myName() then
        rank = Pr.Rank(r.skill)
    else
        local p = AmisiaDB and AmisiaDB.prof
        local c = type(p) == "table" and type(p.chars) == "table" and p.chars[name]
        local s = type(c) == "table" and c[r.skill]
        rank = type(s) == "table" and tonumber(s.rank) or nil
    end
    local d = rank and Pr.Difficulty(r, rank, true)
    return GAIN[d] and d or nil
end

local backAt = {}
local askedAt = {}
local owedOT = {}
local otAt = {}
local asked = {}

-- The own orders of the logged-in character (AmisiaDB is per account: each order names its owner, so a twink never sends, steps on or receives another own character's orders).
local function ownList()
    local o = store(false)
    local me = myName()
    local out = {}
    if not o or not me then return out end
    for id, e in pairs(o.own) do
        if type(e) == "table" and e.owner == me then out[id] = e end
    end
    return out
end

local function openCount()
    local n = 0
    for _, e in pairs(ownList()) do
        if type(e) == "table" and e.state ~= "X" then n = n + 1 end
    end
    return n
end
GO.OpenCount = openCount

function GO.Fields(id, e)
    local age = math.max(0, math.min(LIM.ageMax, now() - (e.at or now())))
    return { id, tostring(e.rev), tostring(e.spell), tostring(e.n), e.mats, e.state, e.by or "-", tostring(age),
        e.note or "-", tostring(tonumber(e.item) or 0) }
end

-- An order unknown here, told as closed: only the id and the X count for the receiver.
function GO.GoneFields(id) return { id, "1", "1", "1", "B", "X", "-", "0", "-", "0" } end

local function newId(list)
    for _ = 1, 50 do
        local id = ("%04x"):format(math.random(0, 65535))
        if not list[id] then return id end
    end
    return nil
end

local function bump(id, e)
    e.rev = e.rev % LIM.revMax + 1
    e.changed = now()
    due[id] = true
    changed()
end

-- Puts up an own order. spell: a recipe of the profession data; n 1-20; mats "B"/"H"/"A"; note (cleaned, 60 bytes). announce: also a line in the guild chat ("Suche Hersteller: 4x [Item]", only from the player's click). The id, or nil and the reason.
function GO.Create(spell, n, mats, note, announce)
    if type(AmisiaDB) ~= "table" then return nil, L["Noch nicht geladen."] end
    if not on() then return nil, L["Gildenaufträge sind aus (Einstellungen, Berufe)."] end
    if not ns.InGuild() then return nil, L["Du bist in keiner Gilde."] end
    if not ns.CommAvailable() then return nil, L["Addon-Nachrichten sind nicht verfügbar."] end
    spell = tonumber(spell)
    local Pr = ns.Prof
    local r = spell and Pr and Pr.Recipe(spell)
    if not r then return nil, L["Kein Rezept."] end
    n = tonumber(n)
    if not ns.Int(n, 1, LIM.nMax) then return nil, L["Anzahl 1 bis %d."]:format(LIM.nMax) end
    if not VALID_MAT[mats] then return nil, L["Wähle, wer das Material bringt."] end
    if openCount() >= LIM.ownMax then
        return nil, L["Du hast schon %d offene Gildenaufträge; schließe erst einen."]:format(LIM.ownMax)
    end
    local me = myName()
    if not me then return nil, L["Noch nicht geladen."] end
    local o = store(true)
    local id = newId(o.own)
    if not id then return nil, L["Noch nicht geladen."] end
    local t = now()
    o.own[id] = { owner = me, rev = 1, spell = spell, item = (r.item or 0) > 0 and r.item or nil, n = n, mats = mats, state = "O",
        at = t, changed = t, note = GO.CleanNote(note) }
    due[id] = true
    changed()
    if announce then
        ns.Say(L["Suche Hersteller: %s"]:format(GO.What(o.own[id])), "GUILD")
    end
    if not GO.CanTalk() then ns.msg(L["Dein Gildenauftrag geht an die Gilde, sobald es wieder geht."]) end
    return id
end

-- F-373: what the crafting list asks of others: its recipes no own character of this guild knows, and for the others the missing reagents that are
-- crafted and that none of them can make either. An open own order for the same recipe counts as ordered. { { recipe, n } } (n crafts, at most nMax), in the list's order.
function GO.Wanted()
    local Pr, Route = ns.Prof, ns.ProfRoute
    local out, at, open, need = {}, {}, {}, {}
    if not (Pr and Route and on() and ns.InGuild()) then return out end
    for _, e in pairs(ownList()) do
        if e.state ~= "X" then open[e.spell] = true end
    end
    local function add(r, n)
        if open[r.spell] or n < 1 then return end
        local e = at[r.spell]
        if not e then
            e = { recipe = r, n = 0 }
            at[r.spell] = e
            out[#out + 1] = e
        end
        e.n = math.min(LIM.nMax, e.n + math.ceil(n))
    end
    for _, q in ipairs(Pr.Queue()) do
        if GO.Crafter(q.recipe.spell) then
            for _, g in ipairs(Pr.Reagents(q.recipe.spell) or {}) do need[g[1]] = (need[g[1]] or 0) + g[2] * q.n end
        else
            add(q.recipe, q.n)
        end
    end
    for _, e in ipairs(next(need) and Route.ShoppingFor(need, nil) or {}) do
        if e.kind == "craft" and e.missing > 0 then
            local r = Pr.RecipeForItem(e.item, Pr.Key(e.from))
            if r and not GO.Crafter(r.spell) then add(r, e.missing / math.max(1, r.count)) end
        end
    end
    return out
end

-- Puts up one order per entry of list ({ recipe, n }) with the same material and note, at most the free places. announce: one line in the guild chat for
-- all of them. The number put up, and the reason when one was refused.
function GO.CreateAll(list, mats, note, announce)
    local made, why = {}, nil
    for _, e in ipairs(list) do
        local id
        id, why = GO.Create(e.recipe.spell, e.n, mats, note)
        if not id then break end
        made[#made + 1] = GO.What(store(false).own[id])
    end
    if announce and #made > 0 then
        local text = made[1]
        for i = 2, #made do
            if #text + #made[i] > LIM.sayBytes then
                text = text .. ", ..."
                break
            end
            text = text .. ", " .. made[i]
        end
        ns.Say(L["Suche Hersteller: %s"]:format(text), "GUILD")
    end
    return #made, why
end

-- Keeps the newest closed own orders of the character (5); older ones are forgotten once told.
local function pruneClosed()
    local o = store(false)
    if not o then return end
    local closed = {}
    for id, e in pairs(ownList()) do
        if e.state == "X" and not due[id] then closed[#closed + 1] = id end
    end
    if #closed <= LIM.closedMax then return end
    table.sort(closed, function(a, b)
        local ca, cb = o.own[a].changed or 0, o.own[b].changed or 0
        if ca ~= cb then return ca > cb end
        return a < b
    end)
    for i = LIM.closedMax + 1, #closed do o.own[closed[i]] = nil end
end

local function closeOwn(id)
    local e = ownList()[id]
    if type(e) ~= "table" or e.state == "X" then return nil end
    e.state = "X"
    bump(id, e)
    pruneClosed()
    return true
end

function GO.Withdraw(id) return closeOwn(id) end
function GO.Received(id) return closeOwn(id) end

function GO.Mine()
    local out = {}
    for id, e in pairs(ownList()) do
        if type(e) == "table" and e.state ~= "X" then
            out[#out + 1] = { id = id, spell = e.spell, item = e.item, n = e.n, mats = e.mats, state = e.state, by = e.by,
                at = e.at, note = e.note, own = true }
        end
    end
    table.sort(out, function(a, b)
        if a.at ~= b.at then return a.at < b.at end
        return a.id < b.id
    end)
    return out
end

function GO.StateText(o)
    if o.state == "T" then return L["angenommen von %s"]:format(o.by or "?") end
    if o.state == "D" then return L["fertig: %s"]:format(o.by or "?") end
    return L["offen"]
end

-- A crafter's step: OT to the requester (accept, give back, done)
local function heardList()
    local o = store(false)
    return o and o.heard or {}
end

local function heardOrder(sender, id)
    local list = heardList()
    for name, orders in pairs(list) do
        if ns.SameName(name, sender) and type(orders) == "table" and type(orders[id]) == "table" then
            return orders[id], name
        end
    end
    return nil
end
GO.Heard = heardOrder

local function mine(by) return by ~= nil and myName() ~= nil and ns.SameName(by, myName()) end
GO.IsMine = mine

function GO.StepBlocked(sender)
    if not on() then return L["Gildenaufträge sind aus (Einstellungen, Berufe)."] end
    local m = member(sender)
    if not m then return L["%s ist nicht mehr in der Gilde."]:format(sender) end
    if not m.online then return L["%s ist offline."]:format(m.name) end
    return nil
end

local function step(sender, id, act)
    local e, name = heardOrder(sender, id)
    if not e then return nil, L["Der Auftrag ist nicht mehr da."] end
    local why = GO.StepBlocked(name)
    if why then return nil, why end
    if act == "T" then
        if e.state ~= "O" then return nil, L["Schon angenommen von %s."]:format(e.by or "?") end
        if not GO.Crafter(e.spell) then return nil, L["Keiner deiner Charaktere kann das Rezept."] end
    elseif not mine(e.by) or (act == "D" and e.state ~= "T") or (act == "R" and e.state ~= "T" and e.state ~= "D") then
        return nil, L["Der Auftrag ist nicht bei dir."]
    end
    local key = name:lower() .. ":" .. id
    owedOT[key] = { to = name, id = id, act = act }
    asked[key], askedAt[key] = act, GetTime()
    if not GO.CanTalk() then ns.msg(L["Geht an %s, sobald es wieder geht."]:format(name)) end
    changed()
    return true
end

function GO.Accept(sender, id) return step(sender, id, "T") end
function GO.Done(sender, id) return step(sender, id, "D") end
function GO.GiveBack(sender, id) return step(sender, id, "R") end

function GO.Asked(sender, id)
    local key = tostring(sender):lower() .. ":" .. tostring(id)
    if asked[key] and askedAt[key] and GetTime() - askedAt[key] > LIM.askedFor then
        asked[key], askedAt[key] = nil, nil
    end
    return asked[key]
end

-- Others' orders
-- The guild's orders (heard, not closed, of roster members, never an own character): { { sender, class, online, id, spell,
-- item, n, mats, state, by, at, note, seen, crafter } }; crafter: the own character that knows the recipe. Split in "für mich"
-- (an own character knows it and it is open, or it is at the own character) and the others; both oldest first.
function GO.Others()
    local forMe, rest = {}, {}
    local Pr = ns.Prof
    local built = ns.DataLoaded("PROFESSIONS")
    for name, orders in pairs(heardList()) do
        local m = type(orders) == "table" and member(name)
        if m and not isOwn(name) then
            for id, e in pairs(orders) do
                if type(e) == "table" and e.state ~= "X" and (not built or not Pr or Pr.Recipe(e.spell)) then
                    local x = { sender = m.name, class = m.class, online = m.online, id = id, spell = e.spell, item = e.item,
                        n = e.n, mats = e.mats, state = e.state, by = e.by, at = e.at, note = e.note, seen = e.seen, via = e.via,
                        crafter = GO.Crafter(e.spell) }
                    x.gain = x.crafter and GO.Gain(e.spell, x.crafter) or nil
                    local atMe = mine(e.by)
                    if (x.crafter and e.state == "O") or atMe then forMe[#forMe + 1] = x else rest[#rest + 1] = x end
                end
            end
        end
    end
    local function order(a, b)
        if a.at ~= b.at then return a.at < b.at end
        return a.sender .. a.id < b.sender .. b.id
    end
    -- what one works on first, then what gives a skill point (sure, often, seldom), then the oldest (F-373)
    table.sort(forMe, function(a, b)
        local ma, mb = mine(a.by), mine(b.by)
        if ma ~= mb then return ma end
        local ga, gb = GAIN[a.gain] or 9, GAIN[b.gain] or 9
        if ga ~= gb then return ga < gb end
        return order(a, b)
    end)
    table.sort(rest, order)
    return forMe, rest
end

function GO.ForMeCount()
    local n = 0
    for name, orders in pairs(heardList()) do
        if type(orders) == "table" and member(name) and not isOwn(name) then
            for _, e in pairs(orders) do
                if type(e) == "table" and e.state == "O" and GO.Crafter(e.spell) then n = n + 1 end
            end
        end
    end
    return n
end

function GO.TooltipLine()
    if not on() then return nil end
    local n = GO.ForMeCount()
    if n <= 0 then return nil end
    return L["Gildenaufträge für dich: %d"]:format(n)
end

function GO.LoginLine(n)
    n = n or GO.ForMeCount()
    if n <= 0 then return nil end
    if n == 1 then return L["1 Gildenauftrag kannst du herstellen."] end
    return L["%d Gildenaufträge kannst du herstellen."]:format(n)
end

-- The chat link (F-381): a click opens the page Aufträge, at the order it names ("<id>:<requester>") or, with none, as it is.
local LINK = "addon:Amisia:order:"
local LINK_COLOUR = "|cff4fb8ff"
-- text may hold a coloured name: every colour ends inside the link
local function orderLink(text, target) return ("|H%s%s|h%s%s|r|h"):format(LINK, target or "", LINK_COLOUR, text) end
local function pageLink(target) return orderLink(L["[Berufe > Aufträge]"], target) end

function GO.OnLink(_, link)
    if type(link) ~= "string" or link:sub(1, #LINK) ~= LINK or not ns.ShowProfessions then return end
    local id, sender = link:sub(#LINK + 1):match("^(%x%x%x%x):(.+)$")
    local e = id and heardOrder(sender, id)
    if id and not (type(e) == "table" and e.state ~= "X") then
        ns.msg(L["Den Auftrag gibt es nicht mehr."])
        id = nil
    end
    ns.ShowProfessions("auftraege", id and { sender = sender, id = id } or nil)   -- l10n-ok: command word
end

do
    local reg = _G.EventRegistry
    if type(reg) == "table" and type(reg.RegisterCallback) == "function" then
        pcall(reg.RegisterCallback, reg, "SetItemRef", GO.OnLink, GO)
    end
end

local told, chatTimes = {}, {}
local function crafterLine(sender, id, e)
    if not ns.Get("orders.chat") then return end
    local key = sender:lower() .. ":" .. id
    if told[key] then return end
    local t = GetTime()
    local keep = {}
    for _, x in ipairs(chatTimes) do
        if t - x < 3600 then keep[#keep + 1] = x end
    end
    chatTimes = keep
    if #chatTimes >= LIM.chatHour then return end
    told[key] = true
    chatTimes[#chatTimes + 1] = t
    local m = member(sender)
    local target = id .. ":" .. sender
    local what = GO.What(e)
    -- an item keeps its own link (its tooltip); an enchantment has none and opens the order
    if not what:find("|H", 1, true) then what = orderLink(what, target) end
    ns.msg(("%s: %s. %s"):format(orderLink(L["Gildenauftrag von %s"]:format("|r" .. ns.ClassColored(sender, m and m.class)), target),
        what, pageLink(target)))
end

local function countOpen(orders)
    local n = 0
    for _, e in pairs(orders) do
        if type(e) == "table" and e.state ~= "X" then n = n + 1 end
    end
    return n
end

-- Which order goes first when a list is full: what another member told (F-382), then the one not heard for the longest time.
local function lastSaid(e)
    if type(e) ~= "table" then return -1e12 end
    return (e.seen or 0) - (e.via and 1e11 or 0)
end

-- Drops the order of one sender that goes first (one taken by the own character last).
local function dropSilent(orders)
    local pick, pickMine
    for id, e in pairs(orders) do
        if type(e) == "table" and e.state ~= "X" then
            local m = mine(e.by)
            local p = pick and orders[pick]
            if not p or (pickMine and not m) or (pickMine == m and (lastSaid(e) < lastSaid(p) or (lastSaid(e) == lastSaid(p) and id < pick))) then
                pick, pickMine = id, m
            end
        end
    end
    if pick then orders[pick] = nil end
end

local function dropOldest()
    local list = heardList()
    local total, oldest, oldName, oldId = 0, nil, nil, nil
    for name, orders in pairs(list) do
        for id, e in pairs(type(orders) == "table" and orders or {}) do
            total = total + 1
            local s = lastSaid(e)
            if not oldest or s < oldest or (s == oldest and name .. id < oldName .. oldId) then
                oldest, oldName, oldId = s, name, id
            end
        end
    end
    if total >= LIM.heardMax and oldName then
        list[oldName][oldId] = nil
        if next(list[oldName]) == nil then list[oldName] = nil end
        if total - 1 >= LIM.heardMax then return dropOldest() end
        return true
    end
    return false
end

-- Marks of others' orders by requester and id, { [requester] = { [id] = when } }: "gone" the closed ones (a relay by somebody who missed the end does
-- not bring them back), "killed" those an officer deleted (F-384: not even the requester's own word does, until its client heard of it).
local function markAt(kind, sender, id)
    local o = store(false)
    for name, ids in pairs(o and type(o[kind]) == "table" and o[kind] or {}) do
        if type(ids) == "table" and ns.SameName(name, sender) then return ids[id], ids end
    end
    return nil
end
local function goneAt(sender, id) return markAt("gone", sender, id) end

local function mark(kind, sender, id)
    local o = store(true)
    if not o then return end
    if type(o[kind]) ~= "table" then o[kind] = {} end
    local marks = o[kind]
    local _, ids = markAt(kind, sender, id)
    if not ids then
        ids = marks[sender] or {}
        marks[sender] = ids
    end
    ids[id] = now()
    while ns.Count(ids) > LIM.gonePer do
        local first
        for x, at in pairs(ids) do
            if not first or at < ids[first] or (at == ids[first] and x < first) then first = x end
        end
        ids[first] = nil
    end
    local total, oldName, oldId, oldAt = 0, nil, nil, nil
    for name, list in pairs(marks) do
        for x, at in pairs(list) do
            total = total + 1
            if not oldAt or at < oldAt or (at == oldAt and name .. x < oldName .. oldId) then oldName, oldId, oldAt = name, x, at end
        end
    end
    if total > LIM.goneMax then
        marks[oldName][oldId] = nil
        if next(marks[oldName]) == nil then marks[oldName] = nil end
    end
end
local function markGone(sender, id) return mark("gone", sender, id) end

-- The fields of an OA as an order, nil when one is out of its bounds.
local function parse(f)
    local e = { rev = tonumber(f[2]), spell = tonumber(f[3]), n = tonumber(f[4]), mats = f[5], state = f[6], by = f[7] ~= "-" and f[7] or nil,
        note = f[9] ~= "-" and f[9] or nil }
    local age, item = tonumber(f[8]), tonumber(f[10]) or 0
    if not validId(f[1]) or not ns.Int(e.rev, 1, LIM.revMax) or not ns.Int(e.spell, 1) or not ns.Int(e.n, 1, LIM.nMax)
        or not VALID_MAT[e.mats] or not VALID_STATE[e.state] or not ns.Int(age, 0, LIM.ageMax) then return nil end
    if (e.state == "T" or e.state == "D") and not validName(e.by) then return nil end
    if e.note ~= nil and not validNote(e.note) then return nil end
    e.item = ns.Int(item, 1, 99999999) and item or nil
    e.at = now() - age
    return e, f[1], age
end

local function drop(o, sender, id)
    o.heard[sender][id] = nil
    if next(o.heard[sender]) == nil then o.heard[sender] = nil end
end

-- A member's OA (fields checked by Comm): only the sender's orders; a revision not newer is only "seen"; X drops it; 5 open per sender, 100 in all (the oldest falls); a recipe the built profession data lacks is dropped. Returns "new", "update", "seen", "closed" or nil.
function GO.Take(sender, f)
    if not on() or type(f) ~= "table" or not validName(sender) then return nil end
    local new, id = parse(f)
    if not new then return nil end
    local st, by = new.state, new.by
    local o = store(st ~= "X")
    if not o then return nil end
    local orders = o.heard[sender]
    local e = type(orders) == "table" and orders[id] or nil
    local t = now()
    if st == "X" then
        markGone(sender, id)
        if not e then return nil end
        drop(o, sender, id)
        changed()
        return "closed"
    end
    -- deleted by an officer while the requester was away: an officer's client tells it now (F-384)
    if markAt("killed", sender, id) then
        if e then drop(o, sender, id) end
        GO.TellKill(sender, id)
        return "killed"
    end
    local _, ids = goneAt(sender, id)
    if ids then ids[id] = nil end
    -- what another member told of it gives way to the requester's own word, whatever its revision
    if e and not e.via and new.rev <= e.rev then
        e.seen = t
        return "seen"
    end
    local Pr = ns.Prof
    if ns.DataLoaded("PROFESSIONS") and Pr and not Pr.Recipe(new.spell) then return nil end
    if not e then
        -- the sender keeps to its own cap: when the list is full, what it was silent about longest is gone there
        if type(orders) == "table" and countOpen(orders) >= LIM.perSender then dropSilent(orders) end
        dropOldest()
        orders = o.heard[sender]
        if type(orders) ~= "table" then
            orders = {}
            o.heard[sender] = orders
        end
    end
    local fresh = e == nil
    e = e or {}
    wipe(e)
    for k, v in pairs(new) do e[k] = v end
    e.changed, e.seen = t, t
    orders[id] = e
    if fresh and st == "O" and GO.Crafter(e.spell) then crafterLine(sender, id, e) end
    local key = sender:lower() .. ":" .. id
    if asked[key] == "T" and st ~= "O" and not mine(by) then
        ns.msg(L["Schon angenommen von %s: %s."]:format(by or "?", GO.What(e)))
        asked[key] = nil
    end
    changed()
    return fresh and "new" or "update"
end

ns.CommOn("OA", function(sender, f, chan)
    if chan ~= "GUILD" and chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if ok and not isOwn(name) then GO.Take(name, f) end
    end)
end)

-- Passing on (F-382). heardNow: what was told of an order since the last question, by "requester:id" ({ rev, x = closed }).
local relayAt, relayed, roundN = nil, -1e9, 0
local relay = {}
local heardNow = {}
local function orderKey(sender, id) return sender:lower() .. ":" .. id end

-- A member's OR about a requester who is offline: taken only while the roster says so, never for an own character, never over a state the
-- requester told itself in the same or a newer revision; seen is the time the requester last said it, so passing on never keeps an order
-- alive. A full list takes nothing. Returns "new", "update", "seen", "closed", "gone" (known as closed here) or nil.
function GO.TakeRelay(sender, f)
    if not on() or type(f) ~= "table" or not validName(sender) then return nil end
    local name = validName(f[1]) and ns.TrustName(f[1])
    if not name or isOwn(name) or ns.SameName(name, sender) then return nil end
    local m = member(name)
    if not m or m.online then return nil end
    local new, id, age = parse({ unpack(f, 2, 11) })
    local quiet = tonumber(f[12])
    if not new or not ns.Int(quiet, 0, LIM.days * 86400) or quiet > age + LIM.sweep then return nil end
    local key = orderKey(name, id)
    local h = heardNow[key]
    if not h or h.rev < new.rev or (h.rev == new.rev and new.state == "X") then heardNow[key] = { rev = new.rev, x = new.state == "X" } end
    local e, listed = heardOrder(name, id)
    if new.state == "X" then
        if not e or new.rev < e.rev or (new.rev == e.rev and not e.via) then return nil end
        markGone(listed, id)
        drop(store(true), listed, id)
        changed()
        return "closed"
    end
    if goneAt(name, id) then
        local waiting = 0
        for _, x in pairs(relay) do if x.x then waiting = waiting + 1 end end
        if waiting < LIM.relayMax then
            relay[key] = { name = name, id = id, x = new, at = GetTime() + 1 + spread(13) * 5 }
        end
        return "gone"
    end
    local seen = now() - quiet
    if e and new.rev <= e.rev then
        if new.rev == e.rev and seen > (e.seen or 0) then e.seen = seen end
        return "seen"
    end
    local Pr = ns.Prof
    if ns.DataLoaded("PROFESSIONS") and Pr and not Pr.Recipe(new.spell) then return nil end
    local o = store(true)
    if not o then return nil end
    if not e then
        local total, from = 0, 0
        for _, orders in pairs(o.heard) do
            for _, x in pairs(orders) do
                total = total + 1
                if x.via == sender then from = from + 1 end
            end
        end
        if total >= LIM.heardMax or from >= LIM.relayMax or countOpen(type(o.heard[name]) == "table" and o.heard[name] or {}) >= LIM.perSender then return nil end
    end
    listed = listed or name
    if type(o.heard[listed]) ~= "table" then o.heard[listed] = {} end
    new.changed, new.seen, new.via = now(), seen, sender
    o.heard[listed][id] = new
    changed()
    return e and "update" or "new"
end

ns.CommOn("OR", function(sender, f, chan)
    if chan ~= "GUILD" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if ok and not isOwn(name) then GO.TakeRelay(name, f) end
    end)
end)

-- What this member can pass on now: heard orders of requesters who are offline, the newest first.
local function relayList()
    local list, t = {}, now()
    for name, orders in pairs(heardList()) do
        local m = type(orders) == "table" and not isOwn(name) and member(name)
        if m and not m.online then
            for id, e in pairs(orders) do
                if type(e) == "table" and t - (e.seen or 0) <= LIM.days * 86400 then list[#list + 1] = { name = name, id = id, at = e.at } end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.at ~= b.at then return a.at > b.at end
        return a.name .. a.id < b.name .. b.id
    end)
    return list
end

-- One message a second: the next order nobody has told since the question; of a closed one (x: the open state somebody told) its end.
local function relayNext(t)
    if relayAt and t >= relayAt then
        relayAt, relayed, roundN = nil, t, 0
        for i, x in ipairs(relayList()) do
            local key = orderKey(x.name, x.id)
            relay[key] = relay[key] or { name = x.name, id = x.id, at = t + (i - 1) * LIM.tick }
        end
    end
    local pick
    for key, x in pairs(relay) do
        if t >= x.at and (not pick or x.at < relay[pick].at or (x.at == relay[pick].at and key < pick)) then pick = key end
    end
    if not pick then return end
    local x = relay[pick]
    relay[pick] = nil
    local m = member(x.name)
    if not m or m.online then return end
    local e, was = x.x or heardOrder(x.name, x.id), heardNow[pick]
    if not e then return end
    local fields
    if x.x then
        if was and was.x then return end
        fields = GO.Fields(x.id, e)
        fields[2], fields[6], fields[7], fields[9] = tostring(math.min(LIM.revMax, e.rev + 1)), "X", "-", "-"
    else
        -- the first 20 nobody told yet: the next member goes on after them
        if (was and was.rev >= e.rev) or roundN >= LIM.relayMax then return end
        roundN = roundN + 1
        fields = GO.Fields(x.id, e)
    end
    table.insert(fields, 1, m.name)
    fields[12] = tostring(math.max(0, now() - (e.seen or now())))
    heardNow[pick] = { rev = tonumber(fields[3]), x = x.x ~= nil }
    ns.CommSend("OR", fields, "GUILD", nil, { key = "OR:" .. pick, ttl = 60, low = true, when = canTalk })
end

-- An officer deletes an order (F-384, D-294)
local owedOX = {}         -- { [key] = { name, id, at, to = the requester (by whisper) or nil (the guild) } }
local killsBy = {}        -- the times of an officer's deletions taken in the last minute

function GO.MayDelete() return on() and ns.SelfIsOfficer(true) end

-- Deletes a heard order for the whole guild; only an officer of the guild. True, or nil and why.
function GO.Delete(sender, id)
    if not GO.MayDelete() then return nil, L["Das kann nur ein Offizier."] end
    local e, name = heardOrder(sender, id)
    if not e then return nil, L["Der Auftrag ist nicht mehr da."] end
    mark("killed", name, id)
    markGone(name, id)
    drop(store(true), name, id)
    owedOX[orderKey(name, id)] = { name = name, id = id, at = GetTime() }
    if not GO.CanTalk() then ns.msg(L["Geht an %s, sobald es wieder geht."]:format(L["die Gilde"])) end
    changed()
    return true
end

-- The requester still tells a deleted order: every officer who knows of it answers by whisper, 1-6 s later.
function GO.TellKill(sender, id)
    if not GO.MayDelete() then return end
    local key = orderKey(sender, id)
    if not owedOX[key] then owedOX[key] = { name = sender, id = id, at = GetTime() + 1 + spread(19) * 5, to = sender } end
end

local killsSent = {}          -- when the own deletions went out: the others take killMinute a minute, the rest waits
local function sendKills(t)
    for i = #killsSent, 1, -1 do if t - killsSent[i] >= 65 then table.remove(killsSent, i) end end
    for key, x in pairs(owedOX) do
        if #killsSent >= LIM.killMinute then return end
        local m = member(x.name)
        if x.to and not (m and m.online) or not m or not GO.MayDelete() then
            owedOX[key] = nil
        elseif t >= x.at and ns.CommSend("OX", { m.name, x.id }, x.to and "WHISPER" or "GUILD", x.to and m.name or nil,
            { key = "OX:" .. key, ttl = 60, when = canTalk }) then
            owedOX[key] = nil
            killsSent[#killsSent + 1] = t
        end
    end
end

-- An officer's OX: closes an own order (also of another own character) and says who did it, drops a heard one and tells the crafter it was at.
-- By whisper only about an own order. Returns "own", "closed", "marked" or nil.
function GO.TakeKill(sender, f, chan)
    if not on() or type(f) ~= "table" or not validId(f[2]) then return nil end
    local name, id = validName(f[1]) and ns.TrustName(f[1]), f[2]
    if not name then return nil end
    local t = GetTime()
    local times = {}
    for _, at in ipairs(killsBy[sender] or {}) do if t - at < 60 then times[#times + 1] = at end end
    killsBy[sender] = times
    if #times >= LIM.killMinute then return nil end
    times[#times + 1] = t
    if isOwn(name) then
        local o = store(false)
        local e = o and o.own[id]
        if type(e) ~= "table" or not ns.SameName(e.owner, name) or e.state == "X" then return nil end
        ns.msg(L["%s hat deinen Gildenauftrag gelöscht: %s."]:format(sender, GO.What(e)))
        e.state = "X"
        bump(id, e)
        return "own"
    end
    if chan ~= "GUILD" or not member(name) then return nil end
    mark("killed", name, id)
    markGone(name, id)
    local e, listed = heardOrder(name, id)
    if not e then return "marked" end
    if mine(e.by) then ns.msg(L["%s hat den Gildenauftrag von %s gelöscht: %s."]:format(sender, listed, GO.What(e))) end
    drop(store(true), listed, id)
    changed()
    return "closed"
end

ns.CommOn("OX", function(sender, f, chan)
    if chan ~= "GUILD" and chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "officer", function(ok)
        if ok and not isOwn(name) then GO.TakeKill(name, f, chan) end
    end)
end)

-- A crafter's step on an own order: only by whisper, only from a member, only an own open order; the first T wins (the crafter is the sender); R and D only from that crafter. A step that does not fit gets the order's state back by whisper. Returns whether the order changed.
function GO.TakeStep(sender, f)
    if not on() or type(f) ~= "table" then return false end
    local id, act = f[1], f[2]
    local e = ownList()[id]
    local function back()
        local key = sender:lower() .. ":" .. id
        local t = GetTime()
        if (not backAt[key] or t - backAt[key] >= LIM.backGap) and ns.Count(backs) < LIM.answersMax then
            backs[key], backAt[key] = { to = sender, id = id }, t
        end
        return false
    end
    -- an order this character no longer has (closed more than closedKeep ago): the crafter is told it is closed, else it stays on his list
    if type(e) ~= "table" then
        if not validId(id) then return false end
        return back()
    end
    if e.state == "X" then return back() end
    if act == "T" then
        if e.state ~= "O" then return back() end
        e.state, e.by = "T", sender
        bump(id, e)
        ns.msg(L["%s hat deinen Gildenauftrag angenommen: %s."]:format(sender, GO.What(e)))
        return true
    end
    if not (e.by and e.by:lower() == sender:lower()) then return back() end
    if act == "D" then
        if e.state ~= "T" then return back() end
        e.state = "D"
        bump(id, e)
        ns.msg(L["%s: %s ist fertig."]:format(sender, GO.What(e)))
        return true
    end
    e.state, e.by = "O", nil
    bump(id, e)
    return true
end

ns.CommOn("OT", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if ok then GO.TakeStep(name, f) end
    end)
end)

local function hasOwn()
    local t = now()
    for _, e in pairs(ownList()) do
        if type(e) == "table" and (e.state ~= "X" or t - (e.changed or 0) <= LIM.closedKeep) then return true end
    end
    return false
end

ns.CommOn("OQ", function(sender, f, chan)
    if chan ~= "GUILD" then return end
    local name = ns.TrustName(sender)
    if not name then return end
    ns.TrustWait(name, "member", function(ok)
        if not ok or not on() then return end
        ns.RequestGuildRoster()
        -- what others ordered and cannot say themselves now (F-382); a round of one's own at most every relayGap
        if not relayAt then
            heardNow = {}
            local t = GetTime()
            if #relayList() > 0 then relayAt = math.max(t, relayed + LIM.relayGap) + LIM.relayMin + spread(17) * LIM.relaySpread end
        end
        if not hasOwn() then return end
        if ns.Count(answers) >= LIM.answersMax then return end
        answers[name:lower()] = name
    end)
end)

-- The clock: what waits goes, the expiry
local lastSweep = -1e9
local askAt

local backSince = {}       -- since when a requester is seen online

-- Closes own orders unchanged for 14 days, forgets closed ones after 3 days and heard ones not heard for 14.
function GO.Sweep()
    local o = store(false)
    if not o then return end
    local t, limit, any = now(), LIM.days * 86400, false
    for name, orders in pairs(o.heard) do
        local m, low = member(name), name:lower()
        backSince[low] = m and m.online and (backSince[low] or t) or nil
        if backSince[low] and t - backSince[low] >= LIM.relayDrop then
            for id, e in pairs(type(orders) == "table" and orders or {}) do
                if type(e) == "table" and e.via then
                    orders[id] = nil
                    any = true
                end
            end
        end
    end
    for id, e in pairs(o.own) do
        if type(e) ~= "table" then
            o.own[id] = nil
        elseif e.state ~= "X" and t - (e.changed or 0) > limit then
            e.state = "X"
            bump(id, e)
            any = true
        elseif e.state == "X" and t - (e.changed or 0) > LIM.closedKeep and not due[id] then
            o.own[id] = nil
            any = true
        end
    end
    for name, orders in pairs(o.heard) do
        if type(orders) == "table" then
            for id, e in pairs(orders) do
                if type(e) ~= "table" or t - (e.seen or 0) > limit then
                    orders[id] = nil
                    any = true
                end
            end
        end
        if type(orders) ~= "table" or next(orders) == nil then o.heard[name] = nil end
    end
    for _, marks in ipairs({ type(o.gone) == "table" and o.gone or {}, type(o.killed) == "table" and o.killed or {} }) do
        for name, ids in pairs(marks) do
            for id, at in pairs(ids) do
                if t - at > limit then ids[id] = nil end
            end
            if next(ids) == nil then marks[name] = nil end
        end
    end
    pruneClosed()
    if any then changed() end
end

local function tick()
    local t = GetTime()
    if t - lastSweep >= LIM.sweep then
        lastSweep = t
        GO.Sweep()
    end
    if not next(due) and not next(answers) and not next(backs) and not next(owedOT) and not askAt and not relayAt and not next(relay) and not next(owedOX) then return end
    if not canTalk() then return end
    sendKills(t)
    relayNext(t)
    if askAt and t >= askAt then
        askAt = nil
        ns.RequestGuildRoster()
        -- the own list after the answers: what is outdated here gets its end told by those who know it (F-382)
        heardNow = {}
        if #relayList() > 0 then relayAt = t + LIM.relayMin + LIM.relaySpread + 2 end
        ns.CommSend("OQ", { ("%04x"):format(math.floor(t * 1000) % 65536) }, "GUILD", nil, { key = "OQ", ttl = 60, low = true })
    end
    local own = ownList()
    for id in pairs(due) do
        local e = own[id]
        if type(e) ~= "table" then
            due[id] = nil
        elseif not sentAt[id] or t - sentAt[id] >= LIM.gapOA then
            if ns.CommSend("OA", GO.Fields(id, e), "GUILD", nil, { key = "OA:" .. id, ttl = 60, low = due[id] == "low" or nil }) then
                sentAt[id] = t
                due[id] = nil
            end
        end
    end
    for low, name in pairs(answers) do
        answers[low] = nil
        local m = member(name)
        if m and m.online then
            local tt = now()
            for id, e in pairs(own) do
                if type(e) == "table" and (e.state ~= "X" or tt - (e.changed or 0) <= LIM.closedKeep) then
                    -- a state that changed while the answer waits is told by its own OA, not by this one
                    local rev = e.rev
                    ns.CommSend("OA", GO.Fields(id, e), "WHISPER", m.name, { key = "OA:W:" .. low .. ":" .. id,
                        jitter = LIM.answerJitter, ttl = 60, low = true, when = function() return canTalk() and e.rev == rev end })
                end
            end
        end
    end
    for key, b in pairs(backs) do
        backs[key] = nil
        local m, e = member(b.to), own[b.id]
        if m and m.online then
            ns.CommSend("OA", type(e) == "table" and GO.Fields(b.id, e) or GO.GoneFields(b.id), "WHISPER", m.name, { key = "OA:W:" .. key, ttl = 60, when = canTalk })
        end
    end
    for key, s in pairs(owedOT) do
        local m = member(s.to)
        if not m or not m.online then
            owedOT[key] = nil
            asked[key] = nil
            ns.msg(L["%s ist offline."]:format(s.to))
            changed()
        elseif not otAt[key] or t - otAt[key] >= LIM.gapOT then
            if ns.CommSend("OT", { s.id, s.act }, "WHISPER", m.name, { key = "OT:" .. key, ttl = 60 }) then
                otAt[key] = t
                owedOT[key] = nil
            end
        end
    end
end
GO.Tick = tick
C_Timer.NewTicker(LIM.tick, ns.Perf.Wrap("Ticker GuildOrders", tick))

-- After the login (and a /reload): the own orders once to the guild (20-60 s, low), the question (30-60 s, low, from the ticker once it may); the login line once per session (not after a /reload).
ns.OnEvent("PLAYER_LOGIN", function()
    askAt = GetTime() + LIM.askMin + spread(3) * LIM.askSpread
    C_Timer.After(LIM.announceMin + spread(11) * LIM.announceSpread, function()
        for id, e in pairs(ownList()) do
            if type(e) == "table" and not due[id] and (e.state ~= "X" or now() - (e.changed or 0) <= LIM.closedKeep) then
                due[id] = "low"
            end
        end
    end)
end)
local entered = false
ns.OnEvent("PLAYER_ENTERING_WORLD", function(_, isReload)
    if entered then return end
    entered = true
    if ns.Plain(isReload) == true then return end
    local said = {}
    -- late: only the orders passed on that came in after the first line (many logins at once); one heard live has its own line
    local function say(late)
        if not on() or not ns.Get("orders.login") then return end
        local n = 0
        for _, x in ipairs((GO.Others())) do
            local key = orderKey(x.sender, x.id)
            if x.state == "O" and x.crafter and not said[key] and (x.via or not late) then n = n + 1 end
            said[key] = true
        end
        local line = GO.LoginLine(n)
        if line then ns.msg(line .. " " .. pageLink()) end
    end
    C_Timer.After(LIM.loginLine, function() say(false) end)
    C_Timer.After(LIM.loginLine + LIM.loginLate, function() say(true) end)
end)

function GO.Check()
    if not ns.DataLoaded("PROFESSIONS") or not ns.Prof then return end
    local any = false
    for name, orders in pairs(heardList()) do
        for id, e in pairs(type(orders) == "table" and orders or {}) do
            if type(e) == "table" and not ns.Prof.Recipe(e.spell) then
                orders[id] = nil
                any = true
            end
        end
        if type(orders) == "table" and next(orders) == nil then heardList()[name] = nil end
    end
    if any then changed() end
end

-- /amisia auftraege
function GO.PrintOwn()
    local list = GO.Mine()
    if #list == 0 then
        ns.msg(L["Keine eigenen Gildenaufträge."])
    else
        for _, o in ipairs(list) do ns.msg(("%s: %s"):format(GO.What(o), GO.StateText(o))) end
    end
    local line = GO.LoginLine()
    if line then ns.msg(line) end
end

-- l10n-ok: the German command words
ns.RegisterSlash("auftraege", { en = "orders", aliases = { "aufträge", "auftrag" }, desc = L["Gildenaufträge: Herstellwünsche an die Gilde"],   -- l10n-ok: command words
    forever = true, run = function()
        if ns.ShowProfessions and ns.Prof and ns.Prof.Available() then
            ns.ShowProfessions("auftraege")
        else
            GO.PrintOwn()
        end
    end })

-- On load: AmisiaDB.orders checked
local function cleanEntry(e, heard)
    if type(e) ~= "table" then return nil end
    if not ns.Int(e.rev, 1, LIM.revMax) or not ns.Int(e.spell, 1) or not ns.Int(e.n, 1, LIM.nMax) then return nil end
    if not VALID_MAT[e.mats] or not VALID_STATE[e.state] or not whole(e.at) or not whole(e.changed) then return nil end
    if heard and (e.state == "X" or not whole(e.seen)) then return nil end
    if e.state == "T" or e.state == "D" then
        if not validName(e.by) then return nil end
    elseif e.state == "O" then
        e.by = nil
    elseif e.by ~= nil and not validName(e.by) then
        e.by = nil
    end
    if e.note ~= nil and not validNote(e.note) then e.note = nil end
    if e.item ~= nil and not (ns.Int(e.item, 1, 99999999)) then e.item = nil end
    if not heard and not validName(e.owner) then return nil end
    local keep = { owner = not heard or nil, rev = true, spell = true, item = true, n = true, mats = true, state = true, by = true, at = true,
        changed = true, note = true, seen = heard or nil, via = heard and validName(e.via) or nil }
    for k in pairs(e) do
        if not keep[k] then e[k] = nil end
    end
    return e
end

function ns.GuildOrdersLoaded(root)
    local o = type(root) == "table" and root.orders
    if o == nil then return end
    if type(o) ~= "table" then
        root.orders = nil
        return
    end
    local t, limit = now(), LIM.days * 86400
    local own, open, closed = {}, {}, {}
    for id, e in pairs(type(o.own) == "table" and o.own or {}) do
        e = validId(id) and cleanEntry(e, false)
        if e and (e.state ~= "X" or t - e.changed <= LIM.closedKeep) then
            own[id] = e
            local list = e.state ~= "X" and open or closed
            list[e.owner] = list[e.owner] or {}
            table.insert(list[e.owner], id)
        end
    end
    local function newest(lists, key)
        for _, ids in pairs(lists) do
            if #ids > LIM.ownMax then
                table.sort(ids, function(a, b)
                    if own[a][key] ~= own[b][key] then return own[a][key] > own[b][key] end
                    return a < b
                end)
                for i = LIM.ownMax + 1, #ids do own[ids[i]] = nil end
            end
        end
    end
    newest(open, "at")
    newest(closed, "changed")
    local heard, all = {}, {}
    for name, orders in pairs(type(o.heard) == "table" and o.heard or {}) do
        if validName(name) and type(orders) == "table" then
            local list, n = {}, {}
            for id, e in pairs(orders) do
                e = validId(id) and cleanEntry(e, true)
                if e and t - e.seen <= limit then n[#n + 1] = { id = id, e = e } end
            end
            table.sort(n, function(a, b)
                if a.e.seen ~= b.e.seen then return a.e.seen > b.e.seen end
                return a.id < b.id
            end)
            for i = 1, math.min(#n, LIM.perSender) do
                list[n[i].id] = n[i].e
                all[#all + 1] = { name = name, id = n[i].id, seen = n[i].e.seen }
            end
            if next(list) then heard[name] = list end
        end
    end
    if #all > LIM.heardMax then
        table.sort(all, function(a, b)
            if a.seen ~= b.seen then return a.seen > b.seen end
            return a.name .. a.id < b.name .. b.id
        end)
        for i = LIM.heardMax + 1, #all do
            local x = all[i]
            heard[x.name][x.id] = nil
            if next(heard[x.name]) == nil then heard[x.name] = nil end
        end
    end
    local function marks(kind)
        local out, n = {}, 0
        for name, ids in pairs(type(o[kind]) == "table" and o[kind] or {}) do
            for id, at in pairs(validName(name) and type(ids) == "table" and ids or {}) do
                if n < LIM.goneMax and validId(id) and whole(at) and t - at <= limit then
                    out[name] = out[name] or {}
                    out[name][id], n = at, n + 1
                end
            end
        end
        return next(out) and out or nil
    end
    root.orders = { v = 1, own = own, heard = heard, gone = marks("gone"), killed = marks("killed") }
end

ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.GuildOrdersLoaded(AmisiaDB) end
end)

-- Settings: the section Gildenaufträge (tab Gilde)
ns.RegisterSettings{ key = "orders", label = L["Gildenaufträge"], order = 57, group = "prof", pages = { "professions" }, forever = true, items = {
    { key = "orders.on", type = "toggle", label = L["Gildenaufträge"], default = true,
      tip = L["Aufträge an die Gilde stellen und annehmen (Seite Berufe, Reiter Aufträge). Aus: Amisia sendet und nimmt keine."] },
    { key = "orders.chat", type = "toggle", label = L["Chatzeile bei neuen Aufträgen"], default = true,
      tip = L["Eine Zeile im Chat, wenn jemand aus der Gilde einen Auftrag stellt, den einer deiner Charaktere herstellen kann; einmal je Auftrag, höchstens 6 je Stunde."] },
    { key = "orders.login", type = "toggle", label = L["Aufträge beim Einloggen"], default = true,
      tip = L["Sagt beim Einloggen einmal im Chat, wie viele Aufträge der Gilde deine Charaktere herstellen können."] },
    { key = "orders.announce", type = "toggle", label = L["Im Gildenchat ankündigen"], default = false,
      tip = L["Die Vorgabe im Fenster \"Auftrag stellen\": eine Zeile \"Suche Hersteller\" im Gildenchat für Mitglieder ohne Amisia, nur mit deinem Klick."] },
} }
end)
