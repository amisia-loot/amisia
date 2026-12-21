-- The quest path of any quest (F-349, D-255): its open pre-quests and itself, each as steps - take
-- it, what it asks (kill, bring, use, explore, carry along) with where, hand it in - with the state
-- the client knows (done, in the log, the log's objectives with their counts) and the next step. The
-- goals, finishers and places come from QUEST_DATA's tables S, M, O and I (tools/build_quests.py); the
-- page Quests shows the path (UI/Pages/Quests.lua), the dungeon quests' cards read the goals.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local Q = ns.Quests
local QS = {}
ns.QuestSteps = QS

local MAX_QUESTS = 15      -- the quests of one path at most (the last ones, as F-135)
local MAX_DEPTH = 30       -- pre-quest levels walked at most
local MAX_NAMES = 3        -- the droppers named in a line

local function plain(v) return ns.Plain and ns.Plain(v) or v end
local function call(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, a, b, c = pcall(f, ...)
    if ok then return a, b, c end
    return nil
end

QS.TEXT = {
    accept = L["Nimm die Quest bei %s an"], acceptAny = L["Nimm die Quest an"],
    acceptItem = L["Die Quest startet durch einen Gegenstand"],
    kill = L["Töte %s"], item = L["Besorge %s"], object = L["Benutze %s"], explore = L["Erkunde den Ort"],
    carry = L["Hab %s dabei"], turnin = L["Gib die Quest bei %s ab"], turninAny = L["Gib die Quest ab"],
    dropsFrom = L["fällt von %s"], inObject = L["in %s"], more = L["+%d Orte"], moreOne = L["+1 Ort"],
    nowhere = L["Ort unbekannt"],
    inside = L["im Dungeon %s"], noGoals = L["Das Ziel siehst du im Questlog, sobald du die Quest hast."],
    fromGiver = L["bekommst du für die Quest"],
}
local T = QS.TEXT

---------------------------------------------------------------------------
-- The data: goals, NPCs, objects, items
---------------------------------------------------------------------------

-- the module's data as it is (QS.Goals and the dungeon cards need no parsed quest index)
local function data()
    if ns.Get and ns.Get("quests.enabled") == false then return nil end
    local d = ns.Data("QUEST_DATA")
    return type(d) == "table" and d or nil
end

local function zoneName(map) return Q.ZoneName(map) end

local thingMemo, memoData = {}, nil

-- An NPC ("n") or object ("o") of the data: { kind, id, name, points (Map.ParsePoints), inside
-- (uiMapID of the instance it only stands in) }, or nil. NPCs: the goals' table M, else the givers'
-- N; the name the NPC scan found in the client's language first (D-104).
local function thing(kind, id)
    local d = data()
    if not d or not id then return nil end
    if memoData ~= d then thingMemo, memoData = {}, d end
    local key = kind .. id
    local kept = thingMemo[key]
    if kept ~= nil then return kept or nil end
    local name, pts, inside
    local s = (kind == "n" and type(d.M) == "table" and d.M[id]) or (kind == "o" and type(d.O) == "table" and d.O[id]) or nil
    if type(s) == "string" then
        name, pts, inside = s:match("^(.-);(.-);(%d*)$")
    elseif kind == "n" and type(d.N) == "table" and type(d.N[id]) == "string" then
        name, pts = d.N[id]:match("^(.-);(.*)$")
    end
    if not name then
        thingMemo[key] = false
        return nil
    end
    if kind == "n" and ns.ScannedNpcName then name = ns.ScannedNpcName(id) or name end
    local Map = ns.Map
    local t = { kind = kind, id = id, name = name ~= "" and name or ("NPC " .. id),
        points = Map and Map.ParsePoints and Map.ParsePoints(pts) or {}, inside = tonumber(inside) or 0 }
    thingMemo[key] = t
    return t
end
QS.Thing = thing

-- An item's name: the client's, else the data's English one.
local function itemName(id)
    local name = plain(call(C_Item and C_Item.GetItemInfo, id))
    if type(name) == "string" and name ~= "" then return name end
    local d = data()
    local s = d and type(d.I) == "table" and d.I[id]
    local n = type(s) == "string" and s:match("^(.-);") or nil
    return (n and n ~= "") and n or ("Item " .. tostring(id))
end
QS.ItemName = itemName

-- Who drops an item and what holds it: a list of things.
local function sourcesOf(id)
    local d = data()
    local s = d and type(d.I) == "table" and d.I[id]
    local out = {}
    if type(s) ~= "string" then return out end
    local _, npcs, objs = s:match("^(.-);(.-);(.*)$")
    for n in (npcs or ""):gmatch("%d+") do out[#out + 1] = thing("n", tonumber(n)) end
    for o in (objs or ""):gmatch("%d+") do out[#out + 1] = thing("o", tonumber(o)) end
    return out
end

-- The goals of a quest: { ender = thing or nil, list = { { kind = "kill" | "item" | "object" |
-- "explore" | "carry", id, thing (kill, object), from (item, carry: the droppers), point (explore) } } },
-- or nil when the data has none.
local KIND = { k = "kill", i = "item", o = "object", e = "explore", s = "carry" }
function QS.Goals(qid)
    local d = data()
    local s = d and type(d.S) == "table" and d.S[qid]
    if type(s) ~= "string" then return nil end
    local ender, goals = s:match("^(.-);(.*)$")
    if not ender then return nil end
    local out = { list = {} }
    local ek, eid = ender:match("^([no])(%d+)$")
    if ek then out.ender = thing(ek, tonumber(eid)) end
    for tok in (goals or ""):gmatch("[^,]+") do
        local k, rest = tok:sub(1, 1), tok:sub(2)
        local kind = KIND[k]
        if kind == "explore" then
            local Map = ns.Map
            local p = Map and Map.ParsePoints and Map.ParsePoints(rest)[1]
            out.list[#out.list + 1] = { kind = kind, point = p }
        elseif kind then
            local id = tonumber(rest)
            if id then
                local g = { kind = kind, id = id }
                if kind == "kill" then g.thing = thing("n", id)
                elseif kind == "object" then g.thing = thing("o", id)
                else g.from = sourcesOf(id) end
                out.list[#out.list + 1] = g
            end
        end
    end
    return out
end

---------------------------------------------------------------------------
-- Places as text
---------------------------------------------------------------------------

local function nearest(points)
    if #points == 0 then return nil end
    return ns.MapNearest and ns.MapNearest(points) or points[1]
end

-- The entrance of the instance a uiMapID names: point or nil (the map data's "N:<name>", D-185).
local function entranceOf(map)
    local d = data()
    local en = d and type(d.Z) == "table" and d.Z[map]
    if not (en and ns.MapPoints and ns.HasData and ns.HasData("MAP")) then return nil end
    return nearest(ns.MapPoints("N:" .. en))
end

-- Where things stand: text ("Alteracgebirge 37, 66 (+2 Orte)", "im Dungeon Die Höhlen des
-- Wehklagens", "Ort unbekannt"), the point a waypoint goes to and every point.
local function placeOf(things)
    local all = {}
    local inside
    for _, t in ipairs(things) do
        for _, p in ipairs(t.points) do all[#all + 1] = p end
        if #t.points == 0 and t.inside > 0 then inside = inside or t.inside end
    end
    local p = nearest(all)
    if p then
        local text = ("%s %s"):format(zoneName(p.map), ns.Map.Coords(p))
        if #all > 1 then text = text .. " (" .. (#all == 2 and T.moreOne or T.more:format(#all - 1)) .. ")" end
        return text, p, all
    end
    if inside then return T.inside:format(zoneName(inside)), entranceOf(inside), {} end
    return T.nowhere, nil, {}
end
QS.PlaceOf = placeOf

local function names(things)
    local out = {}
    for i, t in ipairs(things) do
        if i > MAX_NAMES then
            out[#out] = out[#out] .. " ..."
            break
        end
        out[#out + 1] = t.name
    end
    return table.concat(out, ", ")
end

---------------------------------------------------------------------------
-- The client's state of a quest in the log
---------------------------------------------------------------------------

-- Whether a quest in the log is ready to hand in: C_QuestLog.IsComplete where the client has it, else the
-- quest log's own "complete" (as the dungeon quests do, Amisia_Dungeons/Gear/Dungeons.lua).
local function isReady(qid)
    if not Q.IsActive(qid) then return false end
    local api = _G.C_QuestLog
    if api and type(api.IsComplete) == "function" then return plain(call(api.IsComplete, qid)) == true end
    local i = tonumber(plain(call(_G.GetQuestLogIndexByID, qid)))
    if not i or i <= 0 then return false end
    local ok, _, _, _, _, _, complete = pcall(_G.GetQuestLogTitle, i)
    return ok and tonumber(plain(complete)) == 1
end
QS.IsReady = isReady

-- The log's objectives of a quest: { { text, type, done } } or nil (not in the log, no API).
local function logGoals(qid)
    if not Q.IsActive(qid) then return nil end
    local api = _G.C_QuestLog
    local objs = call(api and api.GetQuestObjectives, qid)
    if type(objs) ~= "table" or #objs == 0 then return nil end
    local out = {}
    for _, o in ipairs(objs) do
        if type(o) == "table" then
            local text = plain(o.text)
            out[#out + 1] = { text = type(text) == "string" and text or "", type = plain(o.type), done = plain(o.finished) == true }
        end
    end
    return #out > 0 and out or nil
end

local function bagCount(id)
    local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    return tonumber(plain(call(f, id))) or 0
end

---------------------------------------------------------------------------
-- The steps of one quest
---------------------------------------------------------------------------

-- the client's objective types for each goal kind
local LOG_TYPE = { kill = "monster", item = "item", object = "object", explore = "event" }

-- A goal as a step: { kind, text, where, point, points, done, progress }.
local function goalStep(g, qid, active, doneQuest)
    local st = { kind = g.kind, qid = qid }
    if g.kind == "kill" or g.kind == "object" then
        local name = g.thing and g.thing.name or ("#" .. g.id)
        st.text = (g.kind == "kill" and T.kill or T.object):format(name)
        st.where, st.point, st.points = placeOf(g.thing and { g.thing } or {})
        st.label = name
    elseif g.kind == "explore" then
        st.text = T.explore
        if g.point then
            st.where, st.point, st.points = ("%s %s"):format(zoneName(g.point.map), ns.Map.Coords(g.point)), g.point, { g.point }
        else
            st.where, st.points = T.nowhere, {}
        end
        st.label = T.explore
    else
        local name = itemName(g.id)
        st.item = g.id
        st.text = (g.kind == "carry" and T.carry or T.item):format(name)
        st.label = name
        if #g.from > 0 then
            local where, p, all = placeOf(g.from)
            local npcs, objs = {}, {}
            for _, t in ipairs(g.from) do
                if t.kind == "n" then npcs[#npcs + 1] = t else objs[#objs + 1] = t end
            end
            local lead = #npcs > 0 and T.dropsFrom:format(names(npcs)) or T.inObject:format(names(objs))
            st.where, st.point, st.points = lead .. " · " .. where, p, all
        elseif g.kind == "carry" then
            st.where, st.points = T.fromGiver, {}
        else
            st.where, st.points = T.nowhere, {}
        end
        if g.kind == "carry" then st.done = doneQuest or (active and bagCount(g.id) > 0) end
    end
    if doneQuest then st.done = true end
    return st
end

-- The steps of quest qid: { qid, title, info (ns.QuestState), status, ready, goalsKnown, steps }.
function QS.QuestSteps(qid, target)
    local info = ns.QuestState(qid)
    if not info then return nil end
    -- a pre-quest is done when it or an alternative is; the quest itself only when it is
    local done = info.status == "done" or (not target and Q.Satisfied(qid))
    local active = info.status == "active"
    local ready = active and isReady(qid)
    local out = { qid = qid, title = info.title, info = info, status = done and "done" or info.status, ready = ready, steps = {} }
    local steps = out.steps
    -- take it
    local _, points, giver = Q.Start(qid)
    local take = { kind = "accept", qid = qid, done = done or active }
    if (info.rec or {}).start == "X" then
        take.text = T.acceptItem
        take.where, take.points = "", {}
    else
        take.text = giver and T.accept:format(giver) or T.acceptAny
        local Map = ns.Map
        local list = Map and Map.ParsePoints and Map.ParsePoints(points) or {}
        local p = nearest(list)
        take.point, take.points = p, list
        take.where = p and ("%s %s"):format(zoneName(p.map), ns.Map.Coords(p)) or T.nowhere
        take.label = giver and L["Questgeber %s"]:format(giver) or info.title
        take.key = "Q:" .. qid
    end
    steps[#steps + 1] = take
    -- what it asks: the log's lines (the client's language, with the counts) with the data's places
    local goals = QS.Goals(qid)
    local list = goals and goals.list or {}
    local log = active and logGoals(qid) or nil
    if log then
        local byType = {}
        for _, g in ipairs(list) do
            local t = LOG_TYPE[g.kind]
            if t then
                byType[t] = byType[t] or {}
                byType[t][#byType[t] + 1] = g
            end
        end
        local used = {}
        for _, o in ipairs(log) do
            local pool = byType[o.type] or {}
            used[o.type] = (used[o.type] or 0) + 1
            local g = pool[used[o.type]]
            local st = g and goalStep(g, qid, true, false) or { kind = "goal", qid = qid, where = "", points = {} }
            st.text, st.done, st.fromLog = o.text ~= "" and o.text or st.text or "?", o.done or ready, true
            steps[#steps + 1] = st
        end
        for _, g in ipairs(list) do
            if g.kind == "carry" then steps[#steps + 1] = goalStep(g, qid, true, false) end
        end
    elseif #list > 0 then
        for _, g in ipairs(list) do steps[#steps + 1] = goalStep(g, qid, active, done) end
    elseif not goals then
        -- the data does not know what it asks (a row in S without goals: nothing but to hand it in); in the
        -- log without objectives there is nothing left to do
        steps[#steps + 1] = { kind = "goal", qid = qid, text = T.noGoals, where = "", points = {}, done = done or active, plain = true }
    end
    out.goalsKnown = #list > 0
    -- hand it in: the finisher, else the giver (most quests go back where they came from)
    local back = { kind = "turnin", qid = qid, done = done }
    local ender = goals and goals.ender
    if ender then
        back.text = T.turnin:format(ender.name)
        back.where, back.point, back.points = placeOf({ ender })
        back.label = L["Abgabe %s"]:format(ender.name)
    else
        back.text = T.turninAny
        back.where, back.points = T.nowhere, {}
    end
    steps[#steps + 1] = back
    -- with everything done but the hand-in, the hand-in comes next
    if ready then
        for _, st in ipairs(steps) do
            if st.kind ~= "turnin" then st.done = true end
        end
    end
    return out
end

-- The goals of a quest as lines "Töte Kobold Vermin · Wald von Elwynn 45, 30 (+1 Orte)" (the dungeon
-- quests' cards, F-349 decision 4); an empty list without goals.
function QS.GoalLines(qid)
    local goals = QS.Goals(qid)
    local out = {}
    for _, g in ipairs(goals and goals.list or {}) do
        local st = goalStep(g, qid, false, false)
        out[#out + 1] = (st.where and st.where ~= "") and (st.text .. " · " .. st.where) or st.text
    end
    return out
end

---------------------------------------------------------------------------
-- The path: the open pre-quests (root first) and the quest
---------------------------------------------------------------------------

-- The quests to do before qid and qid itself, root first: { { qid, done, optional (a breadcrumb, or what
-- only a breadcrumb needs), oneOf (the list it is one of, need) } }. Every quest stands once. A pre-quest group
-- "n of" asks for no more once n are done; else for n of them: those in the log first, then those open to
-- take, then the rest. A done pre-quest is kept (folded on the page) and not walked further.
local STATUS_PICK = { active = 1, open = 2, locked = 3 }
local function walk(qid)
    local out, seen = {}, { [qid] = true }
    local function go(id, depth, opt)
        local rec = Q.Record(id)
        if not rec or depth > MAX_DEPTH then return end
        local pres = {}
        for _, p in ipairs(rec.pre or {}) do
            if not seen[p] and Q.ForMe(p) then pres[#pres + 1] = p end
        end
        local doneN, open = 0, {}
        for _, p in ipairs(pres) do
            if Q.Satisfied(p) then doneN = doneN + 1 else open[#open + 1] = p end
        end
        local need = rec.need
        local group = need and (#pres > need) and { list = pres, need = need } or nil
        if need then
            if doneN >= need then
                open = {}
            else
                local function rank(p)
                    local st = ns.QuestState(p)
                    return st and STATUS_PICK[st.status] or 4
                end
                table.sort(open, function(x, y)
                    local rx, ry = rank(x), rank(y)
                    if rx ~= ry then return rx < ry end
                    return x < y
                end)
                local keep = {}
                for i = 1, math.min(#open, need - doneN) do keep[i] = open[i] end
                open = keep
            end
        end
        -- the done ones, then the open ones with what they need first; a quest an earlier one's walk took
        -- already stands there (seen), once
        for _, p in ipairs(pres) do
            if not seen[p] and Q.Satisfied(p) then
                seen[p] = true
                out[#out + 1] = { qid = p, done = true }
            end
        end
        for _, p in ipairs(open) do
            if not seen[p] then
                seen[p] = true
                local pr = Q.Record(p)
                local crumb = opt or (pr and pr.breadcrumb) or nil
                go(p, depth + 1, crumb)
                out[#out + 1] = { qid = p, optional = crumb, oneOf = group }
            end
        end
    end
    go(qid, 1, nil)
    out[#out + 1] = { qid = qid, target = true }
    return out
end

-- The quest path of qid: { target = qid, quests = { QS.QuestSteps + no (1..), optional, oneOf, target },
-- doneBefore (done pre-quests, folded), cut (earlier ones left out), next (the first open step of a
-- quest that is not optional, with .quest), done, total (the quests that count) }. nil for a quest the
-- data does not know.
function QS.Path(qid)
    qid = tonumber(qid)
    if not (qid and ns.QuestState(qid)) then return nil end
    local list = walk(qid)
    local path = { target = qid, quests = {}, doneBefore = 0, cut = 0, done = 0, total = 0 }
    local open = {}
    for _, e in ipairs(list) do
        if e.done and not e.target then
            path.doneBefore = path.doneBefore + 1
            path.done, path.total = path.done + 1, path.total + 1
        else
            open[#open + 1] = e
        end
    end
    if #open > MAX_QUESTS then
        path.cut = #open - MAX_QUESTS
        local keep = {}
        for i = path.cut + 1, #open do keep[#keep + 1] = open[i] end
        open = keep
    end
    path.doneList = {}
    for _, e in ipairs(list) do
        if e.done and not e.target then path.doneList[#path.doneList + 1] = e.qid end
    end
    -- the quests left out count as open required ones; only required quests get a number
    path.total = path.total + path.cut
    local no = path.doneBefore + path.cut
    for _, e in ipairs(open) do
        local q = QS.QuestSteps(e.qid, e.target)
        if q then
            q.optional, q.oneOf, q.target = e.optional, e.oneOf, e.target
            path.quests[#path.quests + 1] = q
            if not q.optional then
                no = no + 1
                q.no = no
                path.total = path.total + 1
                if q.status == "done" then path.done = path.done + 1 end
            end
            if not path.next and not q.optional and q.status ~= "done" then
                for _, st in ipairs(q.steps) do
                    if not st.done then
                        st.now = true
                        path.next = st
                        st.quest = q
                        break
                    end
                end
            end
        end
    end
    return path
end

-- Sets the map target to a step's place: true, or nil and why.
function QS.Go(st)
    if not (st and st.point) then return nil, L["Für diesen Schritt kennt Amisia keinen Ort."] end
    if not ns.MapSetPoint then return nil, L["Keine Kartendaten für diesen Client."] end
    return ns.MapSetPoint(st.point, st.label or st.text, st.key)
end

-- Sets the target and opens the world map there.
function QS.ShowOnMap(st)
    local ok, why = QS.Go(st)
    if not ok then return nil, why end
    if ns.MapShowOnWorldMap then ns.MapShowOnWorldMap(st.point) end
    return true
end
end)
