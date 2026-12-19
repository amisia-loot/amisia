-- The own characters (F-292, D-219, spec docs/specs/2026-12-12-charaktere.md): what Amisia keeps of each character
-- of this account that was played with the module, and the one list of them for the pages, the card and the search.
--
-- Read is only what the client says about the played character: gold, experience, rest, bags, worn gear and its
-- durability, the place; the bank while the banker's window is open, the mail while the mailbox is open. Changes are
-- gathered (LIM.delay seconds), never in combat, every value through ns.Plain and protected: what cannot be read
-- (secret, not loaded yet) leaves the old value. Nothing goes to the guild, the export or the site; only an account of
-- the player's own, paired or given a code by hand, gets it (F-305, D-229, Gear/CharLinks.lua, Gear/CharSync.lua). The
-- characters of those accounts stand in C.All too, with row.account (their account's id) and row.label (its name).
--
-- Level, item level, guild and professions (ns.AccountChars), raid IDs (ns.RaidIDsOwn) and profession cooldowns
-- (ns.ProfCooldowns.Own) are the core's and are read from there, never kept a second time; a character only the
-- core knows stands in the list too, with "-" for the rest.
--
-- AmisiaDB.chars = { v = 1, list = { [full name] = e }, gone = { [full name] = epoch } }: e = { at = epoch of the last
--   reading, guid, realm, faction = "A"/"H", race, class, level, money (copper), xp, xpMax, rested (experience),
--   resting = in an inn or a capital, zone, dur, durAvg = lowest and average durability (percent), free, slots = bag
--   places, bags, bank, worn = "item:count,..." (one entry per item), bankAt, mail = { { until, copper,
--   "item:count,..." } }, mailAt, mailMore = the mailbox held more than it showed, hidden }. At most 50 characters (the
--   latest read stay). gone: forgotten characters the core still knows; a character's next login takes it out.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local C = {}
ns.Chars = C

-- the caps and times; a table so a test can lower one
local LIM = {
    max = 50,                 -- characters kept (and forgotten names remembered)
    items = 1000,             -- different items in one text
    mails = 50,               -- letters kept (more the mailbox never shows)
    attachments = 16,         -- of one letter, where the client does not say
    delay = 5,                -- seconds changes are gathered
    tries = 3,                -- how often bags and letters that are not loaded yet are asked again
    bankDelay = 0.5,          -- after the banker opened and after a change of the bank
    mailDelay = 0.5,          -- after the mailbox's answer
    restStep = 8 * 3600,      -- the estimate of the rest: so long gives REST_GAIN of a level in an inn
    restGain = 0.05, restOut = 0.25, restMax = 1.5,
    restedFrom = 1,           -- "rested" on the card: a whole level and more
    mailSoon = 3 * 86400,     -- mail that expires within this time is marked and named at the login
    loginLine = 12,           -- seconds after entering the world
}
C.LIM = LIM

local CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true,
    WARLOCK = true, DRUID = true }

local function now() return math.floor(time()) end
local function whole(v, max) return type(v) == "number" and v >= 0 and v == math.floor(v) and v <= (max or 1e12) end
local function text(v, max)
    return type(v) == "string" and v ~= "" and #v <= max and not v:find("[%c|]") and v or nil
end
local function validName(v)
    return type(v) == "string" and v ~= "" and #v <= 48 and not v:find("[%c,:|%d]") and ns.FullName(v) == v
end
local function validGuid(v) return type(v) == "string" and #v <= 64 and v:find("^Player%-%d+%-%x+$") ~= nil and v or nil end

-- What a function of the client answers, every value plain: ok, then up to 13 values (a secret one is nil). ok is false
-- without the function, after an error and when one of the values is secret: then nothing of the answer counts.
local function ask(fn, ...)
    if type(fn) ~= "function" then return false end
    local r = { pcall(fn, ...) }
    if not r[1] then return false end
    local secret = _G.issecretvalue
    if type(secret) == "function" then
        for i = 2, 14 do
            if secret(r[i]) then return false end
        end
    end
    return true, unpack(r, 2, 14)
end
local function askNumber(fn, ...)
    local ok, v = ask(fn, ...)
    v = ok and tonumber(v) or nil
    return v and v >= 0 and v < 1e12 and math.floor(v) or nil
end

local rev = 0   -- grows with every change of what is kept
local ownRev = 0   -- and with a change of the played character alone
function C.Rev() return rev, ownRev end
local function changed(own)
    if own then ownRev = ownRev + 1 else rev = rev + 1 end
    ns.FireSoon("CHARS_CHANGED")
end

-- The characters of other accounts changed (Gear/CharLinks.lua).
function C.Touch() changed() end

function C.Me()
    local n = ns.UnitFullName("player")
    return validName(n) and n or nil
end
function C.MyRealm()
    local ok, v = ask(_G.GetRealmName)
    return ok and text(v, 64) or nil
end
function C.MyFaction()
    local ok, v = ask(_G.UnitFactionGroup, "player")
    return ok and (v == "Alliance" and "A" or v == "Horde" and "H") or nil
end
function C.MaxLevel() return askNumber(_G.GetMaxPlayerLevel) or 60 end

---------------------------------------------------------------------------
-- The saved table
---------------------------------------------------------------------------
local function root(create)
    if type(AmisiaDB) ~= "table" then return nil end
    local d = AmisiaDB.chars
    if type(d) ~= "table" then
        if not create then return nil end
        d = { v = 1, list = {} }
        AmisiaDB.chars = d
    end
    if type(d.list) ~= "table" then d.list = {} end
    return d
end
local function list() local d = root(false) return d and d.list or {} end

-- The latest by at stay, the played character always.
local function trim(t, max, atOf)
    local names, me = {}, C.Me()
    for name in pairs(t) do names[#names + 1] = name end
    if #names <= max then return end
    table.sort(names, function(a, b)
        if (a == me) ~= (b == me) then return a == me end
        local x, y = atOf(t[a]), atOf(t[b])
        if x ~= y then return x > y end
        return a < b
    end)
    for i = max + 1, #names do t[names[i]] = nil end
end

-- "item:count,..." of a list { { item, count } } in its order, the counts of one item added up.
local function pack(entries)
    local sum, order = {}, {}
    for _, x in ipairs(entries) do
        if not sum[x[1]] and #order < LIM.items then
            order[#order + 1] = x[1]
            sum[x[1]] = 0
        end
        if sum[x[1]] then sum[x[1]] = sum[x[1]] + x[2] end
    end
    for i, item in ipairs(order) do order[i] = item .. ":" .. sum[item] end
    return table.concat(order, ",")
end

local function cleanItems(v)
    if type(v) ~= "string" or #v > 20000 then return nil end
    local entries = {}
    for item, n in v:gmatch("(%d+):(%d+)") do
        item, n = tonumber(item), tonumber(n)
        if item > 0 and item < 1e9 and n > 0 and n < 1e7 then entries[#entries + 1] = { item, n } end
    end
    return pack(entries)
end

-- The fields of an entry in their bounds, in place; what is not goes, expired mail too. (Gear/CharLinks.lua checks the
-- characters of another account with it.)
function C.CleanEntry(e, t)
    e.at = math.min(e.at, t)
    e.guid = validGuid(e.guid)
    e.realm, e.zone = text(e.realm, 64), text(e.zone, 64)
    e.race = type(e.race) == "string" and #e.race <= 20 and e.race:match("^%a+$") or nil
    if e.faction ~= "A" and e.faction ~= "H" then e.faction = nil end
    if not CLASSES[e.class or ""] then e.class = nil end
    if not (whole(e.level, 99) and e.level > 0) then e.level = nil end
    for _, k in ipairs({ "money", "xp", "xpMax", "rested", "bankAt", "mailAt" }) do
        if not whole(e[k]) then e[k] = nil end
    end
    if not (e.xp and e.xpMax) then e.xp, e.xpMax, e.rested = nil, nil, nil end
    for _, k in ipairs({ "dur", "durAvg" }) do if not whole(e[k], 100) then e[k] = nil end end
    for _, k in ipairs({ "free", "slots" }) do if not whole(e[k], 999) then e[k] = nil end end
    for _, k in ipairs({ "bags", "bank", "worn" }) do e[k] = cleanItems(e[k]) end
    for _, k in ipairs({ "resting", "mailMore", "hidden" }) do e[k] = e[k] == true or nil end
    local mail
    for _, m in ipairs(type(e.mail) == "table" and e.mail or {}) do
        mail = mail or {}
        if type(m) == "table" and whole(m[1]) and m[1] > t and whole(m[2] or 0) and #mail < LIM.mails then
            mail[#mail + 1] = { m[1], m[2] or 0, cleanItems(m[3]) or "" }
        end
    end
    e.mail = type(e.mail) == "table" and (mail or {}) or nil
    return e
end

-- AmisiaDB.chars checked when Amisia loads: names, texts and numbers in their bounds, expired mail out.
function ns.CharsLoaded(db)
    local d = type(db) == "table" and db.chars
    if d == nil then return end
    if type(d) ~= "table" then db.chars = nil return end
    d.v = 1
    if d.tipOther ~= true then d.tipOther = nil end
    if type(d.list) ~= "table" then d.list = {} end
    local t = now()
    for name, e in pairs(d.list) do
        if not validName(name) or type(e) ~= "table" or not whole(e.at) then
            d.list[name] = nil
        else
            C.CleanEntry(e, t)
        end
    end
    trim(d.list, LIM.max, function(e) return e.at end)
    if d.gone ~= nil then
        if type(d.gone) ~= "table" then d.gone = nil else
            for name, at in pairs(d.gone) do
                if not validName(name) or not whole(at) then d.gone[name] = nil end
            end
            trim(d.gone, LIM.max, function(at) return at end)
            if next(d.gone) == nil then d.gone = nil end
        end
    end
    rev = rev + 1
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then ns.CharsLoaded(AmisiaDB) end
end)

---------------------------------------------------------------------------
-- Reading the played character
---------------------------------------------------------------------------
-- Each reader returns nil for "cannot be read now".

-- The items of the bags ids: { { item, count } }, the places and the free ones of the bags that take any item.
-- nil when one answer is missing or the client has not loaded every item yet (it counts fewer free places than it
-- names items).
local function readBags(ids)
    local api = _G.C_Container
    if type(api) ~= "table" then return nil end
    local out, places, free = {}, 0, 0
    for _, bag in ipairs(ids) do
        local n = askNumber(api.GetContainerNumSlots, bag)
        if not n then return nil end
        if n > 0 then
            local seen = 0
            for slot = 1, n do
                local ok, info = ask(api.GetContainerItemInfo, bag, slot)
                if not ok then return nil end
                if type(info) == "table" then
                    local item = tonumber(ns.Plain(info.itemID))
                    local count = tonumber(ns.Plain(info.stackCount))
                    if not item or not count then return nil end
                    seen = seen + 1
                    out[#out + 1] = { item, math.max(1, math.floor(count)) }
                end
            end
            local ok, left, family = ask(api.GetContainerNumFreeSlots, bag)
            left = ok and tonumber(left) or nil
            if left and seen < n - left then return nil end
            if tonumber(family) == nil or tonumber(family) == 0 then
                places, free = places + n, free + (left or n - seen)
            end
        end
    end
    return out, places, free
end

-- The bags worth counting: the backpack and the bags, then the reagent bag and the keyring (a list each) where the
-- client has them. false when an equipped bag is not loaded yet (the backpack always has places).
local function bagIds()
    local api = _G.C_Container
    if type(api) ~= "table" or (askNumber(api.GetContainerNumSlots, 0) or 0) == 0 then return false end
    local function missing(b)
        if askNumber(api.GetContainerNumSlots, b) ~= 0 or type(api.ContainerIDToInventoryID) ~= "function" then return false end
        local slot = askNumber(api.ContainerIDToInventoryID, b)
        return slot and askNumber(_G.GetInventoryItemID, "player", slot) ~= nil
    end
    local ids = {}
    for b = 0, tonumber(_G.NUM_BAG_SLOTS) or 4 do
        ids[#ids + 1] = b
        if b > 0 and missing(b) then return false end
    end
    local index = _G.Enum and Enum.BagIndex
    local function extra(key)
        local id = type(index) == "table" and index[key]
        return type(id) == "number" and id or nil
    end
    local reagent, keys = extra("ReagentBag"), extra("Keyring")
    if reagent and missing(reagent) then return false end
    return ids, { reagent }, { keys }
end

local function setOwn(e, key, v)
    if v ~= nil and e[key] ~= v then
        e[key] = v
        return true
    end
    return false
end

local function readMoney(e) return setOwn(e, "money", askNumber(_G.GetMoney)) end

local function readXp(e)
    local any = false
    local level = askNumber(_G.UnitLevel, "player")
    if level and level > 0 then any = setOwn(e, "level", level) end
    if (e.level or 0) >= C.MaxLevel() then
        if e.xp or e.xpMax or e.rested then
            e.xp, e.xpMax, e.rested = nil, nil, nil
            any = true
        end
        return any
    end
    local xp, max = askNumber(_G.UnitXP, "player"), askNumber(_G.UnitXPMax, "player")
    if not xp or not max or max <= 0 then return any end
    -- no rest: the client answers nothing
    local ok, rested = ask(_G.GetXPExhaustion)
    if setOwn(e, "xp", xp) then any = true end
    if setOwn(e, "xpMax", max) then any = true end
    if ok and setOwn(e, "rested", math.max(0, math.floor(tonumber(rested) or 0))) then any = true end
    return any
end

local function readPlace(e)
    local any = false
    local ok, zone = ask(_G.GetRealZoneText)
    if ok and setOwn(e, "zone", text(zone, 64)) then any = true end
    local okR, resting = ask(_G.IsResting)
    if okR and type(_G.IsResting) == "function" then
        resting = (resting == true or resting == 1) or nil
        if e.resting ~= resting then
            e.resting = resting
            any = true
        end
    end
    return any
end

-- gear was read since the last loading screen: from then on "nothing worn" is true and not an answer too early
local wornSeen = false

-- true: changed, false: the same, nil: not readable yet (readDurability too).
local function readWorn(e, leaving)
    local entries = {}
    for slot = 1, 19 do
        local okI, item = ask(_G.GetInventoryItemID, "player", slot)
        item = okI and tonumber(item) or nil
        if not item then
            local ok, link = ask(_G.GetInventoryItemLink, "player", slot)
            if not ok and not okI then return nil end
            item = ok and ns.ItemID(link) or nil
        end
        if item then entries[#entries + 1] = { item, 1 } end
    end
    if #entries == 0 and (leaving or not wornSeen) then return nil end
    wornSeen = true
    return setOwn(e, "worn", pack(entries))
end

local function readDurability(e, leaving)
    local low, cur, max
    for slot = 1, 19 do
        local ok, a, b = ask(_G.GetInventoryItemDurability, slot)
        if type(_G.GetInventoryItemDurability) == "function" and not ok then return nil end
        a, b = tonumber(a), tonumber(b)
        if a and b and b > 0 then
            local pct = math.floor(a / b * 100 + 0.5)
            low = math.min(low or 100, pct)
            cur, max = (cur or 0) + a, (max or 0) + b
        end
    end
    if not low then
        -- nothing worn that wears out
        if leaving or not wornSeen then return nil end
        if not e.dur then return false end
        e.dur, e.durAvg = nil, nil
        return true
    end
    local any = setOwn(e, "dur", math.max(0, low))
    return setOwn(e, "durAvg", math.max(0, math.min(100, math.floor(cur / max * 100 + 0.5)))) or any
end

-- true: changed, false: the same, nil: not loaded yet.
local function readOwnBags(e)
    local ids, reagent, keys = bagIds()
    if not ids then return nil end
    local items, places, free = readBags(ids)
    local more = items and readBags(reagent)
    if not more then return nil end
    for _, x in ipairs(more) do items[#items + 1] = x end
    for _, x in ipairs(readBags(keys) or {}) do items[#items + 1] = x end
    local any = setOwn(e, "bags", pack(items))
    if setOwn(e, "slots", places) then any = true end
    return setOwn(e, "free", free) or any
end

-- in combat, or the client does not say
local function combat()
    local ok, on = ask(_G.InCombatLockdown)
    return not ok or (on and true or false)
end

-- The entry of the played character, made when it is new; another GUID under the same name (a new character) begins
-- afresh. Its name is no longer forgotten.
local function ownEntry()
    local me = C.Me()
    local d = me and root(true)
    if not d then return nil end
    local ok, guid = ask(_G.UnitGUID, "player")
    guid = ok and validGuid(guid) or nil
    local e = d.list[me]
    if type(e) ~= "table" or (guid and e.guid and e.guid ~= guid) then
        e = {}
        -- a renamed character: its entry moves to the new name, the core forgets the old one
        for old, x in pairs(d.list) do
            if guid and old ~= me and type(x) == "table" and x.guid == guid then
                e = x
                d.list[old] = nil
                d.gone = d.gone or {}
                d.gone[old] = now()
                local page = C.PageState and C.PageState()
                if page and page.pin == old then page.pin = me end
                break
            end
        end
        d.list[me] = e
        rev = rev + 1
    end
    if d.gone then
        d.gone[me] = nil
        if next(d.gone) == nil then d.gone = nil end
    end
    e.guid = guid or e.guid
    e.realm = C.MyRealm() or e.realm
    e.faction = C.MyFaction() or e.faction
    local okC, _, class = ask(_G.UnitClass, "player")
    if okC and CLASSES[class or ""] then e.class = class end
    local okR, _, race = ask(_G.UnitRace, "player")
    if okR and type(race) == "string" and race:find("^%a+$") and #race <= 20 then e.race = race end
    e.at = now()
    return e, d
end

local dirty = { bags = true, worn = true, dur = true, profs = true }
local due, tries = false, 0

-- Reads what changed into the entry of the played character. leaving: the logout (the client says "not resting" then
-- already: the last answer stays). Returns whether it read (false in combat or without a name).
function C.Collect(leaving)
    if combat() then return false end
    local e, d = ownEntry()
    if not e then return false end
    local any = readMoney(e)
    if readXp(e) then any = true end
    if not leaving and readPlace(e) then any = true end
    -- the gear before its durability: that is "nothing wears out" only once gear was read
    if dirty.worn then
        local got = readWorn(e, leaving)
        dirty.worn = got == nil
        if got then any = true end
    end
    if dirty.dur then
        local got = readDurability(e, leaving)
        dirty.dur = got == nil
        if got then any = true end
    end
    if dirty.bags then
        local got = readOwnBags(e)
        dirty.bags = got == nil
        if got then any = true end
    end
    if dirty.profs then
        dirty.profs = false
        ns.AccountReadProfs()
    end
    trim(d.list, LIM.max, function(x) return tonumber(x.at) or 0 end)
    if any then changed(true) end
    return true
end

-- Gathers changes: one reading LIM.delay seconds after the first; in combat the end of the fight starts it again.
local function soon(...)
    for i = 1, select("#", ...) do dirty[(select(i, ...))] = true end
    if due then return end
    due = true
    C_Timer.After(LIM.delay, function()
        due = false
        if not C.Collect() then return end
        -- bags or gear the client had not loaded: again, a few times
        local open = dirty.bags or dirty.worn or dirty.dur
        if open and tries < LIM.tries then
            tries = tries + 1
            soon()
        elseif not open then
            tries = 0
        end
    end)
end

---------------------------------------------------------------------------
-- The bank and the mailbox
---------------------------------------------------------------------------
local bankOpen, bankDue = false, false

-- Whether a tab of the bank has no places although a bag lies in it: not loaded yet (tab i is the bag in slot i of the
-- bank's own bags, as the client's bank window shows them).
local function tabMissing(ids)
    local api, index = _G.C_Container, _G.Enum and Enum.BagIndex
    local row = type(index) == "table" and index.Characterbanktab
    if type(api) ~= "table" or type(row) ~= "number" then return false end
    for i, id in ipairs(ids) do
        if askNumber(api.GetContainerNumSlots, id) == 0 and askNumber(api.GetContainerItemID, row, i) then return true end
    end
    return false
end

-- The bank's tabs into the entry, only while the banker's window is open. An empty answer while it closes says nothing.
function C.ReadBank(closing)
    if not bankOpen or combat() then return false end
    local ids = ns.BankTabs()
    if not ids or #ids == 0 or tabMissing(ids) then return false end
    local items, places = readBags(ids)
    if not items or places == 0 then return false end
    local e = ownEntry()
    if not e or (closing and #items == 0) then return false end
    e.bankAt = now()
    setOwn(e, "bank", pack(items))
    changed(true)
    return true
end
local function bankSoon()
    if bankDue or not bankOpen then return end
    bankDue = true
    C_Timer.After(LIM.bankDelay, function()
        bankDue = false
        C.ReadBank()
    end)
end
local function bankOpened()
    bankOpen = true
    bankSoon()
end
local function bankClosed()
    if not bankOpen then return end
    C.ReadBank(true)
    bankOpen = false
end
ns.OnEvent("BANKFRAME_OPENED", bankOpened)
ns.OnEvent("BANKFRAME_CLOSED", bankClosed)
-- Forever's windows tell it through the interaction manager too
ns.OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind) if ns.IsBanker(kind) then bankOpened() end end)
ns.OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(kind) if ns.IsBanker(kind) then bankClosed() end end)
ns.OnEvent("PLAYERBANKSLOTS_CHANGED", bankSoon)

-- mailSeen: the mailbox answered since it opened (before that the client knows no letter)
local mailOpen, mailSeen, mailDue, mailTries = false, false, false, 0

-- The letters the open mailbox shows: those with gold or items and without cash on delivery (an item one has to pay for
-- is not owned); a currency is no item. nil when the client names fewer items of a letter than it holds (not loaded yet);
-- anyway: those it names count.
function C.ReadMail(anyway)
    if not mailSeen or combat() then return false end
    local ok, shown, total = ask(_G.GetInboxNumItems)
    shown = ok and tonumber(shown) or nil
    if not shown then return false end
    local t, out = now(), {}
    local last = tonumber(_G.ATTACHMENTS_MAX_RECEIVE) or LIM.attachments
    for i = 1, math.min(shown, LIM.mails) do
        local okH, _, _, _, _, money, cod, days, held = ask(_G.GetInboxHeaderInfo, i)
        money, cod, days = tonumber(money) or 0, tonumber(cod) or 0, tonumber(days)
        if not okH or not days then return false end
        local items, named = {}, 0
        for a = 1, last do
            local okI, _, item, _, count, _, _, currency = ask(_G.GetInboxItem, i, a)
            if not okI then return false end
            item, count = tonumber(item), tonumber(count)
            if item then named = named + 1 end
            if item and item > 0 and not currency then items[#items + 1] = { item, math.max(1, count or 1) } end
        end
        if not anyway and named < (tonumber(held) or 0) then return nil end
        if cod <= 0 and (money > 0 or #items > 0) and days > 0 then
            out[#out + 1] = { t + math.floor(days * 86400), math.floor(money), pack(items) }
        end
    end
    local e = ownEntry()
    if not e then return false end
    table.sort(out, function(a, b) return a[1] < b[1] end)
    e.mail, e.mailAt = out, t
    e.mailMore = ((tonumber(total) or 0) > shown or shown > LIM.mails) or nil
    changed(true)
    return true
end
local function mailSoon()
    if mailDue or not mailSeen then return end
    mailDue = true
    C_Timer.After(LIM.mailDelay, function()
        if not mailDue then return end
        mailDue = false
        -- items the client had not loaded: again, a few times
        if C.ReadMail(mailTries >= LIM.tries) == nil then
            mailTries = mailTries + 1
            mailSoon()
        end
    end)
end
local function mailAnswer()
    if not mailOpen then return end
    mailSeen, mailTries = true, 0
    mailSoon()
end
local function mailOpened() mailOpen, mailSeen = true, false end
local function mailClosed()
    if not mailOpen then return end
    -- an answer not read yet
    if mailDue then
        mailDue = false
        C.ReadMail()
    end
    mailOpen, mailSeen = false, false
end
ns.OnEvent("MAIL_SHOW", mailOpened)
ns.OnEvent("MAIL_INBOX_UPDATE", mailAnswer)
ns.OnEvent("MAIL_CLOSED", mailClosed)

---------------------------------------------------------------------------
-- When it reads
---------------------------------------------------------------------------
local entered = false
ns.OnEvent("PLAYER_ENTERING_WORLD", function(_, isReload)
    tries = 0
    -- a loading screen leaves the banker and the mailbox behind
    bankOpen, mailOpen, mailSeen, mailDue, wornSeen = false, false, false, false, false
    soon("bags", "worn", "dur", "profs")
    if entered then return end
    entered = true
    -- the line about expiring mail once per login: a /reload says nothing again
    if ns.Plain(isReload) == true then return end
    C_Timer.After(LIM.loginLine, function()
        local line = ns.Get("chars.mailHint") and C.MailLine()
        if line then ns.msg(line) end
    end)
end)
for event, part in pairs({ PLAYER_MONEY = false, PLAYER_XP_UPDATE = false, UPDATE_EXHAUSTION = false, PLAYER_LEVEL_UP = false,
        UPDATE_INVENTORY_DURABILITY = "dur",
        SKILL_LINES_CHANGED = "profs" }) do
    ns.OnEvent(event, function() if part then soon(part) else soon() end end)
end
-- the place at once: at the logout, seconds later in an inn, the client no longer tells it
for _, event in ipairs({ "PLAYER_UPDATE_RESTING", "ZONE_CHANGED_NEW_AREA" }) do
    ns.OnEvent(event, function()
        local e = not combat() and ownEntry()
        if e and readPlace(e) then changed(true) end
        soon()
    end)
end
ns.OnEvent("PLAYER_EQUIPMENT_CHANGED", function() soon("worn", "dur") end)
ns.OnEvent("BAG_UPDATE_DELAYED", function()
    tries = 0
    soon("bags")
    -- Forever's bank tabs are bags: their changes come as bag updates
    bankSoon()
end)
ns.OnEvent("PLAYER_REGEN_ENABLED", function()
    soon()
    -- windows still open whose changes came in the fight
    bankSoon()
    mailSoon()
end)
ns.OnEvent("PLAYER_LOGOUT", function()
    dirty.bags = true
    C.Collect(true)
end)

---------------------------------------------------------------------------
-- The views
---------------------------------------------------------------------------
-- The letters of an entry that have not expired.
function C.Mail(e, t)
    local out = {}
    t = t or now()
    for _, m in ipairs(type(e) == "table" and type(e.mail) == "table" and e.mail or {}) do
        if m[1] > t then out[#out + 1] = m end
    end
    return out
end

-- How many letters of an entry expire within LIM.mailSoon, and when the first does.
function C.MailSoon(e, t)
    local n, first = 0, nil
    t = t or now()
    for _, m in ipairs(C.Mail(e, t)) do
        if m[1] - t <= LIM.mailSoon then
            n = n + 1
            first = math.min(first or m[1], m[1])
        end
    end
    return n, first
end

-- The rest of a character as a share of its level (0 to 1.5) and whether it is an estimate: the last reading plus what
-- the time since then gives (the rule of the Classic game; that Forever counts the same is not proven, so the pages say
-- "etwa"). nil at the highest level and without a reading.
function C.Rested(name, e, t)
    if type(e) ~= "table" or not e.xpMax or e.xpMax <= 0 or (e.level or 0) >= C.MaxLevel() then return nil end
    local part = math.min(LIM.restMax, (e.rested or 0) / e.xpMax)
    if name == C.Me() or part >= LIM.restMax then return part, false end
    local gain = math.max(0, (t or now()) - e.at) / LIM.restStep * LIM.restGain * (e.resting and 1 or LIM.restOut)
    return math.min(LIM.restMax, part + gain), gain > 0
end

-- Every own character, the collected ones and those only the core knows: { { name, me = the played one, e = its entry
-- (nil: never collected), class, level, il, guild, at = last seen, realm, faction, hidden, profs = { { skill, rank, max } },
-- ids = its raid IDs (nil: unknown), cds = its cooldown lines, account, label = another own account's (F-305) } }, by
-- name. hidden: the hidden ones too. Kept until something changes (the saved data, the core's, the day's minute).
-- A character known from both sides (one account on two computers) counts once: the played one and the newer state win.
local built
function C.All(hidden)
    local t, me = now(), C.Me()
    local key = table.concat({ rev, ownRev, ns.GuildCharsRev(), math.floor(t / 60), tostring(me) }, ":")
    if not (built and built.key == key and built.db == AmisiaDB and built.ids == C._idsRev and built.cds == C._cdsRev) then
        local d = root(false)
        local gone = d and d.gone or {}
        local rows, by = {}, {}
        local function row(name)
            if gone[name] then return nil end
            local r = by[name]
            if not r then
                r = { name = name, me = name == me, profs = {}, cds = {} }
                by[name] = r
                rows[#rows + 1] = r
            end
            return r
        end
        for name, e in pairs(list()) do
            local r = row(name)
            if r then
                r.e, r.class, r.level, r.at, r.realm, r.faction, r.hidden = e, e.class, e.level, e.at, e.realm, e.faction, e.hidden
            end
        end
        for name, a in pairs(ns.AccountChars()) do
            local r = row(name)
            if r then
                r.class, r.il, r.guild, r.profs, r.guid = r.class or a.class, a.il, a.guild, a.profs, a.guid
                r.level = math.max(r.level or 0, a.level or 0)
                if r.level == 0 then r.level = nil end
                r.at = math.max(r.at or 0, a.at or 0)
            end
        end
        for name, x in pairs(ns.RaidIDsOwn()) do
            local r = row(name)
            if r then
                r.ids, r.class, r.level, r.at = x.ids, r.class or x.c, r.level or x.l, r.at or x.at
            end
        end
        for _, x in ipairs(ns.ProfCooldowns and ns.ProfCooldowns.Own(true) or {}) do
            local r = row(x.name)
            if r then r.cds = x.lines end
        end
        local own = {}
        for i, r in ipairs(rows) do own[i] = r end
        for _, x in ipairs(ns.CharLinks and ns.CharLinks.Rows(t) or {}) do
            local r = by[x.name]
            if x.name == me then
                -- the played character is always the own one
            elseif not r then
                by[x.name] = x
                rows[#rows + 1] = x
            elseif x.at > (r.at or 0) then
                x.hidden = x.hidden or r.hidden
                by[x.name] = x
                for i, y in ipairs(rows) do if y == r then rows[i] = x end end
            end
        end
        table.sort(rows, function(a, b) return a.name:lower() < b.name:lower() end)
        built = { key = key, db = AmisiaDB, rows = rows, own = own, ids = C._idsRev, cds = C._cdsRev }
    end
    local out = {}
    for _, r in ipairs(built.rows) do
        if hidden or not r.hidden then out[#out + 1] = r end
    end
    return out, #built.rows - #out
end
-- The characters of this account alone, the hidden ones left out: what another own account gets (F-305). Second: a table
-- that is another one once the rows were built again.
function C.Own()
    C.All()
    local out = {}
    for _, r in ipairs(built.own) do
        if not r.hidden then out[#out + 1] = r end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out, built
end
-- the core's raid IDs and cooldowns tell their changes
for event, key in pairs({ RAIDIDS = "_idsRev", PROF_COOLDOWNS = "_cdsRev" }) do
    C[key] = 0
    ns.Listen(event, function()
        C[key] = C[key] + 1
        ns.FireSoon("CHARS_CHANGED")
    end)
end
ns.Listen("GUILD_CHARS", function() ns.FireSoon("CHARS_CHANGED") end)

function C.Find(name)
    for _, r in ipairs(C.All(true)) do
        if r.name == name then return r end
    end
    return nil
end

-- How many cooldown lines of a row are ready.
function C.Ready(r)
    local n = 0
    for _, l in ipairs(r.cds) do
        if ns.ProfCooldowns.LeftOf(l.at) <= 0 then n = n + 1 end
    end
    return n
end

-- The gold of every shown character: the sum, and per realm { { realm, copper } } (most first).
function C.Money()
    local sum, by, out = 0, {}, {}
    for _, r in ipairs(C.All()) do
        local m = r.e and r.e.money
        if m then
            sum = sum + m
            local realm = r.realm or L["anderer Realm"]
            if not by[realm] then
                by[realm] = { realm = realm, copper = 0 }
                out[#out + 1] = by[realm]
            end
            by[realm].copper = by[realm].copper + m
        end
    end
    table.sort(out, function(a, b)
        if a.copper ~= b.copper then return a.copper > b.copper end
        return a.realm < b.realm
    end)
    return sum, out
end

-- "1.234.567" in German, "1,234,567" in English.
function C.Thousands(n)
    local s, sep = tostring(math.floor(n)), ns.GERMAN and "." or ","
    for _ = 1, 4 do s = s:gsub("^(%d+)(%d%d%d)", "%1" .. sep .. "%2") end
    return s
end

-- Copper as the client writes money, with its coins: "1.234g 5s 20c"; short: the two largest parts at most, only gold from
-- 100 gold on.
function C.MoneyText(copper, short)
    copper = math.floor(tonumber(copper) or 0)
    local T = ns.Theme
    local out = {}
    for i, c in ipairs(T.RUNTIMER.COINS) do
        local n = math.floor(copper / c[1])
        local rest = copper - n * c[1]
        if n > 0 or (i == 3 and #out == 0) then
            out[#out + 1] = ("%s|T%s:%d:%d:1:0|t"):format(C.Thousands(n), c[2], T.CHARS.COIN, T.CHARS.COIN)
        end
        if short and (#out >= 2 or (i == 1 and n >= 100)) then break end
        copper = rest
    end
    return table.concat(out, " ")
end

-- "heute", "gestern", "vor 5 Tagen"
function C.SeenText(at)
    if not at or at <= 0 then return L["nie"] end
    -- from noon to noon: a day may have 23 or 25 hours
    local function noon(t)
        local d = date("*t", t)
        return time({ year = d.year, month = d.month, day = d.day, hour = 12 })
    end
    local days = math.floor((noon(now()) - noon(at)) / 86400 + 0.5)
    if days <= 0 then return L["heute"] end
    return days == 1 and L["gestern"] or L["vor %d Tagen"]:format(days)
end

-- "in 2 Tagen", "in 5 Std."
function C.InText(at)
    local left = math.max(0, at - now())
    if left >= 2 * 86400 then return L["in %d Tagen"]:format(math.floor(left / 86400)) end
    return L["in %d Std."]:format(math.max(1, math.floor(left / 3600)))
end

-- A character's name in its class colour, with its crest and realm where they are not the played character's, and the
-- name of its account when it is another one's (bare: without that).
function C.NameText(r, bare)
    local s = ns.ClassColored(r.name, r.class)
    local realm, side = C.MyRealm(), C.MyFaction()
    if r.faction and side and r.faction ~= side then s = ns.Theme.CHARS.CRESTS[r.faction] .. s end
    if r.realm and realm and r.realm ~= realm then s = s .. " " .. ns.Theme.GREY .. "(" .. r.realm .. ")|r" end
    if r.label and not bare then s = s .. " " .. ns.Theme.GREY .. r.label .. "|r" end
    return s
end

-- The login's line: whose mail with content expires within three days, nil for none.
function C.MailLine()
    local parts = {}
    for _, r in ipairs(C.All()) do
        local n, first = C.MailSoon(r.e)
        if n > 0 then
            local who = r.label and (r.name .. ", " .. r.label) or r.name
            parts[#parts + 1] = (n == 1 and L["%s (1 Brief, %s)"]:format(who, C.InText(first)))
                or L["%s (%d Briefe, der erste %s)"]:format(who, n, C.InText(first))
        end
    end
    if #parts == 0 then return nil end
    return L["Post läuft bald ab: %s"]:format(table.concat(parts, ", "))
end

---------------------------------------------------------------------------
-- Hide, show again, forget
---------------------------------------------------------------------------
function C.SetHidden(name, on)
    local d = root(true)
    if not d or not validName(name) then return false end
    local e = d.list[name]
    local r = C.Find(name)
    if r and r.account then
        -- another account's: its own mark, and that of an older state of it here
        ns.CharLinks.SetHidden(name, on)
        if not e then return true end
    end
    if not e then
        -- a character only the core knows: an entry that holds nothing but this
        if not on then return false end
        e = { at = r and r.at or 0 }
        d.list[name] = e
    end
    e.hidden = on and true or nil
    changed()
    return true
end

-- Forgets a character until it is played again; not the played one (its next reading would bring it back at once) and not
-- another account's (its next exchange would: the page Accounts removes the whole account).
function C.Forget(name)
    local d = root(true)
    if not d or not validName(name) or name == C.Me() then return false end
    local r = C.Find(name)
    if r and r.account then return false end
    d.list[name] = nil
    d.gone = d.gone or {}
    d.gone[name] = now()
    trim(d.gone, LIM.max, function(at) return tonumber(at) or 0 end)
    changed()
    return true
end

---------------------------------------------------------------------------
-- The self-test's line (Core/SelfTest.lua); its report is copied to others, so the gold stands in it as "ok" only
---------------------------------------------------------------------------
function C.ProbeText()
    local function word(v) return v == nil and "?" or tostring(v) end
    local e = {}
    readXp(e)
    local got = readOwnBags(e)
    readDurability(e)
    local okR, rested = ask(_G.GetXPExhaustion)
    local okI, resting = ask(_G.IsResting)
    local tabs = ns.BankTabs()
    local okM, shown = ask(_G.GetInboxNumItems)
    return ("GetMoney %s, GetXPExhaustion %s, IsResting %s, C_Container %s/%s%s, GetInventoryItemDurability %s, C_Bank %s, GetInboxNumItems %s"):format(
        askNumber(_G.GetMoney) and "ok" or "?", okR and tostring(rested) or "?", okI and tostring(resting) or "?", word(e.free), word(e.slots),
        got == nil and " (?)" or "", word(e.dur), tabs and #tabs or "?", okM and word(shown) or "?")
end

---------------------------------------------------------------------------
-- Settings
---------------------------------------------------------------------------
ns.RegisterSettings{ key = "chars", label = L["Charaktere"], order = 70, group = "characters",
    pages = { "characters", "charitems", "charlocks", "characcounts" }, items = {
    { key = "chars.tooltip", type = "toggle", label = L["Deine Charaktere im Item-Tooltip"], default = true,
      tip = L["Zeigt im Tooltip eines Items, welcher deiner Charaktere es hat und wo: Taschen, Bank, Post oder angelegt. Nur, wenn ein anderer Charakter es hat oder es bei dir auf der Bank oder in der Post liegt. Zeigt ein anderes Addon das schon, hält Amisia sich zurück."] },
    { key = "chars.mailHint", type = "toggle", label = L["Hinweis auf Post, die bald abläuft"], default = true,
      tip = L["Eine Chatzeile nach dem Login, wenn bei einem deiner Charaktere Post mit Gold oder Items in höchstens 3 Tagen abläuft."] },
    { key = "chars.sync", type = "toggle", label = L["Gekoppelte Accounts automatisch abgleichen"], default = true,
      tip = L["Schickt deine Charaktere an deine anderen Accounts und holt deren Stand, sobald beide online und in derselben Gilde sind. Nur an Accounts, die du auf der Seite Accounts selbst gekoppelt hast."] },
    { key = "chars.card", type = "toggle", label = L["Karte auf der Übersicht"], default = true,
      tip = L["Die Karte \"Charaktere\" auf der Seite Übersicht im Reiter Raid: Gold gesamt, bereite Abklingzeiten, ausgeruhte Charaktere und Post, die bald abläuft."] },
}}
end)
