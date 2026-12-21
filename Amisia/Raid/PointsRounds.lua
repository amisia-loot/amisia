-- Points rounds: in a DKP guild a roll window round takes bids ("!bid 50"); in EPGP (and DKP with fixed prices) raiders say
-- need or greed and the window sorts by PR. Rolls.lua keeps the round, timer and hand-out; this file adds the round's mode and
-- costs, chat words, bid checks, order and the cost an award takes over. A tie-break round is always a roll. Only the
-- client that runs the round reads the chat; chat text is untrusted. Round fields: mode "bid"|"pr", sys, seal, min, step,
-- cost, costOS, st (standings at start).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local KEEP = 10 * 60
local MAX_IGNORED = 40
local GREY = "|cff8f86a3"
local notePaid

-- The system and parameters of a new round: the settings', but an officer's running raid keeps the system it was
-- recorded with.
local function roundCfg()
    local cfg = ns.PointsConfig()
    local s = ns.Active and ns.Active()
    if not s or not ns.IsOfficerView() then return cfg end
    local p = ns.PointsSession(s)
    if not p then return { sys = "roll" } end
    if p.sys == cfg.sys or type(p.cfg) ~= "table" then return cfg end
    local c = {}
    for k, v in pairs(p.cfg) do c[k] = v end
    c.sys = p.sys
    return c
end

function ns.PointsRoundMode()
    local cfg = roundCfg()
    if cfg.sys == "dkp" then return cfg.mode == "fixed" and "pr" or "bid" end
    if cfg.sys == "epgp" then return "pr" end
    return nil
end

local function changed(r)
    if ns.OnRollChanged then ns.OnRollChanged(r) end
    if ns.CurrentPage and ns.CurrentPage() == "rolls" and ns.Refresh then ns.Refresh() end
end

local function cfgOf(r) return { sys = r.sys, base = r.base, minep = r.minep } end

local function standing(r, name)
    local main = ns.MainOf(name) or name
    local e = ns.PointsEntryOf(r.st, main)
    if not e then
        e = ns.PointsOf(main, cfgOf(r)) or { name = main, a = 0, b = 0 }
        r.st[main:lower()] = e
    end
    return e
end

function ns.PointsRoundStart(r, mode)
    local cfg = roundCfg()
    r.mode, r.sys = mode, cfg.sys
    r.seal = (mode == "bid" and cfg.seal == 1) or nil
    r.min, r.step, r.base = tonumber(cfg.min) or 0, math.max(1, tonumber(cfg.step) or 1), tonumber(cfg.base) or 100
    r.minep = tonumber(cfg.minep) or 0
    if mode == "pr" then
        r.cost = ns.PointsItemCost(r.item, "MS", cfg)
        r.costOS = ns.PointsItemCost(r.item, "OS", cfg)
    end
    r.st = {}
    for _, e in ipairs(ns.PointsStandings(cfg)) do r.st[e.name:lower()] = e end
    if mode == "bid" then notePaid(r) end
end

local function costText(n) return n and tostring(n) or "?" end

function ns.PointsRoundAnnounce(r, seconds)
    local me = ns.UnitFullName("player") or "?"
    if r.mode == "bid" then
        if r.seal then
            return L["Verdeckte Gebote auf %s: !bid <Zahl> nur per Flüstern an %s, mindestens %d. %d Sekunden."]:format(r.link, me, r.min, seconds)
        end
        return L["Gebote auf %s: !bid <Zahl> im Raidchat oder per Flüstern an %s, mindestens %d, Schritt %d. %d Sekunden."]:format(r.link, me, r.min, r.step, seconds)
    end
    if r.sys == "epgp" then
        return L["Bedarf auf %s: !need (Mainspec) oder !greed (Offspec), Raidchat oder Flüstern. GP %s, Offspec %s. %d Sekunden."]:format(r.link,
            costText(r.cost), costText(r.costOS), seconds)
    end
    return L["Bedarf auf %s: !need oder !greed, Raidchat oder Flüstern. Preis %s DKP, Offspec %s. %d Sekunden."]:format(r.link,
        costText(r.cost), costText(r.costOS), seconds)
end

function ns.PointsRoundHint(r)
    if r.mode == "bid" then
        return L["Gebote: !bid <Zahl> · mindestens %d · %s · höchstens der eigene Stand"]:format(r.min,
            r.seal and L["verdeckt, nur Flüstern"] or L["offen, Schritt %d"]:format(r.step))
    end
    if r.sys == "epgp" then
        return L["!need oder !greed · GP %s, Offspec %s · sortiert nach PR"]:format(costText(r.cost), costText(r.costOS))
    end
    return L["!need oder !greed · Preis %s DKP, Offspec %s · sortiert nach Stand"]:format(costText(r.cost), costText(r.costOS))
end

local function keyIn(r, name)
    if r.rolls[name] then return name end
    local roster = r.roster or ns.GroupRoster()
    for k in pairs(r.rolls) do
        if ns.SameNameIn(k, name, roster) then return k end
    end
    return nil
end

local function nextSeq(r)
    r.seq = (r.seq or #r.order) + 1
    return r.seq
end

-- The cost the item of finished round x carries once it went to its winner's main in the running recording after the
-- round ended; nil while unpaid.
local function paid(x)
    local s = ns.Active and ns.Active()
    if not s or type(s.awards) ~= "table" then return nil end
    for _, a in ipairs(s.awards) do
        if a.item == x.item and (a.t or 0) >= (x.ended or x.started or 0) and ns.SameMain(a.name, x.winner) then
            local _, _, gone = ns.FindAward(s, a.id)
            local c = not gone and ns.AwardPoints(s, a.id)
            if c then return c end
        end
    end
    return nil
end

local function wonRounds(r)
    local out = {}
    for _, x in ipairs(ns.RollHistory and ns.RollHistory() or {}) do
        if x ~= r and x.mode == "bid" and x.done and x.winner and x.rolls[x.winner] and time() - (x.ended or x.started or 0) <= KEEP then
            out[#out + 1] = x
        end
    end
    return out
end

-- A won round's key in paidBefore: plain, so it survives /reload (F-273).
local function paidKey(x) return tostring(x.started) .. ":" .. tostring(x.item) end

notePaid = function(r)
    r.paidBefore = {}
    for _, x in ipairs(wonRounds(r)) do
        if paid(x) then r.paidBefore[paidKey(x)] = true end
    end
end

-- What name may bid at most: the frozen standing less what the main won in other rounds and the standing does not hold
-- yet. Returns the cap, the standing and what is owed.
local function bidCap(r, name, st)
    local bal, due = tonumber(st.a) or 0, 0
    for _, x in ipairs(wonRounds(r)) do
        if not (r.paidBefore and r.paidBefore[paidKey(x)]) and ns.SameMain(x.winner, name) then
            local c = paid(x)
            due = due + (c and (tonumber(c.n) or 0) or (tonumber(x.rolls[x.winner].value) or 0))
        end
    end
    return bal - due, bal, due
end

local function highest(r)
    local best
    for _, e in pairs(r.rolls) do
        if not best or e.value > best then best = e.value end
    end
    return best
end

-- Checks and takes a bid: chan "WHISPER", "RAID", "PARTY" (nil and manual for a hand entry, which skips the channel and
-- step check). Returns the entry or nil and why.
function ns.PointsTakeBid(r, name, class, amount, chan, manual)
    if not r or r.mode ~= "bid" then return nil, L["Keine Gebotsrunde."] end
    if r.done and not manual then return nil, L["Die Runde ist vorbei."] end
    amount = tonumber(amount)
    if not amount or amount ~= math.floor(amount) or amount < 1 then return nil, L["Gebot nicht erkannt: nur eine ganze Zahl, z. B. !bid 50."] end
    if r.only and not keyIn(r, name) then return nil, L["nicht im Stechen"] end
    local st = standing(r, name)
    if amount < r.min then return nil, L["Unter dem Mindestgebot (%d)."]:format(r.min) end
    local cap, bal, due = bidCap(r, name, st)
    if amount > cap then
        if due > 0 then return nil, L["Mehr als frei: Stand %d, davon %d für gewonnene Items."]:format(bal, due) end
        return nil, L["Mehr als der eigene Stand (%d)."]:format(bal)
    end
    local key = keyIn(r, name) or name
    local own = r.rolls[key]
    if r.seal then
        if not manual and chan ~= "WHISPER" then return nil, L["Verdeckt: Gebote nur per Flüstern."] end
        if own and not manual and amount <= own.value then return nil, L["Nur erhöhen: dein Gebot ist %d."]:format(own.value) end
    elseif not manual then
        local high = highest(r)
        if high and amount < high + r.step then return nil, L["Zu niedrig: mindestens %d."]:format(high + r.step) end
    end
    local e = { name = key, value = amount, kind = "BID", bal = tonumber(st.a) or 0, t = nextSeq(r), class = class or (own and own.class),
                manual = manual and true or nil }
    if not own then r.order[#r.order + 1] = key end
    r.rolls[key] = e
    if r.done then
        ns.RollDecide(r)
        r.dirty = true
    end
    return e
end

function ns.PointsTakeNeed(r, name, class, kind, manual)
    if not r or r.mode ~= "pr" then return nil, L["Keine Bedarfsrunde."] end
    if r.done and not manual then return nil, L["Die Runde ist vorbei."] end
    if r.only and not keyIn(r, name) then return nil, L["nicht im Stechen"] end
    local key = keyIn(r, name) or name
    local own = r.rolls[key]
    if not kind then
        if own then
            r.rolls[key] = nil
            for i, n in ipairs(r.order) do
                if n == key then table.remove(r.order, i) break end
            end
        end
        return true
    end
    if kind ~= "MS" and kind ~= "OS" then return nil, L["Bedarf oder Gier?"] end
    local st = standing(r, name)
    local e = { name = key, kind = kind, a = tonumber(st.a) or 0, b = tonumber(st.b) or 0, t = nextSeq(r),
                class = class or (own and own.class), manual = manual and true or nil }
    if r.sys == "epgp" then
        e.pr = ns.PointsPR(e.a, e.b, r.base)
        e.low = r.minep > 0 and e.a < r.minep or nil
    end
    e.value = e.a
    if not own then r.order[#r.order + 1] = key end
    r.rolls[key] = e
    if r.done then
        ns.RollDecide(r)
        r.dirty = true
    end
    return e
end

function ns.PointsManualEntry(r, key, class, value, kind)
    if r.mode == "bid" then return ns.PointsTakeBid(r, key, class, tonumber(value), nil, true) end
    return ns.PointsTakeNeed(r, key, class, kind == "OS" and "OS" or "MS", true)
end

local function before(r, x, y)
    if r.mode == "bid" then
        if x.value ~= y.value then return x.value > y.value end
        if x.bal ~= y.bal then return x.bal > y.bal end
        return x.t < y.t
    end
    if x.kind ~= y.kind then return x.kind == "MS" end
    if r.sys == "epgp" then
        if (x.low and true) ~= (y.low and true) then return not x.low end
        local c = ns.PointsCompare({ e = x.a, g = x.b }, { e = y.a, g = y.b }, { base = r.base })
        if c ~= 0 then return c > 0 end
    end
    if x.a ~= y.a then return x.a > y.a end
    return x.t < y.t
end

function ns.PointsRanking(r)
    local list = {}
    for _, name in ipairs(r.order) do
        if r.rolls[name] then list[#list + 1] = r.rolls[name] end
    end
    table.sort(list, function(x, y) return before(r, x, y) end)
    for _, e in ipairs(list) do
        if r.mode == "bid" then
            e.rank, e.tieKey = "MS", ("%d:%d"):format(e.value, e.bal)
        else
            e.rank = e.kind
            e.tieKey = ("%s:%s:%d:%d"):format(e.kind, e.low and 1 or 0, e.a, r.sys == "epgp" and e.b or 0)
        end
    end
    return list
end

function ns.PointsResultText(r, top)
    if r.mode == "bid" then return L["%d DKP"]:format(top.value) end
    local word = top.kind == "MS" and L["Bedarf"] or L["Gier"]
    if r.sys == "epgp" then return L["PR %s, %s"]:format(ns.PointsPRText(top.pr), word) end
    return L["Stand %d, %s"]:format(top.a, word)
end

function ns.PointsShort(n)
    n = tonumber(n) or 0
    if math.abs(n) >= 10000 then return ("%dk"):format(n >= 0 and math.floor(n / 1000) or -math.floor(-n / 1000)) end
    return tostring(n)
end

local short = ns.PointsShort

function ns.PointsRowText(r, e)
    if r.mode == "bid" then
        return L["Gebot"], short(e.value), GREY .. short(e.bal) .. "|r"
    end
    local word = e.kind == "MS" and L["Bedarf"] or L["Gier"]
    if r.sys == "epgp" then
        return word, ns.PointsPRText(e.pr), (e.low and "|cffe0574a" or GREY) .. short(e.a) .. "/" .. short(e.b) .. "|r"
    end
    return word, short(e.a), ""
end

-- The points round of an item an award to name belongs to (running, or finished up to KEEP ago; ns.RoundsOf): the newest
-- name won, else took part in, else the newest.
local function roundOf(item, name)
    local first, entered
    for _, r in ipairs(ns.RoundsOf and ns.RoundsOf(item) or {}) do
        if r.mode then
            first = first or r
            local key = name and keyIn(r, name)
            if key then
                if r.winner == key then return r end
                entered = entered or r
            end
        end
    end
    return entered or first
end
ns.PointsRoundOf = roundOf

-- The cost an award to name takes over from the item's points round: the bid or the round's cost of that kind; nil
-- without one.
function ns.PointsCostFor(item, name, kind)
    local r = roundOf(tonumber(item) or ns.ItemID(item), name)
    if not r or not name then return nil end
    local key = keyIn(r, name)
    local e = key and r.rolls[key]
    if not e then return nil end
    if r.mode == "bid" then return e.value end
    if (kind or e.kind) == "OS" then return r.costOS end
    return r.cost
end

-- The award dialog's amount for an item, winner and kind: the round's, else the formula's (DKP bids: the round's only), in
-- the system of raid s; nil when unknown.
function ns.PointsDefaultCost(item, name, kind, s)
    local r = roundOf(tonumber(item) or ns.ItemID(item), name)
    if r and name and keyIn(r, name) then
        if r.mode == "bid" then return ns.PointsCostFor(item, name) end
        return ns.PointsCostFor(item, name, kind)
    end
    local p = s and ns.PointsSession(s)
    local cfg = ns.PointsConfig()
    if p and type(p.cfg) == "table" and p.sys ~= cfg.sys then
        cfg = {}
        for k, v in pairs(p.cfg) do cfg[k] = v end
        cfg.sys = p.sys
    end
    if cfg.sys == "dkp" and cfg.mode ~= "fixed" then return nil end
    return ns.PointsItemCost(item, kind or "MS", cfg)
end

-- Whether name is in the group, its class and group spelling: the same spelling, else the one member a first name alone
-- means (ns.SameNameIn: "Kim" is nobody while "Kim" and "Kim Eisherz" are both in the raid).
local function groupClass(name)
    local members = {}
    for i = 1, GetNumGroupMembers() or 0 do
        local n, _, _, _, _, class = GetRaidRosterInfo(i)
        n = ns.FullName(ns.Plain(n))
        if n then
            if n:lower() == name:lower() then return true, ns.Plain(class), n end
            members[#members + 1] = { n, class }
        end
    end
    local roster = {}
    for i, m in ipairs(members) do roster[i] = m[1] end
    for _, m in ipairs(members) do
        if ns.SameNameIn(m[1], name, roster) then return true, ns.Plain(m[2]), m[1] end
    end
    return false
end

local function ignore(r, name, value, why, sender)
    if #r.ignored < MAX_IGNORED then
        r.ignored[#r.ignored + 1] = { name = name, value = tonumber(value) or 0, why = why }
    end
    if sender and ns.ReplyGate("bid", name:lower()) then
        ns.Say(L["Amisia: Gebot abgelehnt: %s"]:format(why), "WHISPER", sender, { ttl = 30 })
    end
end

local CHANNELS = { WHISPER = true, RAID = true, PARTY = true }

-- who: the sender's group spelling when the caller knows it (roll window WA, Trust.lua), else the chat's sender.
local function onBid(sender, rest, chan, who)
    local r = ns.CurrentRoll and ns.CurrentRoll()
    if not r or r.done or r.mode ~= "bid" or not CHANNELS[chan] then return end
    local name = ns.FullName(who or sender)
    if not name then return end
    local ok, class, full = groupClass(name)
    if not ok then return end
    local n, why = ns.PointsParseBid(rest)
    local e
    if n then e, why = ns.PointsTakeBid(r, full, class, n, chan) end
    if not e then
        ignore(r, full, n, why, sender)
    elseif r.seal then
        if ns.ReplyGate("bidok", full:lower()) then
            ns.Say(L["Amisia: Gebot %d angenommen."]:format(e.value), "WHISPER", sender, { ttl = 30 })
        end
    else
        ns.Say(L["Höchstgebot: %d (%s)."]:format(e.value, e.name), "RAID", nil, { ttl = 10 })
    end
    changed(r)
end

local function needWord(kind)
    return function(sender, rest, chan, who)
        local r = ns.CurrentRoll and ns.CurrentRoll()
        if not r or r.done or r.mode ~= "pr" or not CHANNELS[chan] then return end
        local name = ns.FullName(who or sender)
        if not name then return end
        local ok, class, full = groupClass(name)
        if not ok then return end
        local e, why = ns.PointsTakeNeed(r, full, class, kind)
        if not e then ignore(r, full, 0, why) end
        changed(r)
    end
end

-- The same handlers for a roll window answer (RollWindow.lua, an addon whisper), counted like the whispered word. sender
-- gets the reply; who (optional) is the entry's group spelling (an addon sender may carry a realm ending).
local WORDS = { bid = onBid, need = needWord("MS"), greed = needWord("OS"), pass = needWord(nil) }
function ns.PointsChatWord(word, sender, rest, chan, who)
    local fn = WORDS[word]
    if fn then fn(sender, rest or "", chan, who) end
end

for _, w in ipairs({ "bid", "gebot" }) do ns.RegisterChatCommand(w, onBid) end -- l10n-ok: chat words
for _, w in ipairs({ "need", "bedarf", "ms" }) do ns.RegisterChatCommand(w, needWord("MS")) end -- l10n-ok: chat words
for _, w in ipairs({ "greed", "gier", "os" }) do ns.RegisterChatCommand(w, needWord("OS")) end -- l10n-ok: chat words
for _, w in ipairs({ "pass", "passe" }) do ns.RegisterChatCommand(w, needWord(nil)) end -- l10n-ok: chat words
end)
