-- "Wer braucht das?": the loot lead asks (UQ) while announcing; every raider client answers (UA) from its own gear and
-- wishlist whether an item is an upgrade, a wish or nothing. Questions count only from the elected loot lead with a
-- verified officer rank, answers only from guild members in the group. Kept 30 minutes in memory, shown to officers
-- only; never in raid chat.
-- Clients without the raid module answer nothing (F-202).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local KEEP = 1800
local REPEAT_GAP = 120
local MAX_ITEMS = 8
local UA_TEXT = 250
local ASK_TTL = 600
local ANSWER_TTL = 600
local ANSWER_SPREAD = 2
local ANSWERS_MAX, ANSWER_WINDOW = 10, 60
local WER_WAIT = 5
local TIP_NAMES = 8
local MAX_GAIN = 99999
local MAX_TENTHS = 9999
local LEAD_HELLO_FOR = 12 * 3600
local GREEN = { 0.3, 0.9, 0.45 }
local MASTER = (Enum and Enum.LootMethod and Enum.LootMethod.Masterlooter) or 2

local questions = {}
local needs = {}
local askedLists = {}
local answeredQ = {}
local answerTimes = {}

local function now() return GetTime() end

local report = ns.ReportError

local function sweep()
    local t = now()
    for qid, q in pairs(questions) do
        if t - q.at >= KEEP then questions[qid] = nil end
    end
    for id, n in pairs(needs) do
        if t - n.at >= KEEP then needs[id] = nil end
    end
    for key, at in pairs(askedLists) do
        if t - at >= REPEAT_GAP then askedLists[key] = nil end
    end
    for key, at in pairs(answeredQ) do
        if t - at >= KEEP then answeredQ[key] = nil end
    end
end

local homeRaid = ns.HomeRaid

local function clean(name)
    return (tostring(name or "?"):gsub("[%c|]", ""))
end

local function masterLooter()
    local _, method, partyID, raidID = ns.LootMethod()
    if method ~= MASTER then return nil end
    if raidID then
        local name = ns.Plain((GetRaidRosterInfo(raidID)))
        return type(name) == "string" and ns.FullName(name) or nil
    end
    if type(partyID) ~= "number" or IsInRaid() then return nil end
    if partyID == 0 then return ns.UnitFullName("player") end
    local raw, second = UnitName("party" .. partyID)
    return ns.FullName(ns.Plain(raw), ns.Plain(second))
end

-- Whether name leads the group: raid units in a raid, else party units ("raidN" does not exist in a party).
local function isLeader(name)
    local roster = ns.GroupRoster()
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() or 0 do
            local n = ns.Plain((GetRaidRosterInfo(i)))
            if type(n) == "string" and ns.SameNameIn(n, name, roster) then
                return ns.Plain(UnitIsGroupLeader("raid" .. i)) == true
            end
        end
        return false
    end
    for i = 0, 4 do
        local unit = i == 0 and "player" or ("party" .. i)
        local raw, second = UnitName(unit)
        local n = ns.FullName(ns.Plain(raw), ns.Plain(second))
        if n and ns.SameNameIn(n, name, roster) then
            return ns.Plain(UnitIsGroupLeader(unit)) == true
        end
    end
    return false
end

-- The group's leader now, nil when it cannot be told (F-317: the SR round's question when he changes).
function ns.GroupLeaderNow()
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() or 0 do
            if ns.Plain(UnitIsGroupLeader("raid" .. i)) == true then return ns.FullName(ns.Plain((GetRaidRosterInfo(i)))) end
        end
        return nil
    end
    for _, n in ipairs(ns.GroupRoster()) do
        if isLeader(n) then return n end
    end
    return nil
end

-- The master looter now (also over group loot, F-301), nil without one (F-317: the SR round may go to him).
function ns.MasterLooterNow()
    return ns.GroupLoot and ns.GroupLoot.Master() or masterLooter()
end

-- A group of five: its leader or master looter hands out the loot (D-38).
function ns.IsPartyLootName(name)
    if type(name) ~= "string" or IsInRaid() or not ns.HomeGroup() then return false end
    local ml = masterLooter()
    return isLeader(name) or (ml ~= nil and ns.SameNameIn(ml, name, ns.GroupRoster()))
end

-- Whether name leads the loot: the keeper of the running raid, the master looter (also over group loot, F-301; else the
-- raid leader), or a verified officer whose last hello said loot lead ("Immer ich").
local function isLead(name)
    local keeper = ns.SyncKeeperName and ns.SyncKeeperName()
    if keeper and ns.SameName(keeper, name) then return true end
    local ml = ns.GroupLoot and ns.GroupLoot.Master() or masterLooter()
    if ml then
        if ns.SameName(ml, name) then return true end
    elseif isLeader(name) then
        return true
    end
    local d = AmisiaDB and type(AmisiaDB.sync) == "table" and AmisiaDB.sync.seen
    if type(d) == "table" then
        for seenName, e in pairs(d) do
            if type(e) == "table" and ns.SameName(seenName, name) and type(e.flags) == "string" and e.flags:find("L", 1, true)
                and time() - (tonumber(e.at) or 0) < LEAD_HELLO_FOR then
                return true
            end
        end
    end
    return false
end

ns.IsLootLeadName = isLead

-- Whether name is the master looter, else the raid leader without master loot: who may start a round of another loot
-- addon Amisia follows (RollWatch.lua; no keeper, no hello).
function ns.IsLootBossName(name)
    if type(name) ~= "string" then return false end
    local ml = masterLooter()
    if ml then return ns.SameName(ml, name) end
    return isLeader(name)
end

local function shareOn()
    return ns.CommReady() and ns.Get("need.share") ~= false
end

local function newQid()
    for _ = 1, 20 do
        local qid = ("%04x"):format(math.random(0, 65535))
        if not questions[qid] then return qid end
    end
    return ("%04x"):format(math.random(0, 65535))
end

local function canAsk()
    if not ns.CommReady() then return false, L["Addon-Nachrichten sind aus oder nicht verfügbar."], "off" end
    if not ns.IsOfficerView() or not ns.IsLootLead() then return false, L["Fragen kann nur die Lootleitung."], "lead" end
    if not homeRaid() then return false, L["Fragen nur in einer eigenen Raidgruppe."], "raid" end
    if not ns.SelfIsOfficer() then return false, L["Fragen nur mit Offiziersrang: die Raider antworten sonst nicht."], "rank" end
    return true
end

function ns.NeedCanAsk()
    return canAsk()
end

-- Asks the raid who needs the items (ids or links, at most 8). Returns the question's number, or nil, the reason and
-- a code ("recent": asked within 2 minutes).
function ns.NeedAsk(items)
    local can, why, code = canAsk()
    if not can then return nil, why, code end
    local ids, set = {}, {}
    for _, x in ipairs(type(items) == "table" and items or { items }) do
        local id = tonumber(x) or ns.ItemID(ns.Plain(x))
        if id and id >= 1 and id <= 999999 and id % 1 == 0 and not set[id] and #ids < MAX_ITEMS then
            set[id] = true
            ids[#ids + 1] = id
        end
    end
    if #ids == 0 then return nil, L["Kein Item."], "noitem" end
    sweep()
    local sorted = {}
    for i, id in ipairs(ids) do sorted[i] = id end
    table.sort(sorted)
    local key = table.concat(sorted, ",")
    if askedLists[key] then return nil, L["Diese Items wurden gerade erst gefragt."], "recent" end
    local qid = newQid()
    local ok, err = ns.CommSend("UQ", { qid, table.concat(ids, ",") }, "RAID", nil, { ttl = ASK_TTL, key = "UQ:" .. qid })
    if not ok then return nil, err, "send" end
    local t = now()
    askedLists[key] = t
    questions[qid] = { items = set, at = t }
    for _, id in ipairs(ids) do needs[id] = { qid = qid, at = t, t = time(), answers = {} } end
    ns.Fire("NEED", ids)
    return qid
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- One item as "id:art:gain:pct:slot": U upgrade, W wish (prio in the gain field), - nothing. Since 2.43 (D-54) an
-- upgrade's slot carries the whole output's change in tenths of a percent ("BACK-16" = +1.6 %); older versions read the
-- slot as unknown and keep the slot percent in pct.
local function answerFor(id)
    local nothing = id .. ":-:0:0:-"
    local okOwned, owned = pcall(ns.BisOwned, id)
    if not okOwned or owned then return nothing end
    local ok, u = pcall(ns.UpgradeOf, id)
    local slot = ok and type(u) == "table" and u.slotKey
    if type(slot) == "string" and slot:match("^[%w_]+$") and u.up then
        local total = type(u.total) == "number" and ("-%d"):format(clamp(math.floor(u.total * 10 + 0.5), 0, MAX_TENTHS)) or ""
        return ("%d:U:%d:%d:%s%s"):format(id, clamp(math.floor(u.gain + 0.5), 0, MAX_GAIN), clamp(u.pct or 999, 0, 999), slot, total)
    end
    local c = ns.BisChar and ns.BisChar()
    local w = c and type(c.wish) == "table" and c.wish[id]
    if type(w) == "table" then
        return ("%d:W:%d:0:-"):format(id, clamp(math.floor(tonumber(w.prio) or 2), 1, 3))
    end
    return nothing
end

local function answer(sender, name, qid, list)
    -- Upgrades and wishes are the module Ausrüstung's (F-228).
    if not ns.HasModule("gear") or not ns.Gear or not ns.Gear.Available() then return end
    local mark = name:lower() .. ":" .. qid
    if answeredQ[mark] then return end
    local t = now()
    local recent = {}
    for _, at in ipairs(answerTimes) do
        if t - at < ANSWER_WINDOW then recent[#recent + 1] = at end
    end
    answerTimes = recent
    if #answerTimes >= ANSWERS_MAX then return end
    local entries = {}
    for id in (list .. ","):gmatch("([^,]*),") do
        id = tonumber(id)
        if id then
            local ok, e = pcall(answerFor, id)
            if ok then entries[#entries + 1] = e else report(e) entries[#entries + 1] = id .. ":-:0:0:-" end
        end
    end
    if #entries == 0 then return end
    local room = UA_TEXT - #("1UA\t" .. qid .. "\t")
    local chunks, cur = {}, nil
    for _, e in ipairs(entries) do
        if #e <= room then
            if cur and #cur + 1 + #e <= room then
                cur = cur .. "," .. e
            else
                if cur then chunks[#chunks + 1] = cur end
                cur = e
            end
        end
    end
    if cur then chunks[#chunks + 1] = cur end
    local sent = false
    for i, chunk in ipairs(chunks) do
        local ok = ns.CommSend("UA", { qid, chunk }, "WHISPER", sender,
            { jitter = ANSWER_SPREAD, ttl = ANSWER_TTL, key = "UA:" .. qid .. ":" .. i })
        sent = sent or ok == true
    end
    if not sent then return end
    answeredQ[mark] = t
    answerTimes[#answerTimes + 1] = t
end

ns.CommOn("UQ", function(sender, f, chan)
    if chan ~= "RAID" or not shareOn() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    local qid, list = f[1], f[2]
    ns.TrustWait(name, "officer", function(ok)
        if not ok or not shareOn() or not ns.InMyGroup(name) or not isLead(name) then return end
        sweep()
        answer(sender, name, qid, list)
    end)
end)

local function record(name, qid, list)
    local q = questions[qid]
    if not q then return end
    local low = name:lower()
    local changed = {}
    for entry in (list .. ","):gmatch("([^,]*),") do
        local id, art, gain, pct, slot = entry:match("^(%d+):([UW%-]):(%-?%d+):(%d+):([%w_%-]+)$")
        id = tonumber(id)
        local n = id and needs[id]
        if n and q.items[id] and n.qid == qid then
            local a = { name = clean(name), art = art }
            if art == "U" then
                a.gain, a.pct = clamp(tonumber(gain) or 0, 0, MAX_GAIN), clamp(tonumber(pct) or 0, 0, 999)
                local base, tenths = slot:match("^([%w_]+)%-(%d+)$")
                if base then
                    slot, a.total = base, clamp(tonumber(tenths) or 0, 0, MAX_TENTHS) / 10
                else
                    a.alt = true
                end
                a.slot = (ns.BIS_SLOT_NAME and ns.BIS_SLOT_NAME[slot]) and slot or nil
            elseif art == "W" then
                a.prio = clamp(tonumber(gain) or 2, 1, 3)
            end
            n.answers[low] = a
            changed[#changed + 1] = id
        end
    end
    if #changed > 0 then ns.Fire("NEED", changed) end
end

ns.CommOn("UA", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    sweep()
    if not questions[f[1]] then return end
    local name = ns.TrustName(sender)
    if not name then return end
    local qid, list = f[1], f[2]
    ns.TrustWait(name, "member", function(ok)
        if not ok or not ns.InMyGroup(name) then return end
        sweep()
        record(name, qid, list)
    end)
end)

local function byPct(a, b)
    local va, vb = ns.UpgradeSortValue(a), ns.UpgradeSortValue(b)
    if va ~= vb then return va > vb end
    return a.name:lower() < b.name:lower()
end
local function byPrio(a, b)
    if a.prio ~= b.prio then return a.prio > b.prio end
    return a.name:lower() < b.name:lower()
end

-- Raid members with Amisia (an accepted hello) but this client; with since, only hellos naming that version or newer.
-- Asked for every roll line and every second of a round, so the list is cached per frame, group index and seen list.
local memo = {}
local function expected(since)
    local out = {}
    local d = AmisiaDB and type(AmisiaDB.sync) == "table" and AmisiaDB.sync.seen
    if type(d) ~= "table" then return out end
    local me = ns.UnitFullName("player")
    local at, group, rev = GetTime(), ns.GroupIndex(), ns.VersionSeenRev and ns.VersionSeenRev() or 0
    local m = memo[since or false]
    if not (m and m.at == at and m.group == group and m.seen == d and m.rev == rev and m.me == me) then
        local list = {}
        for name, e in pairs(d) do
            if type(name) == "string" and type(e) == "table" and (tonumber(e.p) or 0) >= 1 and not ns.SameName(name, me) and ns.InMyGroup(name)
                and not ns.VersionWithoutRaid(e)
                and (not since or (type(e.v) == "string" and e.v:match("^%d+%.%d+%.%d+$") and ns.CompareVersion(e.v, since) >= 0)) then
                list[#list + 1] = name
            end
        end
        table.sort(list, function(a, b) return a:lower() < b:lower() end)
        m = { at = at, group = group, seen = d, rev = rev, me = me, list = list }
        memo[since or false] = m
    end
    for i, name in ipairs(m.list) do out[i] = name end
    return out
end
ns.AmisiaInGroup = expected

-- Who needs an item of the current loot: { up = { { name, gain, pct, total, alt, slot } } (best first; alt: an older
-- Amisia sent only the slot percent), wish = { { name, prio } }, none, asked, missing, without = { names }, at }; nil
-- when not asked in the last 30 minutes.
function ns.NeedOf(item)
    sweep()
    local id = tonumber(item) or ns.ItemID(item)
    local n = id and needs[id]
    if not n then return nil end
    local out = { up = {}, wish = {}, none = 0, asked = 0, missing = 0, without = {}, at = n.t }
    local answered = {}
    for _, a in pairs(n.answers) do
        answered[#answered + 1] = a.name
        if a.art == "U" then
            out.up[#out.up + 1] = { name = a.name, gain = a.gain, pct = a.pct, total = a.total, alt = a.alt, slot = a.slot }
        elseif a.art == "W" then
            out.wish[#out.wish + 1] = { name = a.name, prio = a.prio }
        else
            out.none = out.none + 1
        end
    end
    table.sort(out.up, byPct)
    table.sort(out.wish, byPrio)
    local count = #answered
    for _, name in ipairs(expected()) do
        local hit = false
        for _, a in ipairs(answered) do
            if ns.SameName(a, name) then hit = true break end
        end
        if not hit then
            out.without[#out.without + 1] = name
            count = count + 1
        end
    end
    out.missing = #out.without
    out.asked = count
    return out
end

local PRIO_WORD = { [3] = L["hoch##Prio"], [2] = L["mittel##Prio"], [1] = L["niedrig##Prio"] }

local function upText(e)
    local slot = e.slot and ns.BIS_SLOT_NAME and ns.BIS_SLOT_NAME[e.slot]
    return ("%s %s%s"):format(e.name, ns.UpgradePctText(e), slot and (" (" .. slot .. ")") or "")
end

local function wishText(e)
    return L["%s Wunsch (%s)"]:format(e.name, PRIO_WORD[e.prio] or PRIO_WORD[2])
end

-- "Anna +12 % (Brust), Bob Wunsch (hoch) · 2 ohne Upgrade · 5 ohne Antwort", or nil when not asked in 30 minutes.
function ns.NeedText(item)
    local need = ns.NeedOf(item)
    if not need then return nil end
    local parts = {}
    for _, e in ipairs(need.up) do parts[#parts + 1] = upText(e) end
    for _, e in ipairs(need.wish) do parts[#parts + 1] = wishText(e) end
    local text
    if #parts > 0 then
        text = table.concat(parts, ", ")
    elseif need.none > 0 then
        text = L["niemand"]
    else
        text = L["noch keine Antworten"]
    end
    if need.none > 0 then text = text .. L[" · %d ohne Upgrade"]:format(need.none) end
    if need.missing > 0 then text = text .. L[" · %d ohne Antwort"]:format(need.missing) end
    return text
end

function ns.NeedLines(item)
    local need = ns.NeedOf(item)
    if not need then return nil end
    local out = {}
    for _, e in ipairs(need.up) do out[#out + 1] = upText(e) end
    for _, e in ipairs(need.wish) do out[#out + 1] = wishText(e) end
    if need.none > 0 then out[#out + 1] = L["%d ohne Upgrade"]:format(need.none) end
    if need.missing > 0 then out[#out + 1] = L["ohne Antwort: %s"]:format(table.concat(need.without, ", ")) end
    if #out == 0 then out[1] = L["Noch keine Antworten."] end
    return out
end

-- The award dialog's picker values: guild wishers first, then clients that answered upgrade (best first) and wish;
-- values stay the names.
function ns.NeedAwardValues(item, values)
    if not item or not ns.IsOfficerView() then return values end
    local need = ns.NeedOf(item)
    if not need or (#need.up == 0 and #need.wish == 0) then return values end
    local names = {}
    for i, v in ipairs(values) do names[i] = v.value end
    local function find(name)
        for i, v in ipairs(values) do
            if v.text == v.value and ns.SameNameIn(name, v.value, names) then return i end
        end
        return nil
    end
    local taken, mid = {}, {}
    for _, e in ipairs(need.up) do
        local i = find(e.name)
        if i and not taken[i] then
            taken[i] = true
            mid[#mid + 1] = { value = values[i].value, text = L["%s (Upgrade %s)"]:format(values[i].value, ns.UpgradePctText(e)) }
        end
    end
    for _, e in ipairs(need.wish) do
        local i = find(e.name)
        if i and not taken[i] then
            taken[i] = true
            mid[#mid + 1] = { value = values[i].value, text = L["%s (Wunsch %s)"]:format(values[i].value, PRIO_WORD[e.prio] or PRIO_WORD[2]) }
        end
    end
    if #mid == 0 then return values end
    local out, placed = {}, false
    for i, v in ipairs(values) do
        if not placed and v.text == v.value then
            for _, m in ipairs(mid) do out[#out + 1] = m end
            placed = true
        end
        if not taken[i] then out[#out + 1] = v end
    end
    if not placed then
        for _, m in ipairs(mid) do out[#out + 1] = m end
    end
    return out
end

function ns.NeedTooltipText(item)
    local need = ns.NeedOf(item)
    if not need or (#need.up == 0 and #need.wish == 0) then return nil end
    local shown = {}
    for _, e in ipairs(need.up) do shown[#shown + 1] = ("%s %s"):format(e.name, ns.UpgradePctText(e)) end
    for _, e in ipairs(need.wish) do shown[#shown + 1] = e.name end
    if #shown > TIP_NAMES then
        return L["Upgrade für: %s und %d weitere"]:format(table.concat(shown, ", ", 1, TIP_NAMES), #shown - TIP_NAMES)
    end
    return L["Upgrade für: %s"]:format(table.concat(shown, ", "))
end

ns.OnItemTooltip("need", function(tip, _, id)
    if not ns.IsOfficerView() or ns.Get("need.tooltip") == false then return false end
    local text = ns.NeedTooltipText(id)
    if not text then return false end
    tip:AddLine(text, GREEN[1], GREEN[2], GREEN[3])
    return true
end)

ns.RegisterSettings{ key = "need", label = L["Wer braucht das?"], order = 22, group = "raid", pages = { "rolls", "awards" }, items = {
    { key = "need.share", type = "toggle", label = L["Der Lootleitung meine Upgrades nennen"], default = true,
      tip = L["Fragt die Lootleitung \"Wer braucht das?\", antwortet Amisia, ob das Item ein Upgrade für dich ist."] },
    { key = "need.ask", type = "toggle", label = L["Beim Ansagen fragen, für wen ein Item ein Upgrade ist"], default = true, officer = true,
      tip = L["Mit der Loot-Ansage fragt Amisia die Raider, für wen ein Item ein Upgrade ist."] },
    { key = "need.tooltip", type = "toggle", label = L["Tooltip-Zeile Upgrade für"], default = true, officer = true,
      tip = L["Der Item-Tooltip nennt die Raider, für die das Item laut ihrer Antwort ein Upgrade ist."] },
}}

ns.RegisterSlash("wer", { en = "upgrade", args = L["<Item-Link>"], officer = true,   -- l10n-ok: the German command word
    desc = L["Wer braucht das? Die Raider antworten aus ihrer Ausrüstung"],
    run = function(rest)
        rest = ns.Plain(rest)
        rest = type(rest) == "string" and rest:match("^%s*(.-)%s*$") or ""
        local id = ns.ItemID(rest) or tonumber(rest:match("^(%d+)$") or "")
        if not id then
            ns.msg(L["Aufruf: /amisia wer <Item-Link>"])
            return
        end
        if not ns.IsOfficerView() then
            ns.msg(L["Nur in der Offiziersansicht."])
            return
        end
        local label = rest:find("|H", 1, true) and rest or ("Item " .. id)
        local function tell()
            ns.msg(L["Upgrade für %s: %s"]:format(label, ns.NeedText(id) or L["keine Antworten"]))
        end
        local qid, why, code = ns.NeedAsk({ id })
        if not qid then
            if code == "recent" then return tell() end
            ns.msg(why)
            return
        end
        ns.msg(L["Gefragt, wer %s braucht. Antworten in %d s."]:format(label, WER_WAIT))
        C_Timer.After(WER_WAIT, tell)
    end })
end)
