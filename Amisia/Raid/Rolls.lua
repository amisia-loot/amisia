-- Amisia rolls: one round at a time. Results are read from the system chat through the client's
-- own RANDOM_ROLL_RESULT string, so the range of every roll is known: 1-100 is mainspec,
-- 1-99 offspec. Reserved names rank first, then MS, then OS, then the higher roll. With the
-- plus-one in the order (rolls.plusOrder), fewer mainspec wins rank first among the MS rolls.
-- In a DKP or EPGP guild a round takes bids or need/greed instead (r.mode, PointsRounds.lua); the
-- tie-break of such a round is a roll again.
-- A round the loot lead started with Gargul (RollWatch.lua, spec docs/specs/2026-10-11-softres-gargul.md,
-- B1) is only watched (r.foreign = the starter): no announcement, no WS, no result; whoever starts
-- decides. With rolls.announceEnglish a German client adds the announcement in English (B4).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local KEEP = 10 * 60   -- a finished round answers ns.RollKind for this long
local current, last, ticker
local history = {}   -- finished rounds, newest first (this session only)
local matcher

-- Round: { item, link, name, started, seconds, leftAt, only = {[name]=true}|nil,
--          rolls = { [name] = { name, value, low, high, kind, t, class, manual } }, order = { names },
--          ignored = { { name, value, low, high, why } }, reserved = { names }, reservedSet = {},
--          onlyList = { names } (the tie-break's names in their order),
--          wid, wsSent, alone (only the own window), passed = { [name] = true }   -- the raiders' roll window (RollWindow.lua)
--          roster = { names }   -- the group when the round starts (who a bare first name means)
--          plus = { [name] = n }   -- plus-one of every roller, frozen when the round starts
--          done, ended, winner, tie = { names }|nil,
--          copies = n        -- F-274: 2-5 copies of the item (the open loot window), nil for one
--          winners = { names }, tiePlaces = n   -- F-274: the sure winners of a round with copies, the
--                               places the tie (if any) is for; winner = winners[1]
--          lockdown = true   -- ran wholly or partly in the chat lockdown of a boss fight
--          hidden = n        -- secret system lines during the round (not all of them rolls)
--          dirty = true      -- changed by hand after the end, result not announced yet
--          seq = n           -- running number for the order of equal rolls
--          foreign = name    -- watched round of another loot addon, started by name (RollWatch.lua)
--          practice = n }    -- F-279: a practice round only on this client (RollPractice.lua): its lines go
--                               to the own chat, nothing is sent, never in an award, a rule or the save

local function shortName(name)
    return ns.FullName(name)
end

-- in the group (a secret name, boss fight on Forever, is skipped, never compared) and its class
local function inGroup(name)
    return ns.InGroup(name)
end

local function kindOf(low, high, r)
    -- a watched round of another addon with its own ranges (D-209)
    if r and r.ranges then
        for _, k in ipairs({ "MS", "OS" }) do
            local g = r.ranges[k]
            if g and low == g.min and high == g.max then return k end
        end
        return nil
    end
    if low == 1 and high == 100 then return "MS" end
    if low == 1 and high == 99 then return "OS" end
    return nil
end

-- The names a bare first name is checked against in round r: its roster, else the group now.
local function rosterOf(r)
    return r.roster or ns.GroupRoster()
end

-- Whether name reserved the item of round r: exactly, else over ns.SameNameIn ("Vulo" on the
-- list, the roll from "Vulo Sturmwind", only while one raider of the round is called Vulo).
local function reservedIn(r, name)
    if r.reservedSet[name] then return true end
    local roster = rosterOf(r)
    for _, n in ipairs(r.reserved or {}) do
        if ns.SameNameIn(n, name, roster) then return true end
    end
    return false
end

-- The key of set (a round's rolls or tie-break names) that means name: the same spelling, else
-- one that ns.SameNameIn takes for it ("Vulo" from the chat, "Vulo Sturmwind" from the roster).
local function keyIn(r, set, name)
    if set[name] then return name end
    local roster = rosterOf(r)
    for k in pairs(set) do
        if ns.SameNameIn(k, name, roster) then return k end
    end
    return nil
end

local RANK = { MS = 2, OS = 1 }
local function rankOf(r, e)
    if reservedIn(r, e.name) then return 3 end
    return RANK[e.kind] or 0
end

-- The plus-one of a name in round r, frozen the first time it is asked for: an award during the
-- round must not move the order.
local function plusOf(r, name)
    r.plus = r.plus or {}
    local n = r.plus[name]
    if n == nil then
        n = ns.PlusCount and ns.PlusCount(name) or 0
        r.plus[name] = n
    end
    return n
end

-- Whether the plus-one decides between mainspec rolls (setting rolls.plusOrder).
local function plusOrder()
    return ns.Get("rolls.plusOrder") and true or false
end

-- Two entries of the same rank are equal when their rolls match and, among mainspec rolls with
-- the plus-one in the order, their plus-one too.
local function sameStanding(r, a, b)
    if r.mode then return a.tieKey == b.tieKey end
    if a.value ~= b.value or rankOf(r, a) ~= rankOf(r, b) then return false end
    if rankOf(r, a) == RANK.MS and plusOrder() then return plusOf(r, a.name) == plusOf(r, b.name) end
    return true
end

-- Entries of a round in winning order; each gets .rank = "SR", "MS" or "OS". With rolls.plusOrder
-- fewer plus-one ranks first among the mainspec rolls; reservations stay first, offspec untouched.
function ns.RollRanking(r)
    if r.mode and ns.PointsRanking then return ns.PointsRanking(r) end
    local list = {}
    for _, name in ipairs(r.order) do list[#list + 1] = r.rolls[name] end
    local byPlus = plusOrder()
    table.sort(list, function(a, b)
        local ra, rb = rankOf(r, a), rankOf(r, b)
        if ra ~= rb then return ra > rb end
        if byPlus and ra == RANK.MS then
            local pa, pb = plusOf(r, a.name), plusOf(r, b.name)
            if pa ~= pb then return pa < pb end
        end
        if a.value ~= b.value then return a.value > b.value end
        return a.t < b.t
    end)
    for _, e in ipairs(list) do e.rank = rankOf(r, e) == 3 and "SR" or e.kind end
    return list
end

-- "+n" for a mainspec roller of round r: when the count is above zero, or always while the
-- plus-one is in the order. Nothing for a reservation or an offspec roll.
function ns.PlusLabel(r, name)
    if r and r.mode then return nil end
    local e = r and r.rolls and r.rolls[name]
    if not e or rankOf(r, e) ~= RANK.MS then return nil end
    local n = plusOf(r, name)
    if n > 0 or plusOrder() then return ("+%d"):format(n) end
    return nil
end

local function changed()
    if ns.OnRollChanged then ns.OnRollChanged(current) end
    if ns.CurrentPage and ns.CurrentPage() == "rolls" then ns.Refresh() end
end

-- The standing text of an entry of round r ("95, MS" or "95, MS, +1").
local function standingOf(r, e)
    if r.mode and ns.PointsResultText then return ns.PointsResultText(r, e) end
    local plus = ns.PlusLabel(r, e.name)
    return plus and ("%d, %s, %s"):format(e.value, e.rank, plus) or ("%d, %s"):format(e.value, e.rank)
end

-- The places of round r: its copies (F-274), 1 for a points round.
local function placesOf(r)
    if r.mode then return 1 end
    return math.max(1, math.min(5, math.floor(tonumber(r.copies) or 1)))
end

-- Winner or tie of round r from its ranking, without announcing (finish and hand rolls use it).
-- Returns the ranking, its top entry and the standing text ("95, MS" or "95, MS, +1").
-- F-274: a round with copies fills its places from the top, a group of equal standing as a whole; a
-- group that does not fit the places left is the tie (r.tie, for r.tiePlaces places), the places
-- filled before it are r.winners (r.winner the first). One copy: a winner or a tie, as always.
function ns.RollDecide(r)
    r.winner, r.tie, r.winners, r.tiePlaces = nil, nil, nil, nil
    local list = ns.RollRanking(r)
    local top = list[1]
    if not top then return list end
    local places, winners, i = placesOf(r), {}, 1
    while i <= #list and #winners < places do
        local j = i
        while j < #list and sameStanding(r, list[j + 1], list[i]) do j = j + 1 end
        if #winners + (j - i + 1) <= places then
            for k = i, j do winners[#winners + 1] = list[k].name end
            i = j + 1
        else
            local tie = {}
            for k = i, j do tie[#tie + 1] = list[k].name end
            r.tie, r.tiePlaces = tie, places - #winners
            break
        end
    end
    if #winners > 0 then r.winners, r.winner = winners, winners[1] end
    return list, top, standingOf(r, top)
end

-- F-274: whether name is among the sure winners of round r.
function ns.RollIsWinner(r, name)
    for _, n in ipairs(r and r.winners or {}) do
        if n == name then return true end
    end
    return false
end

-- A line of round r for the raid (ns.Announce); a practice round (F-279) says it only in the own chat.
local function say(r, text, ttl)
    if r and r.practice then
        ns.msg(L["[Probe] %s"]:format(text))
        return true
    end
    return ns.Announce(text, ttl)
end

-- Announces the result of round r (default the newest); prefix starts the line ("Stopp! " when
-- the round ends, else the item). Clears r.dirty.
local FOREIGN = L["Gargul-Runde: Gargul sagt den Gewinner an."]

function ns.AnnounceRollResult(r, prefix)
    r = r or current or last
    if not r then return nil, L["Keine Runde."] end
    if r.foreign then return nil, FOREIGN end
    if not r.done then return nil, L["Die Runde läuft noch."] end
    local list, _, standing = ns.RollDecide(r)
    prefix = prefix or L["Ergebnis %s: "]:format(r.link or r.name or "?")
    if #list == 0 then
        say(r, prefix .. L["Niemand hat gewürfelt."])
    elseif placesOf(r) > 1 and (r.winners or r.tie) then
        -- F-274: every sure winner with his standing, then the tie for the places left
        local parts = {}
        for _, e in ipairs(list) do
            if ns.RollIsWinner(r, e.name) then parts[#parts + 1] = ("%s (%s)"):format(e.name, standingOf(r, e)) end
        end
        local text = #parts > 0 and L["%sGewinner: %s."]:format(prefix, table.concat(parts, ", ")) or prefix
        if r.tie then
            local tied = r.rolls[r.tie[1]]
            local what = r.tiePlaces == 1 and L["Gleichstand um 1 Platz: %s (%s). Bitte nochmal würfeln."]
                or L["Gleichstand um %d Plätze: %s (%s). Bitte nochmal würfeln."]
            local line = r.tiePlaces == 1 and what:format(table.concat(r.tie, L[" und "]), tied and standingOf(r, tied) or "")
                or what:format(r.tiePlaces, table.concat(r.tie, L[" und "]), tied and standingOf(r, tied) or "")
            text = text .. (#parts > 0 and " " or "") .. line
        end
        say(r, text)
    elseif r.tie then
        say(r, L["%sGleichstand: %s (%s). Bitte nochmal würfeln."]:format(prefix, table.concat(r.tie, L[" und "]), standing))
    else
        say(r, L["%sGewinner: %s (%s)."]:format(prefix, r.winner, standing))
    end
    r.dirty = nil
    changed()
    return true
end

local function finish()
    if not current or current.done then return end
    if ticker then ticker:Cancel(); ticker = nil end
    current.done = true
    current.ended = time()
    current.leftAt = 0
    if current.foreign then
        -- the addon that started it announces the winner; Amisia only decides for its own window
        ns.RollDecide(current)
    else
        ns.AnnounceRollResult(current, L["Stopp! "])
        -- the raiders' roll windows show the result (RollWindow.lua), other loot addons' raiders theirs
        if ns.RollWindowEnded then ns.RollWindowEnded(current) end
        if not current.practice then
            if ns.RollAddonRoundEnded then ns.RollAddonRoundEnded(current) end
            if ns.CouncilRoundEnded then ns.CouncilRoundEnded(current) end
        end
    end
    last = current
    table.insert(history, 1, current)
    while #history > 10 do table.remove(history) end
    changed()
end

-- The roll announcement in English for a German client (rolls.announceEnglish, B4): raiders with
-- another loot addon or an English client read it; not translated, it is English on every client.
-- One line; reservers that do not fit into its 255 bytes go on the next line (never cut off).
local function englishLines(link, seconds, reserved)
    local line = ("Roll on %s: /roll for main spec, /roll 99 for off spec. %d seconds."):format(link, seconds)
    if #reserved == 0 then return { line } end
    local lines = ns.ChatLines(line .. " Reserved by ", reserved)
    lines[#lines] = lines[#lines] .. "."
    return lines
end

-- The second ticker of the running round: left seconds to go; the countdown at 10, 5 and 3 of a round
-- longer than that (never for a watched round), the end at 0.
local function startTicker(left)
    if ticker then ticker:Cancel() end
    local r = current
    local seconds, foreign = r.seconds, r.foreign
    ticker = C_Timer.NewTicker(1, ns.Perf.Wrap("Ticker Rolls", function()
        if current ~= r then return end
        left = left - 1
        r.leftAt = left
        if not foreign and ns.Get("rolls.countdown") and ((left == 10 and seconds > 10) or (left == 5 and seconds > 5) or (left == 3 and seconds > 3)) then
            -- a countdown is worthless after a few seconds (it waits during the chat lockdown)
            say(r, L["%d Sekunden."]:format(left), 3)
        end
        if left <= 0 then finish() else changed() end
    end))
end

-- Starts a round for an item link. onlyNames restricts who counts (the tie-break, always a roll);
-- otherwise a DKP or EPGP guild gets a round of bids or need/greed (PointsRounds.lua). opts.foreign
-- (the starter's name) watches a round of another loot addon (ns.WatchForeignRoll); an item with a
-- hard reserve asks first (opts.confirmed: asked). opts.practice (F-279, RollPractice.lua): a practice
-- round with opts.roster (the practice raiders and the player), opts.reserved and opts.copies of its
-- own; never a points round, nothing sent, its lines only in the own chat.
function ns.StartRoll(link, seconds, onlyNames, opts)
    opts = opts or {}
    local id = ns.ItemID(link)
    if not id then return nil, L["Kein Item-Link. Aufruf: /amisia roll <Item-Link> [Sekunden]"] end
    local practice = opts.practice and true or nil
    local hard = not onlyNames and not opts.foreign and not practice and not opts.confirmed and ns.HardReserveOf and ns.HardReserveOf(id)
    if hard then
        -- a hard reserve of an SR round names nobody (F-309): the loot lead keeps it
        local to = hard.to ~= "" and hard.to or L["die Lootleitung"]
        local d = StaticPopup_Show("AMISIA_HR_ROLL", to, nil, { link = link, seconds = seconds, copies = opts.copies })
        if d and d.SetFrameStrata then d:SetFrameStrata("FULLSCREEN_DIALOG"); if d.Raise then d:Raise() end end
        return nil, L["Hard-Reserve für %s: erst die Rückfrage beantworten."]:format(to)
    end
    if current and not current.done then finish() end
    -- a round changed by hand and not announced cannot be announced any more once a newer one runs
    for _, old in ipairs(history) do
        if old.dirty then
            old.dirty = nil
            ns.msg(L["Das geänderte Ergebnis für %s wurde nicht angesagt; die neue Runde ersetzt es."]:format(old.link or old.name or "?"))
        end
    end
    seconds = tonumber(seconds) or ns.Get("rolls.seconds") or 20
    seconds = math.max(5, math.min(120, math.floor(seconds)))
    -- F-274: the copies, from the open loot window (a tie-break gets its places from the round it ends);
    -- never in a points round or a watched one
    local mode = not onlyNames and not opts.foreign and not practice and ns.PointsRoundMode and ns.PointsRoundMode() or nil
    local copies = tonumber(opts.copies)
    if not copies and not onlyNames and not opts.foreign and not practice and not mode and ns.LootWindowCount then copies = ns.LootWindowCount(id) end
    copies = copies and math.max(1, math.min(5, math.floor(copies))) or 1
    local reserved = practice and (opts.reserved or {}) or (ns.ReservedBy and ns.ReservedBy(id) or {})
    current = {
        item = id, link = link, name = link:match("|h%[(.-)%]|h") or ("Item " .. id),
        started = time(), seconds = seconds, leftAt = seconds,
        rolls = {}, order = {}, ignored = {}, reserved = reserved, reservedSet = {}, plus = {}, roster = {},
        lockdown = not practice and ns.ChatLocked and ns.ChatLocked() or nil, hidden = 0, seq = 0, foreign = opts.foreign,
        copies = copies > 1 and copies or nil, practice = practice and (tonumber(opts.practice) or 1) or nil,
    }
    for _, n in ipairs(reserved) do current.reservedSet[n] = true end
    if practice then
        -- the practice raiders' plus-one is set by RollPractice.lua; they are the whole group
        for _, n in ipairs(opts.roster or {}) do
            current.plus[n] = (opts.plus and opts.plus[n]) or 0
            current.roster[#current.roster + 1] = n
        end
        current.classes = opts.classes
    else
        -- the plus-one of everyone in the group as of now; whoever is missing here is counted on the roll
        for _, n in ipairs(ns.GroupRoster()) do
            plusOf(current, n)
            current.roster[#current.roster + 1] = n
        end
    end
    if onlyNames then
        current.only, current.onlyList = {}, {}
        for _, n in ipairs(onlyNames) do
            current.only[n] = true
            current.onlyList[#current.onlyList + 1] = n
        end
    end
    if not matcher then matcher = ns.BuildMatcher(RANDOM_ROLL_RESULT) end
    -- "[Item] (2x)" in the announcements of a round with copies
    local shown = copies > 1 and ("%s (%dx)"):format(link, copies) or link
    if opts.foreign then
        -- watched only: the starter's addon has announced it
    elseif mode then
        ns.PointsRoundStart(current, mode)
        ns.Announce(ns.PointsRoundAnnounce(current, seconds))
    elseif onlyNames and copies > 1 then
        say(current, L["Stechen um %d Plätze: %s. /roll. %d Sekunden."]:format(copies, table.concat(onlyNames, ", "), seconds))
    elseif onlyNames then
        say(current, L["Stechen: %s. /roll. %d Sekunden."]:format(table.concat(onlyNames, ", "), seconds))
    else
        say(current, L["Roll auf %s: /roll für Mainspec, /roll 99 für Offspec. %d Sekunden."]:format(shown, seconds))
        if #reserved > 0 then say(current, L["Reserviert von %s."]:format(table.concat(reserved, ", "))) end
        if ns.GERMAN and ns.Get("rolls.announceEnglish") and not practice then
            for _, line in ipairs(englishLines(shown, seconds, reserved)) do ns.Announce(line) end
        end
    end
    startTicker(seconds)
    -- the raiders with Amisia get the round in their roll window (RollWindow.lua); a practice round
    -- only the own window, other loot addons' raiders theirs (ForeignRoll.lua, ForeignCouncil.lua)
    if practice then
        if ns.RollWindowPractice then ns.RollWindowPractice(current) end
    elseif not opts.foreign then
        if ns.RollWindowStarted then ns.RollWindowStarted(current) end
        if ns.RollAddonRoundStarted then ns.RollAddonRoundStarted(current) end
        if ns.CouncilRoundStarted then ns.CouncilRoundStarted(current) end
    end
    changed()
    return true
end

StaticPopupDialogs["AMISIA_HR_ROLL"] = {
    text = L["Hard-Reserve für %s. Trotzdem würfeln?"],
    button1 = L["Würfeln"],
    button2 = L["Abbrechen"],
    OnAccept = function(_, data)
        if not data then return end
        local ok, why = ns.StartRoll(data.link, data.seconds, nil, { confirmed = true, copies = data.copies })
        if ok then
            if ns.ShowRollFrame then ns.ShowRollFrame() end
        elseif why then
            ns.msg(why)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local SAME_ROUND = 3   -- seconds: the lead started the item with both addons, it is one round

-- RollWatch.lua: the loot lead started a round with Gargul (by: the starter). Amisia watches it
-- silently: reads the rolls, ranks them, never announces. Its own running round goes first (D-38:
-- never two rounds); the same item started with both addons within 3 s is that round.
function ns.WatchForeignRoll(link, seconds, by, ranges)
    local id = ns.ItemID(link)
    if not id or type(by) ~= "string" then return nil end
    -- the same round seen twice (its chat line and its addon message, D-209): one round, with the ranges
    -- of the addon message when they came second
    if current and not current.done and current.foreign and current.item == id and ns.SameName(current.foreign, by) then
        if type(ranges) == "table" and not current.ranges then current.ranges = ranges end
        return true
    end
    -- a practice round (F-279) gives way to a real round
    if current and not current.done and current.practice then finish() end
    if current and not current.done and not current.foreign then
        if current.item == id and time() - (current.started or 0) <= SAME_ROUND then return nil end
        ns.msg(L["Gargul-Runde von %s auf %s erkannt, während eine Amisia-Runde läuft."]:format(by, link))
        return nil
    end
    local ok = ns.StartRoll(link, seconds, nil, { foreign = by })
    -- the ranges of the other addon's round (D-209): its rolls count by them
    if ok and type(ranges) == "table" then current.ranges = ranges end
    if ok and ns.ShowRollFrame then ns.ShowRollFrame() end
    return ok
end

-- RollWatch.lua: by said "Stop your rolls!": the round by started ends here too.
function ns.StopForeignRoll(by)
    if current and not current.done and current.foreign and ns.SameName(current.foreign, by) then
        finish()
        return true
    end
    return false
end

function ns.StopRoll() finish() end
function ns.CurrentRoll() return current end
function ns.LastRoll() return last end
function ns.RollHistory() return history end

-- The rounds of an item, newest first: the running one, then the finished ones that ended up to
-- KEEP ago (an award can follow several rounds later, when the loot window is emptied at the end).
function ns.RoundsOf(item)
    local out = {}
    if not item then return out end
    if current and not current.done and current.item == item and not current.practice then out[1] = current end
    local now = time()
    for _, r in ipairs(history) do
        if r.item == item and not r.practice and now - (r.ended or r.started or 0) <= KEEP then out[#out + 1] = r end
    end
    return out
end

-- Starts the tie-break of the current round, if it ended in a tie.
function ns.RerollTie()
    local r = current or last
    if not r or not r.tie then return nil, L["Kein Gleichstand."] end
    if r.foreign then return nil, FOREIGN end
    if r.practice and ns.PracticeTieBreak then return ns.PracticeTieBreak(r) end
    -- F-274: the tie of a round with copies is for the places it left
    return ns.StartRoll(r.link, 10, r.tie, { copies = r.tiePlaces })
end

local function nextSeq(r)
    r.seq = (r.seq or #r.order) + 1
    return r.seq
end

local function onSystem(text)
    if not current or current.done or not matcher or current.mode or current.practice then return end
    -- a secret line (boss fight on the Forever client) cannot be read: counted, so the window can
    -- say that rolls may be missing and are to be entered by hand
    text = ns.Plain(text)
    if type(text) ~= "string" then
        current.hidden = (current.hidden or 0) + 1
        current.lockdown = true
        changed()
        return
    end
    local a = matcher(text)
    if not a then return end
    local name = shortName(a[1])
    local value, low, high = tonumber(a[2]), tonumber(a[3]), tonumber(a[4])
    if not name or not value then return end
    local ok, class = inGroup(name)
    local why
    if not ok then
        why = L["nicht in der Gruppe"]
    elseif current.only and not keyIn(current, current.only, name) then
        why = L["nicht im Stechen"]
    elseif keyIn(current, current.rolls, name) then
        why = L["schon gewürfelt"]
    elseif not kindOf(low, high, current) then
        why = L["Bereich %d-%d"]:format(low or 0, high or 0)
    end
    if why then
        current.ignored[#current.ignored + 1] = { name = name, value = value, low = low, high = high, why = why }
    else
        current.rolls[name] = { name = name, value = value, low = low, high = high, kind = kindOf(low, high, current), t = nextSeq(current), class = class }
        current.order[#current.order + 1] = name
        plusOf(current, name)
    end
    changed()
end
ns.OnEvent("CHAT_MSG_SYSTEM", onSystem)

-- The lockdown began during the round: the state is final only after the dispatch.
local function noteLockdown()
    if current and not current.done and ns.ChatLocked and ns.ChatLocked() and not current.lockdown then
        current.lockdown = true
        changed()
    end
end
ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
    noteLockdown()
    C_Timer.After(0, noteLockdown)
end)

---------------------------------------------------------------------------
-- Rolls by hand: when the roll chat is secret (boss fight on Forever), the loot master enters them
---------------------------------------------------------------------------
local RANGE = L["Wurf 1-100 (MS) oder 1-99 (OS)."]
local HIGH = { MS = 100, OS = 99 }

-- The round a hand roll goes to: the running one, else the last one up to 10 minutes after its end.
local function handRound()
    if current and not current.done then return current end
    if last and last.done and time() - (last.ended or last.started or 0) <= KEEP then return last end
    return nil
end

-- A name of the group (its spelling, with class) or of the running recording, or nil. A first
-- name that several of them carry is refused: nil and "Name nicht eindeutig: A, B".
local function knownName(name)
    local cands, seen = {}, {}
    local function add(n, class)
        if not n or seen[n:lower()] then return end
        seen[n:lower()] = true
        if n:lower() == name:lower() then
            cands.exact = cands.exact or { n, class }
        elseif ns.SameName(n, name) then
            cands[#cands + 1] = { n, class }
        end
    end
    local group = ns.GroupIndex()
    for k, n in ipairs(group.list) do add(n, group.class[k]) end
    local s = ns.Active and ns.Active()
    for n, m in pairs(s and s.members or {}) do
        add(ns.FullName(ns.Plain(n)), (m.class ~= "" and m.class) or nil)
    end
    if cands.exact then return cands.exact[1], cands.exact[2] end
    if #cands == 1 then return cands[1][1], cands[1][2] end
    if #cands > 1 then
        local list = {}
        for i, c in ipairs(cands) do list[i] = c[1] end
        table.sort(list)
        return nil, nil, L["Name nicht eindeutig: %s"]:format(table.concat(list, ", "))
    end
    return nil
end

-- Whether the item of finished round r was handed out in the running recording after the round.
local function awardedAfter(r)
    local s = ns.Active and ns.Active()
    if not (r.done and s and type(s.awards) == "table") then return false end
    for _, a in ipairs(s.awards) do
        if a.item == r.item and (a.t or 0) >= (r.ended or r.started or 0) and not ns.GroupAward(a) then return true end
    end
    return false
end

-- F-274: the first winner of finished round r who got no copy of its item in the running recording
-- since the round ended (nil when every winner has one; one copy: its winner until it is given).
function ns.RollNextWinner(r)
    if not r or not r.done then return nil end
    local list = r.winners or (r.winner and { r.winner }) or {}
    local s = ns.Active and ns.Active()
    local got = {}
    for _, a in ipairs(s and type(s.awards) == "table" and s.awards or {}) do
        if a.item == r.item and (a.t or 0) >= (r.ended or r.started or 0) and a.name and not ns.GroupAward(a) then got[#got + 1] = a.name end
    end
    for _, n in ipairs(list) do
        local has = false
        for _, g in ipairs(got) do has = has or ns.SameName(g, n) end
        if not has then return n end
    end
    return nil
end

-- Enters a roll by hand into the running round or the last finished one (up to 10 minutes):
-- kind "MS" (1-100) or "OS" (1-99), replacing a roll of the same name (a points round: the bid, or
-- need "MS" / greed "OS" with no number). A finished round is decided
-- anew and marked dirty; its result is announced only through ns.AnnounceRollResult.
function ns.AddManualRoll(name, value, kind)
    local r = handRound()
    if not r then return nil, L["Keine Runde."] end
    kind = tostring(kind or "MS"):upper()
    local high = HIGH[kind]
    value = tonumber(value)
    -- a bid or need/greed is checked by PointsRounds.lua
    if not r.mode and (not high or not value or value % 1 ~= 0 or value < 1 or value > high) then return nil, RANGE end
    local typed = ns.FullName(ns.Plain(name))
    if not typed then return nil, L["Kein Name."] end
    local full, class, ambiguous
    if r.practice then
        -- a practice round knows only its practice raiders and the player
        for _, n in ipairs(r.roster or {}) do
            if ns.SameName(n, typed) then full, class = n, r.classes and r.classes[n] end
        end
    else
        full, class, ambiguous = knownName(typed)
    end
    if not full and r.practice then return nil, L["In der Probe würfeln nur die Probe-Raider und du."] end
    if not full then return nil, ambiguous or L["%s ist nicht in der Gruppe."]:format(typed) end
    -- one player, one entry: a roll from the chat or a tie-break name in another spelling keeps its key
    local key = keyIn(r, r.rolls, full)
    if r.only then
        local tied = keyIn(r, r.only, full)
        if not tied then return nil, L["%s ist nicht am Stechen beteiligt."]:format(full) end
        key = key or tied
    end
    key = key or full
    if awardedAfter(r) then return nil, L["Das Item ist schon vergeben; erst die Vergabe ändern."] end
    if r.mode and ns.PointsManualEntry then
        local pe, pwhy = ns.PointsManualEntry(r, key, class, value, kind)
        if pe then changed() end
        return pe, pwhy
    end
    local e = { name = key, value = value, low = 1, high = high, kind = kind, t = nextSeq(r), class = class, manual = true }
    if not r.rolls[key] then r.order[#r.order + 1] = key end
    r.rolls[key] = e
    plusOf(r, key)
    if r.done then
        ns.RollDecide(r)
        -- a watched round of another loot addon is never announced, so it is never "not announced yet"
        if not r.foreign then r.dirty = true end
    end
    changed()
    return e
end

-- D-209: a roll a raider of the loot council addon reported by addon message (ForeignCouncil.lua) into the
-- running own round r: counted as mainspec 1-100 unless the chat already brought it; readable in a boss fight.
function ns.CouncilRoll(r, name, value)
    if not r or r ~= current or r.done or r.practice or r.foreign or r.mode or not name then return nil end
    local ok, class = inGroup(name)
    if not ok then return nil end
    if r.only and not keyIn(r, r.only, name) then return nil end
    if keyIn(r, r.rolls, name) then return nil end
    value = tonumber(value)
    if not value or value < 1 or value > 100 or value % 1 ~= 0 then return nil end
    r.rolls[name] = { name = name, value = value, low = 1, high = 100, kind = "MS", t = nextSeq(r), class = class }
    r.order[#r.order + 1] = name
    plusOf(r, name)
    changed()
    return r.rolls[name]
end

-- F-279: a roll of a practice raider (or the player's own, drawn on this client) into the running
-- practice round r; kind "MS" or "OS". No chat, no check against the group.
function ns.PracticeRoll(r, name, value, kind, class)
    if not r or r ~= current or r.done or not r.practice or not name then return nil end
    if r.only and not keyIn(r, r.only, name) then return nil end
    local key = keyIn(r, r.rolls, name)
    if key then return nil end
    local high = HIGH[kind]
    value = tonumber(value)
    if not high or not value then return nil end
    r.rolls[name] = { name = name, value = value, low = 1, high = high, kind = kind, t = nextSeq(r),
                      class = class or (r.classes and r.classes[name]) }
    r.order[#r.order + 1] = name
    changed()
    return r.rolls[name]
end

-- Hand rolls of a round.
function ns.ManualRollCount(r)
    local n = 0
    for _, e in pairs(r and r.rolls or {}) do
        if e.manual then n = n + 1 end
    end
    return n
end

-- The round a roll by hand goes into (the running one, else the last finished one up to 10 minutes),
-- or nil: the page Rolls shows "Wurf eintragen" while there is one.
function ns.ManualRollRound() return handRound() end

-- /amisia wurf <Name> <Zahl> [os] and the dialog "Wurf eintragen" of the page Rolls (usage the line
-- the dialog's box gets wrong): the number is the first purely numeric word, the name all before it
-- (Forever names hold a space). Returns the entry, or nil.
function ns.AddRollText(rest, usage)
    if not ns.IsOfficerView() then ns.msg(L["Würfe von Hand nur in der Offiziersansicht."]) return nil end
    local words = {}
    for w in (rest or ""):gmatch("%S+") do words[#words + 1] = w end
    local at
    for i, w in ipairs(words) do
        if w:match("^%d+$") then at = i break end
    end
    if not at or at == 1 then ns.msg(usage or L["Aufruf: /amisia wurf <Name> <Zahl> [os]"]) return nil end
    local name = table.concat(words, " ", 1, at - 1)
    local kind = (words[at + 1] or "ms"):upper()
    local e, why = ns.AddManualRoll(name, words[at], kind)
    if not e then ns.msg(why) return nil end
    ns.msg(L["Wurf eingetragen: %s %d (%s)."]:format(e.name, e.value, e.kind))
    local r = handRound()
    if r and r.done and r.dirty then ns.msg(L["Die Runde ist beendet: \"Ergebnis ansagen\" im Roll-Fenster sagt das neue Ergebnis an."]) end
    return e
end
local function rollCommand(rest) ns.AddRollText(rest) end

---------------------------------------------------------------------------
-- F-273: the rounds survive a /reload of the loot lead (spec docs/specs/2026-12-06-loot-werkzeug.md,
-- part A). PLAYER_LOGOUT (it fires on a /reload too) writes the running round and the finished ones of
-- the last KEEP into AmisiaDB.rollSave; the first PLAYER_ENTERING_WORLD reads them back and always
-- clears the key. A running round goes on with its time left (the raiders' windows keep its round id,
-- so its WE ends them), one whose time ran out during the loading ends at once with its announcement.
-- Rolls typed during the loading screen never reached this client: they are entered by hand.
---------------------------------------------------------------------------
local SAVE_FOR = 5 * 60   -- seconds: a reload (or relog) that took longer starts afresh
local SAVE_ROUNDS = 4     -- the running round and up to three finished ones
local SAVE_LIST = 40      -- entries of a list kept (a raid has 40 at most)

-- A plain copy of v for the saved variables: strings, numbers, booleans and plain tables (no frames,
-- no functions), lists cut to SAVE_LIST entries.
local function plain(v, depth)
    local t = type(v)
    if t == "string" or t == "number" or t == "boolean" then return v end
    if t ~= "table" or depth > 4 or getmetatable(v) ~= nil then return nil end
    local out = {}
    for k, x in pairs(v) do
        local kt = type(k)
        if (kt == "string" or (kt == "number" and k >= 1 and k <= SAVE_LIST)) then
            local c = plain(x, depth + 1)
            if c ~= nil then out[k] = c end
        end
    end
    return out
end

local function saveRounds()
    if type(AmisiaDB) ~= "table" then return end
    AmisiaDB.rollSave = nil
    local at, list = time(), {}
    if current and not current.done and not current.practice then list[1] = current end
    for _, r in ipairs(history) do
        if #list >= SAVE_ROUNDS then break end
        if not r.practice and at - (r.ended or r.started or 0) <= KEEP then list[#list + 1] = r end
    end
    local rounds = {}
    for _, r in ipairs(list) do rounds[#rounds + 1] = plain(r, 1) end
    if #rounds > 0 then AmisiaDB.rollSave = { v = 1, at = at, rounds = rounds } end
end
ns.OnEvent("PLAYER_LOGOUT", saveRounds)

local function isList(v) return type(v) == "table" end

-- Whether a saved round has what the code reads without checking (a damaged file is dropped).
local function validRound(r)
    return type(r) == "table" and tonumber(r.item) and type(r.link) == "string" and type(r.name) == "string"
        and tonumber(r.seconds) and tonumber(r.started) and isList(r.rolls) and isList(r.order) and isList(r.ignored)
        and isList(r.reserved) and isList(r.reservedSet) and isList(r.roster)
        and (r.only == nil or (isList(r.only) and isList(r.onlyList)))
end

local function restoreRounds()
    local s = type(AmisiaDB) == "table" and AmisiaDB.rollSave
    if type(AmisiaDB) == "table" then AmisiaDB.rollSave = nil end
    if type(s) ~= "table" or s.v ~= 1 or type(s.rounds) ~= "table" then return end
    local gone = time() - (tonumber(s.at) or 0)
    if gone < 0 or gone > SAVE_FOR or not (IsInGroup and IsInGroup()) then return end
    -- a round started in this session goes first
    if current or #history > 0 then return end
    local running
    for i = math.min(#s.rounds, SAVE_ROUNDS), 1, -1 do
        local r = s.rounds[i]
        if validRound(r) then
            r.plus = isList(r.plus) and r.plus or {}
            r.hidden = tonumber(r.hidden) or 0
            r.seq = tonumber(r.seq) or #r.order
            if r.done then
                table.insert(history, 1, r)
                last = r
            elseif not running then
                running = r
            end
        end
    end
    if not running and not last then return end
    if not matcher then matcher = ns.BuildMatcher(RANDOM_ROLL_RESULT) end
    local show = last and not last.dirty and last.winner and not awardedAfter(last) and last
    if running then
        current = running
        ns.msg(L["Runde für %s nach dem Neuladen wiederhergestellt. Würfe während des Ladens fehlen: von Hand eintragen."]:format(running.link))
        local left = math.floor((tonumber(running.leftAt) or tonumber(running.seconds)) - gone)
        if left > 0 then
            running.leftAt = left
            startTicker(left)
        else
            finish()
        end
        show = running
    elseif show then
        ns.msg(L["Runde für %s nach dem Neuladen wiederhergestellt."]:format(show.link))
    end
    changed()
    if show and ns.ShowRollFrame then C_Timer.After(1, function() if ns.ShowRollFrame then ns.ShowRollFrame() end end) end
end
local restoreDone
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    if restoreDone then return end
    restoreDone = true
    local ok, err = pcall(restoreRounds)
    if not ok and ns.ReportError then ns.ReportError(err) end
end)

-- MS, OS or SR for an award: what the recipient reserved, rolled or said in the newest round of
-- this item that knows the name (ns.RoundsOf), "-" when none does.
-- A tie-break (r.only) is a plain /roll of the tied names: their kind is the one of the round they tied in.
function ns.RollKind(item, name)
    local tieKind
    for _, r in ipairs(ns.RoundsOf(item)) do
        local kind
        if r.mode then
            local key = keyIn(r, r.rolls, name)
            local e = key and r.rolls[key]
            if e then kind = e.kind == "OS" and "OS" or "MS" end
        else
            if reservedIn(r, name) then
                kind = "SR"
            else
                -- the chat's "Vulo" is the candidate's "Vulo Sturmwind"
                local key = keyIn(r, r.rolls, name)
                local e = key and r.rolls[key]
                if e and e.kind then kind = e.kind end
            end
        end
        if kind then
            if not r.only then return kind end
            tieKind = tieKind or kind
        end
    end
    return tieKind or "-"
end

ns.RegisterSettings{ key = "rolls", label = L["Roll-Runden"], order = 20, group = "raid", pages = { "rolls" }, officer = true, items = {
    { key = "rolls.seconds", type = "slider", label = L["Roll-Dauer (Sekunden)"], default = 20, min = 5, max = 120, step = 1, tip = L["So lange läuft eine Runde. Der Countdown im Chat zählt ihre letzten Sekunden."] },
    { key = "rolls.countdown", type = "toggle", label = L["Countdown ansagen"], default = true,
      tip = L["Sagt bei 10, 5 und 3 Sekunden die Restzeit an."] },
    { key = "rolls.channel", type = "choice", label = L["Ansagekanal"], default = "RAID_WARNING",
      values = { { "RAID_WARNING", L["Schlachtzugswarnung"] }, { "RAID", L["Schlachtzug"] } },
      tip = L["Schlachtzugswarnung nur als Leiter oder Assistent, sonst Schlachtzug."] },
    { key = "rolls.announceEnglish", type = "toggle", label = L["Rundenansage auch auf Englisch"], default = false,
      tip = L["Auf einem deutschen Client eine zweite Zeile auf Englisch, damit Raider mit einem anderen Loot-Addon oder englischem Client sie verstehen: /roll für Mainspec, /roll 99 für Offspec. Die Ansage der Soft-Reserves bekommt ihre Zeilen ebenso auf Englisch."] },
    { key = "rolls.foreignWatch", type = "toggle", label = L["Runden anderer Loot-Addons erkennen"], default = true,
      tip = L["Startet die Lootleitung eine Runde mit einem anderen Loot-Addon, schreibt Amisia die Würfe still mit (keine Ansage). Den Gewinner sagt das andere Addon an."] },
    { key = "rolls.foreignRoll", type = "toggle", label = L["Runden mit Gargul-Raidern teilen"], default = true,
      tip = L["Startest du eine Runde, bekommen Raider mit Gargul ihr Gargul-Fenster (Mainspec 1-100, Offspec 1-99), und deine Vergabe steht in ihrer Gargul-Liste. Startet eine Gargul-Leitung eine Runde, öffnet sich dein Würfel-Fenster mit ihren Knöpfen, auch im Bosskampf. Nichts davon, wenn du Gargul selbst an hast."] },
    { key = "rolls.foreignCouncil", type = "toggle", label = L["Runden mit RCLootCouncil-Raidern teilen"], default = true,
      tip = L["Startest du als Leiter oder Plündermeister eine Runde, bekommen Raider mit RCLootCouncil dessen Fenster: \"Würfeln\" in einer Würfelrunde, Bedarf und Gier in einer Bedarf/Gier-Runde. Leitet jemand mit RCLootCouncil, antwortest du im Würfel-Fenster, und die Antwort landet in seinem Ratsfenster. Nichts davon, wenn du RCLootCouncil selbst an hast."] },
    { key = "rolls.altClick", type = "toggle", label = L["Alt-Klick im Lootfenster startet einen Roll"], default = true,
      tip = L["Ausschalten, wenn ein anderes Loot-Addon Alt-Klick selbst benutzt."] },
    { key = "rolls.bagClick", type = "toggle", label = L["Alt-Klick in den Taschen startet einen Roll"], default = true,
      tip = L["Nur als Lootleitung und nur für Items, die noch handelbar sind. \"Vergeben\" trägt den Gewinner ein, übergeben wird im Handel."] },
    { key = "rolls.clickHints", type = "toggle", label = L["Klick-Tasten im Item-Tooltip zeigen"], default = true,
      tip = L["Zeigt der Lootleitung an Items im Lootfenster und an handelbaren Items in den Taschen, was Alt-, Alt+Shift- und Strg+Shift-Klick tun."] },
    { key = "rolls.lookHint", type = "choice", label = L["Hinweis im Roll-Fenster: Aussehen schon vergeben"], default = "dungeon",
      values = { { "dungeon", L["nur in Dungeons"] }, { "all", L["überall"] }, { "off", L["aus"] } },
      tip = L["Grüne und blaue Items, die beim Aufheben gebunden werden: laut Blizzards Ankündigung bekommen in Dungeons alle Berechtigten das Aussehen schon beim Plündern. Für Schlachtzüge ist das nicht angekündigt."] },
    { key = "rolls.plusScope", type = "choice", label = L["Plus-Eins zählt"], default = "raid", officer = true,
      values = { { "raid", L["Dieser Raid"] }, { "week", L["Diese ID-Woche"] } },
      tip = L["Wie weit die Gewinne eines Spielers zurückgezählt werden. Kennt der Client die Zeit bis zum wöchentlichen Reset nicht, zählt nur dieser Raid."] },
    { key = "rolls.plusOS", type = "toggle", label = L["Plus-Eins zählt auch Offspec"], default = true, officer = true,
      tip = L["Auch Offspec-Gewinne erhöhen das Plus-Eins eines Spielers. Aus: nur Mainspec. Reservierungen, Bank und Entzaubern zählen nie."] },
    { key = "rolls.plusOrder", type = "toggle", label = L["Plus-Eins in der Roll-Reihenfolge"], default = false, officer = true,
      tip = L["Weniger Plus-Eins gewinnt vor dem höheren Wurf, nur bei Mainspec."] },
}}
ns.RegisterSlash("roll", { officer = true, args = L["<Item-Link> [Sekunden] | probe [Item-Link]"], desc = L["Roll-Runde starten"], run = function(rest)
    -- F-279: "probe" (English "practice") starts a practice round only on this client
    local word, tail = rest:match("^(%a+)%s*(.-)$")
    word = word and word:lower()
    if (word == "probe" or word == "practice") and ns.StartPracticeRoll then -- l10n-ok: typed sub-words
        ns.StartPracticeRoll(tail)
        return
    end
    local link, secs = rest:match("^(.-)%s*(%d*)$")
    local ok, why = ns.StartRoll(link, tonumber(secs))
    if not ok then ns.msg(why or L["Aufruf: /amisia roll <Item-Link> [Sekunden]"]) elseif ns.ShowRollFrame then ns.ShowRollFrame() end
end })
ns.RegisterSlash("wurf", { en = "addroll", officer = true, args = L["<Name> <Zahl> [os]"], desc = L["Wurf von Hand in die Runde eintragen"],
    run = rollCommand })
ns.RegisterSlash("rollzeit", { en = "rolltime", officer = true, args = "<5-120>", desc = L["Standard-Dauer einer Roll-Runde"], run = function(rest)
    local ok = ns.Set("rolls.seconds", tonumber(rest))
    ns.msg(ok and L["Roll-Dauer: %d Sekunden."]:format(ns.Get("rolls.seconds")) or L["Aufruf: /amisia rollzeit <5-120>"])
end })
end)
