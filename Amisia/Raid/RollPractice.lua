-- Practice round for the loot lead (F-279, spec docs/specs/2026-12-08-probe-und-fremde-loot-addons.md part A): "Probe" on the Rolls
-- page (or /amisia roll probe [item]) runs a roll round only on this client with six made-up raiders (reserved, plus-one, full
-- bags, pass, silent). Frame and roll window open as in a real round; announcements go only to the own chat with "[Probe]";
-- nothing is sent or recorded. Three cases in turn: plain, tie-break, reservation.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local CASES = 3
local FALLBACK_ITEM = 6948

local RAIDERS = {
    { "Brenna Hain", "PRIEST" },
    { "Torvald Stein", "WARRIOR" },
    { "Ilsa Wind", "MAGE" },
    { "Kaelen Dorn", "ROGUE" },
    { "Mira Feld", "HUNTER" },
    { "Odo Fels", "PALADIN" },
}
local BRENNA, TORVALD, ILSA, KAELEN, MIRA = 1, 2, 3, 4, 5

local case = 0

local function nameOf(i) return RAIDERS[i][1] end

-- The item of the practice: a link or id typed, else the first at-threshold item of the open loot window, else the best
-- equipped item, else the hearthstone. Returns a link or nil.
local function linkOf(id)
    local _, link = ns.ItemInfo(id)
    return ns.Plain(link)
end

local function pickItem(text)
    text = ns.Plain(text)
    if type(text) == "string" and text ~= "" then
        if text:find("|Hitem:", 1, true) then return text end
        local id = tonumber(text:match("^%s*(%d+)%s*$"))
        if id then return linkOf(id) end
    end
    local n = GetNumLootItems and GetNumLootItems() or 0
    if n > 0 and GetLootSlotLink then
        local threshold = tonumber(ns.Plain(_G.GetLootThreshold and _G.GetLootThreshold())) or 2
        for slot = 1, n do
            local link = ns.Plain(GetLootSlotLink(slot))
            local q = GetLootSlotInfo and ns.Plain((select(5, GetLootSlotInfo(slot))))
            if type(link) == "string" and ns.ItemID(link) and (tonumber(q) or 0) >= threshold then return link end
        end
    end
    local best, bestQ
    for slot = 1, 18 do
        local link = GetInventoryItemLink and ns.Plain(GetInventoryItemLink("player", slot))
        if type(link) == "string" and ns.ItemID(link) then
            local q = tonumber(ns.Plain(_G.GetInventoryItemQuality and _G.GetInventoryItemQuality("player", slot))) or 0
            if not bestQ or q > bestQ then best, bestQ = link, q end
        end
    end
    return best or linkOf(FALLBACK_ITEM) or ("|cffffffff|Hitem:%d::::::::::::|h[%s]|h|r"):format(FALLBACK_ITEM, L["Ruhestein"])
end

local function later(r, delay, fn)
    C_Timer.After(delay, function()
        if ns.CurrentRoll() ~= r or r.done then return end
        fn()
    end)
end

local function rollLater(r, i, delay, value, kind)
    later(r, delay, function() ns.PracticeRoll(r, nameOf(i), value, kind, RAIDERS[i][2]) end)
end

local function spread(secs, k, n)
    local last = math.max(2, secs * 0.7)
    return 1.5 + (last - 1.5) * (k - 1) / math.max(1, n - 1)
end

function ns.StartPracticeRoll(rest)
    if not ns.IsOfficerView() then ns.msg(L["Die Probe-Verteilung gibt es in der Offiziersansicht."]) return nil end
    local cur = ns.CurrentRoll()
    if cur and not cur.done and not cur.practice then
        ns.msg(L["Eine echte Runde läuft: erst beenden, dann die Probe."])
        return nil
    end
    local last = ns.LastRoll()
    if last and not last.practice and not last.foreign and last.done and (last.winner or last.tie)
        and time() - (last.ended or 0) <= 600 and ns.RollNextWinner and ns.RollNextWinner(last) and ns.Active and ns.Active() then
        ns.msg(L["Die letzte echte Runde ist noch nicht vergeben: erst vergeben, dann die Probe."])
        return nil
    end
    local link = pickItem(rest)
    if not link or not ns.ItemID(link) then ns.msg(L["Kein Item für die Probe."]) return nil end
    case = case % CASES + 1
    local roster, classes, plus = {}, {}, {}
    for i, e in ipairs(RAIDERS) do
        roster[i] = e[1]
        classes[e[1]] = e[2]
    end
    plus[nameOf(TORVALD)] = case == 2 and 0 or 1
    local my = ns.UnitFullName("player")
    if my then
        roster[#roster + 1] = my
        classes[my] = select(2, UnitClass("player"))
        plus[my] = 0
    end
    local reserved = case == 3 and { nameOf(BRENNA) } or {}
    local secs = math.max(5, math.min(120, math.floor(tonumber(ns.Get("rolls.seconds")) or 20)))
    local what = case == 1 and L["Fall 1 von 3: eine normale Runde; Kaelen Dorn hat volle Taschen."]
        or case == 2 and L["Fall 2 von 3: Gleichstand, danach \"Nochmal\" für das Stechen."]
        or L["Fall 3 von 3: eine Reservierung geht vor."]
    ns.msg(L["[Probe] %s Klick \"Probe\" nochmal für den nächsten Fall."]:format(what))
    local ok, why = ns.StartRoll(link, secs, nil, { practice = case, roster = roster, classes = classes, plus = plus,
                                                   reserved = reserved, copies = 1 })
    if not ok then ns.msg(why or L["Kein Item für die Probe."]) return nil end
    local r = ns.CurrentRoll()
    r.full = { [nameOf(KAELEN)] = true }
    r.passed = r.passed or {}
    local plan
    if case == 1 then
        plan = { { KAELEN, math.random(90, 99), "MS" }, { TORVALD, math.random(40, 85), "MS" },
                 { BRENNA, math.random(10, 60), "MS" }, { ILSA, math.random(80, 99), "OS" } }
    elseif case == 2 then
        local top = 100
        plan = { { TORVALD, top, "MS" }, { KAELEN, top, "MS" }, { BRENNA, math.random(20, 80), "MS" },
                 { ILSA, math.random(50, 99), "OS" } }
    else
        plan = { { BRENNA, math.random(5, 30), "MS" }, { TORVALD, math.random(70, 99), "MS" },
                 { KAELEN, math.random(31, 69), "MS" }, { ILSA, math.random(50, 99), "OS" } }
    end
    for k, p in ipairs(plan) do rollLater(r, p[1], spread(secs, k, #plan + 1), p[2], p[3]) end
    later(r, spread(secs, #plan + 1, #plan + 1), function()
        r.passed[nameOf(MIRA)] = true
        if ns.OnRollChanged then ns.OnRollChanged(r) end
    end)
    if ns.ShowRollFrame then ns.ShowRollFrame() end
    return r
end

-- Rolls.lua (ns.RerollTie): the tie-break of a practice round: tied practice raiders roll again, each a different number;
-- the player, when tied, rolls in the own window.
function ns.PracticeTieBreak(r)
    local ok, why = ns.StartRoll(r.link, 10, r.tie, { practice = r.practice, roster = r.roster, classes = r.classes,
                                                     plus = r.plus, reserved = {}, copies = r.tiePlaces })
    if not ok then return nil, why end
    local tb = ns.CurrentRoll()
    local used, k = {}, 0
    for _, name in ipairs(r.tie) do
        if r.classes and r.classes[name] and name ~= ns.UnitFullName("player") then
            local v
            repeat v = math.random(1, 100) until not used[v]
            used[v] = true
            k = k + 1
            local n = name
            later(tb, 1 + k * 1.5, function() ns.PracticeRoll(tb, n, v, "MS") end)
        end
    end
    if ns.ShowRollFrame then ns.ShowRollFrame() end
    return true
end
end)
