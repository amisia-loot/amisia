-- The own position in dungeons and raids (ns.PosTrack, F-290, D-218): while a map of Amisia is in view it lets the
-- client follow flight masters one after the other, reads where the client's navigation marker stands on the screen
-- for each, and hands those points to ns.PosSolve, which finds the first place; from there a filter of its own
-- follows the player and the camera from marker to marker (section "The filter").
-- The order of a session (noting what the player follows, doing to it what the client would have done meanwhile,
-- giving it back, the check for somebody else's choice) is adapted from ForeverDungeonRoutes 1.7.0, Locator.lua,
-- Copyright (c) 2026 Checkov23, licensed GPL-3.0-or-later (Amisia: GPL-3.0, LICENSE); see
-- LICENSES/THIRD-PARTY.md. Changed for Amisia (2026-12): states, rest while standing, no call in combat, the
-- priority order, the way walked made good, the smoothing and everything about reading and solving are new here.
--
-- What it lends: the player's followed target (C_SuperTrack). It goes back in the client's priority order when
-- the last viewer closes, the instance is left, the game logs out or reloads (AmisiaDB.posState keeps it over a
-- /reload in combat). One function (act) changes the client's tracking, and it does nothing in combat or the
-- lockdown (D-62); P.Tick reads nothing of it there either. A session needs a viewer (P.Want) and never switches
-- while the world map or the quest log is open (each change closes the quest details) or a tooltip shows. Client
-- frames are only read; the one call into one is SuperTrackedFrame:SetTargetAlphaForState (the client's arrow
-- hides while flight masters are followed). Every value goes through the secret check: a secret one outside a
-- fight, a missing function, flight masters never taken or no marker at all close the feature until the next login.
--
--   P.Supported()            bool, why ("client" | "api" | "data")
--   P.Want(owner, on)        a viewer opens or closes: "journal", "mini", "test" ("test" runs with dungeonmap.live
--                            off, and outdoors)
--   P.State()                "off" "idle" "acquire" "track" "lost" "combat" "yield" "paused" "closed", and why:
--                            paused "map" | "tooltip", yield "choice" | "busy", acquire and lost "nap",
--                            closed "secret" | "refused" | "marker" | "solver", idle "place" | "dead" | "anchors",
--                            off as P.Supported or "setting"
--   P.Fix()                  { x, y, z, inst (0 outdoors), t, r (yards), live, yaw (the camera's, nil when old),
--                            hx, hy (the way walked, nil unknown) } or nil; the same table every time
--   P.Tick(now)              one frame (the OnUpdate of P.frame; a test calls it)
--   P.Note()                 what the client follows now, as AmisiaDB.posState.saved: { kind (the leading one), pinType,
--                            pinID, quest, watched, waypoint, contentType, contentID, vignette; gone: a quest let go
--                            since }; nil when some of it is secret
--   P.GiveBack(saved)        follows that again; false (and no call) in combat or the lockdown
--   ns.Fire("POS_FIX", fix), ns.Fire("POS_STATE", state, why)
--
-- For the diagnostics (Gear/PosDiag.lua), nil unless set, called protected:
--   P.OnSample(t, id, x, y, zoom, kind)   every marker read that counts; x, y in pixels of a picture T.POS.REF_H high
--   P.OnEvent(t, word, a, b)  "state" state, why · "fix" the solver's fix (raw), the place taken from it or nil (it
--                             waits for another that agrees) · "none" why, markers · "refused" id · "foreign" ·
--                             "cleared" (nothing followed any more) · "outranked" · "turned" seconds,
--                             misses (the place was let go; without values: the camera turned during the search) ·
--                             "edges" share of fitting markers at the edge, free (those at the edge count no more) ·
--                             "closed" why · "lent" id · "returned" bool · "error" text
--   P.Counts()                { switches, samples, free, edge, solves, fixes, taken, refused, foreign, cleared, turned,
--                             returned, notReturned, calls, blocked }; blocked: calls held back by the combat check
--   P.Geo()                   the screen's measures of the running session (PosSolve.Geometry), or nil
--   P.Session()               { inst, anchors, rest, lent, edges (false: markers at the edge do not count) } of the
--                             running session, or nil
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local K = ns.Theme.POS

local P = {}
ns.PosTrack = P

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
local sin, cos, atan2, pi = math.sin, math.cos, math.atan2, math.pi

-- Enum.SuperTrackingMapPinType.TaxiNode, Enum.SuperTrackingType and Enum.NavigationState, or their numbers
local TAXI = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.TaxiNode or 2
local OFFER = Enum and Enum.SuperTrackingMapPinType and Enum.SuperTrackingMapPinType.QuestOffer or 1
local TYPE = Enum and Enum.SuperTrackingType or { Quest = 0, UserWaypoint = 1, Content = 4, MapPin = 6, Vignette = 7 }
local NAV = Enum and Enum.NavigationState or { Occluded = 1, InRange = 2 }

local OWNERS = { journal = true, mini = true, test = true }
local owners = {}        -- the viewers now
local state, why = "off", "setting"
local S                  -- the running session
local pending            -- a session that ended and whose target has not gone back yet
local closed             -- why the feature is closed until the next login
local told               -- the chat line about it was said
local fight, fightAt = false, 0   -- PLAYER_REGEN_DISABLED came (before InCombatLockdown says so)
local waitUntil, waitWhy = 0, nil -- no session before (another choice of the target)
local yields = {}        -- when others chose another target
local leftover           -- a flight master the client kept following after the target went back
local fix                -- the place last found (P.Fix)
local fixInst
local moving = false
local clock = 0          -- the time of this frame
local last               -- the time of the last one
local nextLook = 0       -- when a waiting session looks again
local place = { at = -1 } -- where the character stands: where ("inst", "out" or nil), inst, why
local busy = false       -- our own call changes the tracking now
local arrow              -- the opacities of the client's arrow while it is hidden
local counts = {}
local frame = CreateFrame("Frame")
frame:Hide()
P.frame = frame

local function count(k) counts[k] = (counts[k] or 0) + 1 end
local function tell(word, a, b) if P.OnEvent then pcall(P.OnEvent, clock, word, a, b) end end

---------------------------------------------------------------------------
-- Reading the client
---------------------------------------------------------------------------
local function secret(v)
    local f = _G.issecretvalue
    return type(f) == "function" and f(v) and true or false
end

-- fn's first two values; nil where it is missing, fails or tells a secret (then the third value is true).
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    if secret(a) or secret(b) then return nil, nil, true end
    return a, b
end

local function num(v) return type(v) == "number" and v == v and v < math.huge and v > -math.huge and v or nil end

local function api(name) return _G.C_SuperTrack and C_SuperTrack[name] end

-- Whether the client may not be touched now: a fight, a boss fight, the lockdown. What it does not tell counts.
local function locked()
    if type(InCombatLockdown) == "function" then
        local v, _, hidden = ask(InCombatLockdown)
        if v or hidden then return true end
        if fight and clock - fightAt > 1 then fight = false end
    end
    if fight then return true end
    local v, _, hidden = ask(_G.UnitAffectingCombat, "player")
    if v or hidden then return true end
    -- Enum.AddOnRestrictionType: 0 combat, 1 encounter
    return ns.AddOnRestricted(0) or ns.AddOnRestricted(1) or ns.ChatLocked()
end

-- The one way to change what the client follows.
local function act(name, ...)
    if locked() then
        count("blocked")
        return false
    end
    local fn = api(name)
    if type(fn) ~= "function" then return false end
    count("calls")
    busy = true
    local ok = pcall(fn, ...)
    busy = false
    return ok
end

local function shown(f)
    if type(f) ~= "table" or type(f.IsShown) ~= "function" then return false end
    return ask(f.IsVisible or f.IsShown, f) == true
end
local function mapOpen() return shown(_G.WorldMapFrame) or shown(_G.QuestLogFrame) or shown(_G.QuestLogPopupDetailFrame) end

---------------------------------------------------------------------------
-- The player's followed target
---------------------------------------------------------------------------
function P.Note()
    local saved, hidden = {}, false
    local function get(name)
        local a, b, s = ask(api(name))
        if s then hidden = true end
        return a, b
    end
    saved.kind = get("GetHighestPrioritySuperTrackingType")
    saved.pinType, saved.pinID = get("GetSuperTrackedMapPin")
    saved.quest = get("GetSuperTrackedQuestID")
    saved.waypoint = get("IsSuperTrackingUserWaypoint")
    saved.contentType, saved.contentID = get("GetSuperTrackedContent")
    saved.vignette = get("GetSuperTrackedVignette")
    if hidden then return nil end
    if not num(saved.quest) or saved.quest <= 0 then saved.quest = nil end
    if saved.waypoint ~= true then saved.waypoint = nil end
    if saved.quest then
        -- watched: only a quest that was is let go when it no longer is
        saved.watched = ask(C_QuestLog and C_QuestLog.GetQuestWatchType, saved.quest) ~= nil or nil
    end
    return saved
end

local function forget(saved, kind)
    if kind == TYPE.Quest then saved.gone, saved.quest, saved.watched = saved.quest, nil, nil
    elseif kind == TYPE.MapPin then saved.pinType, saved.pinID = nil, nil end
    if saved.kind == kind then saved.kind = nil end
end

-- What the client does to the followed quest by itself, done to the noted target: while a flight master is
-- followed it does nothing. A new quest is followed when nothing else is, one turned in or no longer watched is let go.
local function upkeep(saved, event, quest, watched)
    if not num(quest) or quest <= 0 then return end
    if event == "QUEST_ACCEPTED" then
        if saved.pinType == OFFER and saved.pinID == quest then forget(saved, TYPE.MapPin) end
        local nothing = not (saved.kind or saved.quest or saved.waypoint or saved.pinID or saved.contentID or saved.vignette)
        if nothing and ask(_G.QuestUtils_IsQuestWorldQuest, quest) ~= true
            and ask(_G.QuestUtils_IsQuestBonusObjective, quest) ~= true then
            saved.kind, saved.quest = TYPE.Quest, quest
            saved.watched = ask(C_QuestLog and C_QuestLog.GetQuestWatchType, quest) ~= nil or nil
        end
    elseif saved.quest == quest and (event == "QUEST_TURNED_IN" or watched == false) then
        forget(saved, TYPE.Quest)
    end
end

-- The kinds that go back: whether the client follows it already, and the call that does.
local BACK = {
    { kind = "Quest", has = function(s) return s.quest end,
        is = function(s) return ask(api("GetSuperTrackedQuestID")) == s.quest end,
        set = function(s) return act("SetSuperTrackedQuestID", s.quest) end },
    { kind = "UserWaypoint", has = function(s) return s.waypoint end,
        is = function() return ask(api("IsSuperTrackingUserWaypoint")) == true end,
        set = function() return act("SetSuperTrackedUserWaypoint", true) end },
    { kind = "Content", has = function(s) return s.contentType and s.contentID end,
        is = function(s)
            local a, b = ask(api("GetSuperTrackedContent"))
            return a == s.contentType and b == s.contentID
        end,
        set = function(s) return act("SetSuperTrackedContent", s.contentType, s.contentID) end },
    { kind = "Vignette", has = function(s) return s.vignette end,
        is = function(s) return ask(api("GetSuperTrackedVignette")) == s.vignette end,
        set = function(s) return act("SetSuperTrackedVignette", s.vignette) end },
    { kind = "MapPin", has = function(s) return s.pinType and s.pinID end,
        is = function(s)
            local a, b = ask(api("GetSuperTrackedMapPin"))
            return a == s.pinType and b == s.pinID
        end,
        set = function(s) return act("SetSuperTrackedMapPin", s.pinType, s.pinID) end },
}

function P.GiveBack(saved)
    if locked() then return false end
    saved = type(saved) == "table" and saved or {}
    local log = _G.C_QuestLog
    if saved.quest and log then
        local index = type(log.GetLogIndexForQuestID) == "function" and log.GetLogIndexForQuestID
        local watch = type(log.GetQuestWatchType) == "function" and log.GetQuestWatchType
        if index and ask(index, saved.quest) == nil or saved.watched and watch and ask(watch, saved.quest) == nil then
            forget(saved, TYPE.Quest)
        end
    end
    local hasPoint = C_Map and C_Map.HasUserWaypoint
    if saved.waypoint and type(hasPoint) == "function" and ask(hasPoint) == false then
        saved.waypoint = nil
        if saved.kind == TYPE.UserWaypoint then saved.kind = nil end
    end
    -- the flight master first: it is ours (the player's own comes back below)
    if ask(api("GetSuperTrackedMapPin")) == TAXI then act("ClearSuperTrackedMapPin") end
    -- a quest let go meanwhile may still stand behind it
    if saved.gone and ask(api("GetSuperTrackedQuestID")) == saved.gone then act("SetSuperTrackedQuestID", 0) end
    local top
    for _, k in ipairs(BACK) do
        if k.has(saved) then
            if TYPE[k.kind] == saved.kind then top = k elseif not k.is(saved) then k.set(saved) end
        end
    end
    if top and not (top.is(saved) and ask(api("GetHighestPrioritySuperTrackingType")) == saved.kind) then top.set(saved) end
    return true
end

-- Whether somebody else chose what the client follows now: another map pin than the one lent (or, until the client
-- took the first, the one of the start), another quest, waypoint, content or vignette than at the start, or one of
-- them leading again after a flight master led. What only went away (a quest turned in) is nobody's choice.
local function foreign(s)
    local now = s.now
    local kind, id = ask(api("GetSuperTrackedMapPin"))
    if kind ~= nil then
        local ours = kind == TAXI and (id == s.lent or id == s.before or s.late[id])
        if not ours and not (kind == now.pinType and id == now.pinID) then return true end
    elseif s.led then
        now.pinType, now.pinID = nil, nil
    end
    local quest = ask(api("GetSuperTrackedQuestID"))
    if quest == 0 then quest = nil end
    if quest and quest ~= now.quest then return true end
    now.quest = quest
    local point = ask(api("IsSuperTrackingUserWaypoint")) == true or nil
    if point and not now.waypoint then return true end
    now.waypoint = point
    local a, b = ask(api("GetSuperTrackedContent"))
    if a ~= nil and (a ~= now.contentType or b ~= now.contentID) then return true end
    now.contentType, now.contentID = a, b
    local v = ask(api("GetSuperTrackedVignette"))
    if v ~= nil and v ~= now.vignette then return true end
    now.vignette = v
    if s.led and kind ~= nil then
        local top = ask(api("GetHighestPrioritySuperTrackingType"))
        if top ~= nil and top ~= TYPE.MapPin then return true end
    end
    return false
end

-- The client's arrow: hidden while flight masters are followed, back with the opacities it had.
local function showArrow(on)
    local f = _G.SuperTrackedFrame
    if on == (arrow == nil) or type(f) ~= "table" or type(f.SetTargetAlphaForState) ~= "function" then return end
    if on then
        for st, alpha in pairs(arrow) do pcall(f.SetTargetAlphaForState, f, st, alpha) end
        arrow = nil
        return
    end
    arrow = {}
    local known = type(f.navStateToTargetAlpha) == "table" and f.navStateToTargetAlpha or nil
    for name, alpha in pairs(K.ARROW) do
        local st = NAV[name]
        if st then
            arrow[st] = known and num(ns.Plain(known[st])) or alpha
            pcall(f.SetTargetAlphaForState, f, st, 0)
        end
    end
end

---------------------------------------------------------------------------
-- States
---------------------------------------------------------------------------
local drive   -- shows or hides the frame, below

local function setState(st, w)
    if st == state and w == why then return end
    state, why = st, w
    tell("state", st, w)
    ns.Fire("POS_STATE", st, w)
end

local function keep(s)
    if not AmisiaDB then return end
    AmisiaDB.posState = s and { v = 1, borrowed = s.lent, saved = s.saved } or nil
end

-- Gives a session's target back if nobody chose another meanwhile. Only outside of combat.
local function settle(s)
    local other
    if s.recover then
        -- after a /reload: only when the flight master is still followed
        local kind, id = ask(api("GetSuperTrackedMapPin"))
        other = not (kind == TAXI and id == s.lent)
    else
        other = s.other or foreign(s)
    end
    if other then
        -- the new choice stands; only our own flight master goes
        local kind, id = ask(api("GetSuperTrackedMapPin"))
        if kind == TAXI and (id == s.lent or s.late and s.late[id]) then act("ClearSuperTrackedMapPin") end
        count("notReturned")
    else
        if s.lent or s.recover then P.GiveBack(s.saved) end
        local kind, id = ask(api("GetSuperTrackedMapPin"))
        leftover = kind == TAXI and id == s.lent and not (s.saved.pinType == TAXI and s.saved.pinID == id) and id or nil
        count("returned")
    end
    tell("returned", not other)
    showArrow(true)
    keep(nil)
end

-- Ends the session. other: somebody else chose the target, it stays.
local function stop(other)
    local s = S
    if not s then return end
    S = nil
    s.other = other or s.other
    if fix then fix.live = false end
    if locked() or mapOpen() then pending = s else settle(s) end
end

local function close(reason)
    closed = reason
    tell("closed", reason)
    stop()
    fix = nil
    setState("closed", reason)
    drive()
    if not told then
        told = true
        ns.msg(L["Das Spiel zeigt deine Position hier nicht."])
    end
end

local function yield()
    count("foreign")
    tell("foreign")
    local n = 0
    for i = #yields, 1, -1 do
        if clock - yields[i] > K.YIELD_SPAN then table.remove(yields, i) else n = n + 1 end
    end
    yields[#yields + 1] = clock
    if n + 1 >= K.YIELD_MANY then
        waitUntil, waitWhy = clock + K.YIELD_LONG, "busy"
        wipe(yields)
    else
        waitUntil, waitWhy = clock + K.YIELD, "choice"
    end
    stop(true)
    setState("yield", waitWhy)
end

local NEEDS = { "SetSuperTrackedMapPin", "GetSuperTrackedMapPin", "ClearSuperTrackedMapPin" }
function P.Supported()
    if not ns.FOREVER then return false, "client" end
    local N = _G.C_Navigation
    for _, name in ipairs(NEEDS) do
        if type(api(name)) ~= "function" then return false, "api" end
    end
    if not N or type(N.GetFrame) ~= "function" or not _G.WorldFrame or type(_G.GetCameraZoom) ~= "function" then return false, "api" end
    if not (ns.PosSolve and ns.PosFloor and ns.HasData("NAV_ANCHORS") and ns.HasData("DUNGEON_MAPS")) then
        return false, "data"
    end
    return true
end

local function enabled() return owners.test or ns.Get("dungeonmap.live") == true end
local function wanted() return next(owners) ~= nil end

-- Where the character stands: "inst" with its rectangle, "out" for the self-test outdoors, or nil and why.
local function look()
    if place.at == clock then return place.where, place.why end
    place.at, place.where, place.why = clock, nil, "place"
    if ask(_G.UnitIsDeadOrGhost, "player") == true then
        place.why = "dead"
        return nil, "dead"
    end
    if ns.InPvPInstance() or ns.InBattlefield() then return nil, "place" end
    local inst = ns.RunTimes.InstanceNow()
    if inst then
        if place.inst ~= inst then
            local tm = ns.PosFloor.Map(inst)
            place.inst, place.hint = inst, tm and ns.PosFloor.Bounds(tm) or nil
        end
        if place.hint then place.where, place.why = "inst", nil end
    elseif owners.test and ask(_G.IsInInstance) ~= true and type(_G.UnitPosition) == "function" then
        local ok, x, y, z = pcall(UnitPosition, "player")
        x, y, z = ok and num(ns.Plain(x)) or nil, ok and num(ns.Plain(y)) or nil, ok and num(ns.Plain(z)) or 0
        if x and y then
            -- a new test begins around where the player stands now, not where the last one stood
            if place.inst ~= 0 or not S then
                place.inst = 0
                place.hint = { minX = x - 200, maxX = x + 200, minY = y - 200, maxY = y + 200, x = x, y = y, z = z }
            end
            place.where, place.why = "out", nil
        end
    end
    return place.where, place.why
end

---------------------------------------------------------------------------
-- Flight masters
---------------------------------------------------------------------------
-- The flight masters for rectangle hint: own side and neutral, K.AWAY outside of it, one direction after the other,
-- the nearest of each first. The first K.ANCHORS are used, the others step in for refused ones.
local function anchors(hint)
    local all = ns.Data("NAV_ANCHORS")
    local own = ns.OwnFaction()
    local mask = own == "A" and 1 or own == "H" and 2 or 3
    local midX, midY = (hint.minX + hint.maxX) / 2, (hint.minY + hint.maxY) / 2
    local sectors = {}
    for i = 1, K.SECTORS do sectors[i] = {} end
    for id, text in pairs(all or {}) do
        local x, y, z, side = tostring(text):match("^([^:]+):([^:]+):([^:]+):([^:]+)$")
        x, y, z, side = tonumber(x), tonumber(y), tonumber(z), tonumber(side)
        if type(id) == "number" and x and y and z and side and (side == 3 or mask == 3 or side == mask) then
            local dx = max(hint.minX - x, 0, x - hint.maxX)
            local dy = max(hint.minY - y, 0, y - hint.maxY)
            if dx * dx + dy * dy >= K.AWAY * K.AWAY then
                dx, dy = x - midX, y - midY
                local k = floor((atan2(dy, dx) + pi) / (2 * pi) * K.SECTORS) % K.SECTORS + 1
                table.insert(sectors[k], { id = id, xw = x, yw = y, zw = z, d = dx * dx + dy * dy })
            end
        end
    end
    local deepest = 0
    for _, list in ipairs(sectors) do
        table.sort(list, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.id < b.id end)
        deepest = max(deepest, #list)
    end
    local out = {}
    for row = 1, deepest do
        -- three directions on each time, so that neighbours in the list lie far apart
        for i = 0, K.SECTORS - 1 do
            local node = sectors[i * 3 % K.SECTORS + 1][row]
            if node then out[#out + 1] = node end
        end
    end
    return out
end

local function begin()
    local hint = place.hint
    local saved = P.Note()
    if not saved then return close("secret") end
    local all = anchors(hint)
    if #all < K.MIN_ANCHORS then
        nextLook = clock + K.NAP
        return setState("idle", "anchors")
    end
    local now = {}
    for k, v in pairs(saved) do now[k] = v end
    -- a flight master left over from a session before is not the player's choice
    if leftover and saved.pinType == TAXI and saved.pinID == leftover then forget(saved, TYPE.MapPin) end
    leftover = nil
    local use = {}
    for i = 1, min(K.ANCHORS, #all) do use[i] = all[i] end
    S = { inst = place.inst, hint = hint, all = all, use = use, next = #use + 1, saved = saved, now = now, silent = 0,
        since = clock, cur = { at = clock }, lastSolve = -1, dx = 0, dy = 0, list = {}, rows = {},
        late = {}, misses = 0, freeOnly = 0, trust = { free = 1, edge = 1, freeN = 0, edgeN = 0 }, calm = clock,
        stood = clock, checked = 0, shown = 0 }
    if fix and fixInst ~= S.inst then fix = nil end
    if fix then fix.live = false end
    showArrow(false)
    keep(S)
    setState("acquire")
end

---------------------------------------------------------------------------
-- The screen
---------------------------------------------------------------------------
-- The measures, read again when the window, the scale or the field of view changes (S.geo is dropped then).
-- Everything is turned into pixels of a picture K.REF_H high. nil: the client does not tell them.
local function geometry(nav)
    if S.geo then return S.geo end
    local W = _G.WorldFrame
    local hidden = false
    local function get(fn, ...)
        local a, b, s = ask(fn, ...)
        hidden = hidden or s == true
        return a, b
    end
    local w, h = num((get(W.GetWidth, W))), num((get(W.GetHeight, W)))
    local cx, cy = get(W.GetCenter, W)
    local ws, ns_ = num((get(W.GetEffectiveScale, W))) or 1, num((get(nav.GetEffectiveScale, nav)))
    local size, fov = get(nav.GetSize, nav), get(_G.GetCVar, "cameraFov")
    if hidden then return close("secret") end
    if not (w and h and ns_ and w > 0 and h > 0) then return nil end
    cx, cy = num(cx) or w / 2, num(cy) or h / 2
    size = num(size)
    if not size or size <= 0 then size = 16 end
    local px = K.REF_H / (h * ws)
    local g = ns.PosSolve.Geometry(w * ws * px, K.REF_H, tonumber(fov) or 90, size * ns_ * px)
    if not g then return nil end
    S.geo, S.px = g, px
    S.left, S.bottom = (cx - w / 2) * ws * px, (cy - h / 2) * ws * px
    return g
end

-- Where the marker stands: x, y, or nil; false when the client has no marker.
local function marker()
    local nav, _, hidden = ask(_G.C_Navigation.GetFrame)
    if hidden then close("secret") return nil end
    if type(nav) ~= "table" then return false end
    if not geometry(nav) then return nil end
    local x, y
    x, y, hidden = ask(nav.GetCenter, nav)
    if hidden then close("secret") return nil end
    x, y = num(x), num(y)
    if not x or not y then return false end
    if ask(_G.C_Navigation.HasValidScreenPosition) == false then return nil end
    local k = (num((ask(nav.GetEffectiveScale, nav))) or 1) * S.px
    return x * k - S.left, y * k - S.bottom
end

-- How far the camera stands behind the player; nil (and the feature closed) when the client keeps it secret: a
-- wrong zoom would put the place as many yards off without a word.
local function zoomNow()
    local v, _, hidden = ask(_G.GetCameraZoom)
    if hidden then return close("secret") end
    return max(0, num(v) or 0)
end

---------------------------------------------------------------------------
-- The filter: from marker to marker
---------------------------------------------------------------------------
-- The solver needs markers of one moment; a player walks and turns the camera all the time. So once a place is found
-- an extended Kalman filter carries it: nine numbers q = { x, y, z, yaw, pitch, the speeds north and west, the turning
-- rates of yaw and pitch } and how sure they are (the covariance C). Every frame moves q on by its speeds, every marker
-- read pulls it towards what explains the marker. A standing player does not move, a still camera does not turn:
-- then the markers of many frames add up. F.dt: the seconds since the last frame.
local N = 9

local function filterStart(x, y, z, yaw, pitch, r)
    local F = { q = { x, y, z, yaw, pitch, 0, 0, 0, 0 }, C = {}, q0 = {}, C0 = {}, j = {}, h = {}, k = {}, busy = 0,
        bad = 0, aims = 0, aimed = -1, good = K.BAD, at = clock, sure = clock }
    local sd = { max(r, K.MIN_R), max(r, K.MIN_R), 2 * max(r, K.MIN_R), K.AIM, K.AIM, 0, 0, K.RATE, K.RATE }
    for i = 1, N do
        F.C[i], F.C0[i] = {}, {}
        for j = 1, N do F.C[i][j] = i == j and sd[i] * sd[i] or 0 end
    end
    return F
end

-- The player starts walking (which way is not known: ahead, about) or stops.
local function filterWalk(F, on)
    local speed = on and (num((ask(_G.GetUnitSpeed, "player"))) or K.SPEED) or 0
    if on and speed <= 0 then speed = K.SPEED end
    F.q[6], F.q[7] = cos(F.q[4]) * speed, sin(F.q[4]) * speed
    for i = 6, 7 do
        for j = 1, N do F.C[i][j], F.C[j][i] = 0, 0 end
        F.C[i][i] = on and (K.SPEED_SD * K.SPEED_SD) or 0
    end
    F.walks = on
end

local function filterStep(F, dt)
    local q, C = F.q, F.C
    if F.walks ~= moving then filterWalk(F, moving) end
    if dt <= 0 then return end
    local turn = q[8] * dt
    q[1], q[2] = q[1] + q[6] * dt, q[2] + q[7] * dt
    q[4], q[5] = ns.PosSolve.Wrap(q[4] + turn), q[5] + q[9] * dt
    if moving then
        -- whoever steers with the mouse walks where the camera turns, whoever only looks around does not: half
        local c, s = cos(turn * K.STEER), sin(turn * K.STEER)
        q[6], q[7] = q[6] * c - q[7] * s, q[6] * s + q[7] * c
    end
    for k = 1, 4 do
        local a, b = k <= 2 and k or k + 1, k + 5
        local ra, rb = C[a], C[b]
        for j = 1, N do ra[j] = ra[j] + dt * rb[j] end
        for i = 1, N do C[i][a] = C[i][a] + dt * C[i][b] end
    end
    -- a camera that turned a moment ago may turn differently the next, one that stood likely stands on
    F.busy = max(abs(q[8]), abs(q[9]), F.busy * (1 - min(1, dt / K.CALM_AFTER)))
    local rate = K.TURN_CALM + K.TURN_BUSY * F.busy
    C[8][8], C[9][9] = C[8][8] + rate * rate * dt, C[9][9] + rate * rate * dt
    if moving then
        local s = K.SPEED_NOISE * K.SPEED_NOISE * dt
        C[6][6], C[7][7] = C[6][6] + s, C[7][7] + s
        C[3][3] = C[3][3] + K.SLOPE * K.SLOPE * dt
    end
end

-- A camera that stood was turned: its rates may be anything now.
local function filterKick(F, dt)
    local C, v = F.C, K.KICK * K.KICK
    for k = 8, 9 do
        local a = k - 4
        C[k][k], C[a][a] = C[k][k] + v, C[a][a] + v * dt * dt
        C[a][k], C[k][a] = C[a][k] + v * dt, C[k][a] + v * dt
    end
    F.busy = max(F.busy, 1)
end

-- One coordinate of a marker: it stands off pixels from where q puts it, slopes h (by the first five of q), noise sd.
local function filterPull(F, h, off, sd)
    local C, k, q = F.C, F.k, F.q
    local s = sd * sd
    for i = 1, N do
        local row = C[i]
        k[i] = row[1] * h[1] + row[2] * h[2] + row[3] * h[3] + row[4] * h[4] + row[5] * h[5]
    end
    for i = 1, 5 do s = s + h[i] * k[i] end
    for i = 1, N do
        local g = k[i] / s
        q[i] = q[i] + g * off
        local row = C[i]
        for j = 1, N do row[j] = row[j] - g * k[j] end
    end
end

local DELTA = { 0.5, 0.5, 0.5, 1e-4, 1e-4 }
local function filterLook(F, n)
    local Project, q, g = ns.PosSolve.Project, F.q, S.geo
    local x, y = Project(q, n, g)
    for i = 1, 5 do
        local was, d = q[i], DELTA[i]
        q[i] = was + d
        local a, b = Project(q, n, g)
        q[i] = was
        F.j[i], F.h[i] = (a - x) / d, (b - y) / d
    end
    return x, y
end

-- How many times its uncertainty (squared) an offset is.
local function odds(F, h, off, sd)
    local s = sd * sd
    for i = 1, 5 do
        local row, v = F.C[i], 0
        for j = 1, 5 do v = v + row[j] * h[j] end
        s = s + v * h[i]
    end
    return off * off / s
end

-- How unsure the place is: the longest radius of its ellipse in the plane.
local function filterRadius(F)
    local a, b, c = F.C[1][1], F.C[1][2], F.C[2][2]
    return sqrt(max(0, (a + c) / 2 + sqrt((a - c) * (a - c) / 4 + b * b)))
end

-- The marker of n stands at x, y: q follows. false where nothing q can do explains it (the marker counts for nothing).
local function filterRead(F, n, x, y, kind, dt)
    local sd = kind == "free" and K.FREE_SD or K.EDGE_SD
    local gate, q, j, h = K.GATE * K.GATE, F.q, F.j, F.h
    local px, py = filterLook(F, n)
    local turns = 1
    if odds(F, j, x - px, sd) > gate or odds(F, h, y - py, sd) > gate then
        filterKick(F, max(dt, 0.005))
        F.good, turns = 0, K.TURNS
        if odds(F, j, x - px, sd) > gate or odds(F, h, y - py, sd) > gate then
            F.bad = F.bad + 1
            return false
        end
    end
    if abs(x - px) > K.FAR_PX or abs(y - py) > K.FAR_PX then turns = K.TURNS end
    -- after a kick the way is far and the marker moves in a curve: several steps, each from the same start
    local q0, C0, radius = F.q0, F.C0, F.lost and filterRadius(F) or 0
    for i = 1, N do
        q0[i] = q[i]
        for k = 1, N do C0[i][k] = F.C[i][k] end
    end
    for turn = 1, turns do
        local ex, ey = x - px, y - py
        if turn > 1 then
            for i = 1, 5 do
                local d = q[i] - q0[i]
                if i == 4 then d = ns.PosSolve.Wrap(d) end
                ex, ey = ex + j[i] * d, ey + h[i] * d
            end
            for i = 1, N do
                q[i] = q0[i]
                for k = 1, N do F.C[i][k] = C0[i][k] end
            end
        end
        filterPull(F, j, ex, sd)
        for i = 1, 5 do ey = ey - h[i] * (q[i] - q0[i]) end
        filterPull(F, h, ey, sd)
        q[4], q[5] = ns.PosSolve.Wrap(q[4]), max(-1.5, min(1.5, q[5]))
        if turn < turns then px, py = filterLook(F, n) end
    end
    local far = K.STEP_YD + K.SPEED_SD * dt + radius
    if (q[1] - q0[1]) ^ 2 + (q[2] - q0[2]) ^ 2 > far * far then
        -- one marker never moves the place that far: it was read wrong, or the camera is not where q has it
        for i = 1, N do
            q[i] = q0[i]
            for k = 1, N do F.C[i][k] = C0[i][k] end
        end
        F.bad, F.good = F.bad + 1, 0
        return false
    end
    if moving then
        -- nobody runs faster than the client says
        local speed = (num((ask(_G.GetUnitSpeed, "player"))) or K.SPEED) * 1.1
        local v = sqrt(q[6] * q[6] + q[7] * q[7])
        if v > speed and speed > 0 then q[6], q[7] = q[6] * speed / v, q[7] * speed / v end
    end
    F.bad, F.at, F.good = 0, clock, F.good + 1
    if F.good >= (F.lost and K.GOOD or K.BAD) then F.lost, F.aims, F.sure = false, 0, clock end
    return true
end

-- The camera went somewhere the filter did not follow, the player cannot have gone far: the direction that explains the
-- last few markers from this place, and the filter goes on from there. false without markers.
local function filterAim(F)
    if clock - F.aimed < (F.aims < 5 and K.AIM_EVERY or K.AIM_SLOW) then return false end
    local q, g, use = F.q, S.geo, {}
    for _, n in ipairs(S.use) do
        if n.t and not (S.noEdges and n.kind ~= "free") and clock - n.t <= K.AIM_AGE then use[#use + 1] = n end
    end
    if #use < 2 then return false end
    table.sort(use, function(a, b) return a.t > b.t end)
    -- in turns: near the direction it had with a camera still turning, and every direction with one that stands
    F.aims, F.aimed = F.aims + 1, clock
    local near = F.aims % 2 == 1
    local best, yaw, pitch, rate = nil, q[4], q[5], 0
    local was4, was5 = q[4], q[5]
    for p = near and -1 or -2, near and 1 or 2 do
        q[5] = max(-1.4, min(1.4, was5 + p * pi / 24))
        for turn = near and -12 or 0, near and 12 or 71 do
            for spin = near and -3 or 0, near and 3 or 0 do
                local miss, w = 0, spin * K.AIM_SPIN
                for i = 1, min(3, #use) do
                    q[4] = was4 + turn * pi / 36 - w * (clock - use[i].t)
                    local x, y = ns.PosSolve.Project(q, use[i], g)
                    miss = miss + (min(abs(x - use[i].x), g.cx) + min(abs(y - use[i].y), g.cy)) / i
                    if best and miss >= best then break end   -- worse already: most need one marker, not three
                end
                if not best or miss < best then best, yaw, pitch, rate = miss, was4 + turn * pi / 36, q[5], w end
            end
        end
    end
    q[4], q[5], q[8], q[9] = ns.PosSolve.Wrap(yaw), pitch, rate, 0
    for _, i in ipairs({ 4, 5, 8, 9 }) do
        for j = 1, N do F.C[i][j], F.C[j][i] = 0, 0 end
        F.C[i][i] = i < 6 and K.AIM_SD * K.AIM_SD or K.AIM_RATE * K.AIM_RATE
    end
    for i = 1, 2 do F.C[i][i] = F.C[i][i] + K.AIM_AGE * K.AIM_AGE * K.SPEED * K.SPEED end
    F.busy, F.bad, F.good, F.lost = 1, 0, 0, true
    return true
end

-- How the client holds a marker at the screen's edge is an assumption (Gear/PosSolve.lua). When those markers keep
-- missing while the free ones fit, the assumption does not hold here: from then on only free markers count.
local function trust(kind, fits)
    local T = S.trust
    local k = kind == "free" and "free" or "edge"
    T[k] = T[k] + ((fits and 1 or 0) - T[k]) / K.TRUST_N
    T[k .. "N"] = T[k .. "N"] + 1
    if not S.noEdges and T.freeN >= K.TRUST_N and T.edgeN >= K.TRUST_N and T.edge < 0.5 and T.free > 0.8 then
        S.noEdges = true
        tell("edges", T.edge, T.free)
    end
end

---------------------------------------------------------------------------
-- From solutions to the point
---------------------------------------------------------------------------
local function dropMarkers()
    for _, n in ipairs(S.use) do n.t = nil end
    S.job = nil
end

-- The markers young enough to count, as the solver's samples (copies: the search runs over several frames). While
-- the place is followed the way walked since a marker was read is made good: it counts as one seen from here over
-- a flight master moved by that way.
local function gather()
    local list, rows = S.list, S.rows
    for i = #list, 1, -1 do list[i] = nil end
    local free, oldest = 0, clock - (moving and K.AGE_WALK or K.AGE_STILL)
    for _, n in ipairs(S.use) do
        if n.t and n.t >= oldest then
            local row = rows[#list + 1] or {}
            rows[#list + 1] = row
            row.id, row.x, row.y, row.zoom, row.kind, row.t = n.id, n.x, n.y, n.zoom, n.kind, n.t
            row.xw, row.yw, row.zw = n.xw + S.dx - n.dx, n.yw + S.dy - n.dy, n.zw
            list[#list + 1] = row
            if n.kind == "free" then free = free + 1 end
        end
    end
    return list, free
end

local OPTS = { edges = true, minFree = K.MIN_FREE, minEdge = K.MIN_EDGE, maxRms = K.MAX_RMS, maxRmsEdge = K.MAX_RMS_EDGE,
    maxRadius = K.MAX_R }

-- Without a place: a search as soon as there are markers enough. With one now and then, to check it (while the camera
-- turns it finds nothing: markers of one moment are needed).
local function solveSoon()
    local F = S.F
    if F and F.lost then F = nil end
    if S.job or clock - S.lastSolve < (F and K.CHECK or K.EVERY) then return end
    local list, free = gather()
    -- the free ones alone once they do not go together with those at the edge
    OPTS.edges = not S.noEdges and not (free >= K.MIN_ANCHORS and S.misses % 2 == 1)
    if #list < (free >= K.MIN_FREE and K.MIN_ANCHORS or K.MIN_EDGE) then return end
    local from, prev = S.F and S.F.q or S.was, nil
    if from then
        prev = S.prev or {}
        S.prev = prev
        prev.x, prev.y, prev.z, prev.yaw, prev.pitch = from[1], from[2], from[3], from[4], from[5]
    end
    S.jobEdges = OPTS.edges and free < #list
    S.jobFree = not OPTS.edges and free < #list and not S.noEdges
    S.lastSolve, S.jobDx, S.jobDy, S.jobN = clock, S.dx, S.dy, #list
    count("solves")
    S.job = ns.PosSolve.Start(list, S.geo, S.hint, prev, OPTS)
end

local function publish()
    local q = S.F.q
    fix = fix or {}
    fixInst = S.inst
    fix.x, fix.y, fix.z, fix.inst, fix.t = q[1], q[2], q[3], S.inst, clock
    fix.r = max(K.MIN_R, K.SURE * filterRadius(S.F))
    fix.live = true
    S.shown, S.lastFix, S.since = clock, clock, clock
    setState("track")
    ns.Fire("POS_FIX", P.Fix())
end

-- A solution of the search. The first place: one with free markers at once, one from held markers alone needs a
-- second that agrees. Later it only checks the filter: one that says something else counts when others agree with it.
local function take(f)
    local x, y = f.x + S.dx - S.jobDx, f.y + S.dy - S.jobDy
    count("fixes")
    local F, need = S.F, f.free >= K.MIN_FREE and not S.jobFree and 1 or 2
    if S.jobEdges then S.freeOnly = 0
    elseif S.jobFree then
        -- a place without the markers at the edge where none was with them, twice: their rule does not hold here
        S.freeOnly = S.freeOnly + 1
        if S.freeOnly >= 2 and not S.noEdges then
            S.noEdges = true
            tell("edges", 0, 1)
        end
    end
    local from = F and F.q or S.was
    if from then
        local d = sqrt((x - from[1]) ^ 2 + (y - from[2]) ^ 2)
        if F and not F.lost then
            -- the height too: a lift goes without a step
            if d <= K.AGREE + 2 * (f.r + filterRadius(F)) and abs(f.z - F.q[3]) <= K.AGREE_Z then
                S.doubt, S.checked = nil, clock
                tell("fix", f, fix)
                return
            end
            need = K.DOUBT_HITS
        end
        if d > K.JUMP_YD then need = K.JUMP_HITS end
    end
    local D = S.doubt
    if D and clock - D.t <= 2 * K.CHECK
        and sqrt((x - D.x - S.dx + D.dx) ^ 2 + (y - D.y - S.dy + D.dy) ^ 2) <= K.AGREE + f.r + D.r then
        D.n = D.n + 1
    else
        D = { n = 1 }
    end
    D.x, D.y, D.dx, D.dy, D.t, D.r = x, y, S.dx, S.dy, clock, f.r
    S.doubt = D
    if D.n < need then
        S.lastSolve = clock - K.CHECK + K.EVERY     -- the next soon
        tell("fix", f)
        return
    end
    S.doubt = nil
    S.F = filterStart(x, y, f.z, f.yaw, f.pitch, f.r)
    S.calm, S.checked = clock, clock
    count("taken")
    publish()
    tell("fix", f, fix)
end

local function solveOn()
    if not S.job then return end
    local job = S.job
    local ok, f, done, reason = pcall(ns.PosSolve.Step, job, K.BUDGET)
    if not ok or job.error then
        S.job = nil
        tell("error", not ok and tostring(f) or job.error)
        return close("solver")
    end
    if not done then return end
    S.job = nil
    S.misses = f and 0 or S.misses + 1
    if f then take(f) else tell("none", reason, S.jobN) end
end

-- The filter lost the markers: the place stands where it was until the search finds it again.
local function letGo()
    count("turned")
    tell("turned", clock - S.shown, S.F.bad)
    S.was, S.F, S.doubt = S.F.q, nil, nil
    S.lastSolve = clock
    dropMarkers()
end

---------------------------------------------------------------------------
-- One flight master after the other
---------------------------------------------------------------------------
-- The flight master that tells most now: the one not read for longest, those the place puts inside the picture
-- first (a marker held at the edge tells less).
local function pick()
    local best, bestScore
    local q = S.F and S.geo and S.F.q
    for i, n in ipairs(S.use) do
        if n ~= S.cur.node then
            local age = min(clock - (n.tried or -10), 10) + (n.tried and 0 or 1 - i * 0.01)
            if q then
                local x, y = ns.PosSolve.Project(q, n, S.geo)
                if ns.PosSolve.Kind(x, y, S.geo) == "free" then age = age * (S.noEdges and 100 or K.PREFER) end
            end
            if not bestScore or age > bestScore then best, bestScore = n, age end
        end
    end
    return best
end

local refuse
local function switch()
    if foreign(S) then return yield() end
    local tip = shown(_G.GameTooltip)
    if tip then
        S.tip = S.tip or clock
        -- the marker of the one followed still tells for a while
        if clock - S.tip > K.TAKE and state ~= "track" then setState("paused", "tooltip") end
        return
    end
    S.tip = nil
    if state == "paused" then
        setState(S.lastFix and clock - S.lastFix <= K.LOST and "track" or S.lastFix and "lost" or "acquire")
    end
    local n = pick()
    if not n then return end
    local c = S.cur
    c.oldX, c.oldY, c.old = c.x, c.y, c.node
    c.node, c.at, c.frames, c.x, c.y, c.ok = n, clock, 0, nil, nil, false
    n.tried = clock
    S.before, S.lent = S.lent, n.id
    if AmisiaDB and AmisiaDB.posState then AmisiaDB.posState.borrowed = n.id end
    count("switches")
    tell("lent", n.id)
    if not act("SetSuperTrackedMapPin", TAXI, n.id) then
        refuse(n)   -- the call failed
    end
end

-- The client did not take flight master n: another one steps in for it.
function refuse(n)
    count("refused")
    tell("refused", n.id)
    S.late[n.id] = true     -- should the client take it later after all, it is still ours
    S.lent, S.before = S.before, nil
    for i, v in ipairs(S.use) do
        if v == n then
            S.use[i] = S.all[S.next] or S.use[#S.use]
            if not S.all[S.next] then S.use[#S.use] = nil end
            S.next = S.next + 1
            break
        end
    end
    S.cur.node = nil
    if #S.use < K.MIN_ANCHORS or not S.led and S.next > K.ANCHORS * 2 then return close("refused") end
end

-- The client let go of everything while n was lent: nobody's choice, the next one. One it lets go of again and
-- again counts as refused.
local function cleared(n)
    count("cleared")
    tell("cleared")
    S.rest, S.cur.node = nil, nil
    S.silent = S.silent + 1
    if S.silent >= K.SILENT then return close("marker") end
    if n then
        n.cleared = (n.cleared or 0) + 1
        if n.cleared >= 5 then refuse(n) end
    end
end

local function silent()
    S.silent = S.silent + 1
    S.cur.node = nil
    if S.silent >= K.SILENT then return close("marker") end
end

local function readMarker()
    local c = S.cur
    local n = c.node
    if not c.ok then
        local kind, id, hidden = ask(api("GetSuperTrackedMapPin"))
        if hidden then return close("secret") end
        if kind == TAXI and id == n.id then
            local top = ask(api("GetHighestPrioritySuperTrackingType"))
            if top == nil or top == TYPE.MapPin then
                c.ok, S.led = true, true
            elseif clock - c.at >= K.TAKE then
                -- another kind goes before a map pin here: it has to stand back while we measure
                if foreign(S) then return yield() end
                if S.outranked then return close("refused") end
                S.outranked = true
                tell("outranked", top)
                act("ClearAllSuperTracked")
                wipe(S.now)
                S.cur.node = nil
                return
            else
                return
            end
        else
            if clock - c.at >= K.TAKE then
                if foreign(S) then return yield() end
                if S.led and kind == nil then cleared(n) else refuse(n) end
            end
            return
        end
    end
    local x, y = marker()
    if not S then return end
    if x == false then
        if clock - c.at >= K.NAV_WAIT then silent() end
        return
    end
    if not x then
        -- no place on the screen: the next one
        if c.frames >= K.FRAMES and clock - c.at >= K.SWITCH then c.node = nil end
        return
    end
    local zoom = zoomNow()
    if not zoom then return end
    n.zoom = zoom
    local F = S.F
    -- still the marker of the flight master before?
    local old = false
    if c.oldX and c.frames < K.WAIT_FRAMES and not c.x then
        local toOld = max(abs(x - c.oldX), abs(y - c.oldY))
        old = toOld < K.SAME_PX
        if not old and F and c.old then
            local ax, ay = ns.PosSolve.Project(F.q, n, S.geo)
            old = toOld < max(abs(x - ax), abs(y - ay))
        end
    end
    if old then
        local kind = ns.PosSolve.Kind(x, y, S.geo)
        if F and c.old and (not S.noEdges or kind == "free") then
            c.old.zoom = zoom
            filterRead(F, c.old, x, y, kind, S.dt)
        end
        c.oldX, c.oldY = x, y
        return
    end
    local kind = ns.PosSolve.Kind(x, y, S.geo)
    if F then
        if not S.noEdges or kind == "free" then
            local fits = filterRead(F, n, x, y, kind, S.dt)
            if not c.x then trust(kind, fits) end
            if F.bad >= K.BAD then filterAim(F) end
        end
    elseif c.x and (abs(x - c.x) > K.JUMP_PX or abs(y - c.y) > K.JUMP_PX) then
        -- the camera turns, and without a place nothing tells how far
        count("turned")
        tell("turned")
        dropMarkers()
    end
    c.x, c.y = x, y
    if c.frames < K.FRAMES then return end
    if not n.t or n.t < c.at then
        count("samples")
        count(kind == "free" and "free" or "edge")
        if P.OnSample then pcall(P.OnSample, clock, n.id, x, y, zoom, kind) end
    end
    n.x, n.y, n.zoom, n.kind, n.t, n.dx, n.dy = x, y, zoom, kind, clock, S.dx, S.dy
    S.silent = 0
end

-- Standing with a good place: one flight master stays followed, a look now and then whether its marker moved.
local function resting()
    local R = S.rest
    if moving then
        S.rest = nil
        return false
    end
    if clock < R.next then return true end
    R.next = clock + K.REST_LOOK
    if foreign(S) then yield() return true end
    local x, y = marker()
    local zoom = S and zoomNow()
    if not zoom then return true end
    if not x or abs(zoom - R.zoom) > 0.1 or abs(x - R.x) > K.REST_PX or abs(y - R.y) > K.REST_PX then
        -- the camera turned (or a lift goes): which way is found out anew from here
        S.rest, S.stood, S.cur.node, S.lastSolve = nil, clock, nil, clock - K.CHECK
        filterKick(S.F, K.REST_LOOK)
        dropMarkers()
        return false
    end
    S.F.at, S.F.sure = clock, clock
    publish()
    return true
end

local function step()
    local c = S.cur
    if S.rest and resting() then return end
    if not S then return end
    solveOn()
    if not S then return end
    if S.nap then
        if clock < S.nap then return end
        S.nap, S.since = nil, clock
        setState(S.lastFix and "lost" or "acquire")
    end
    -- too long without a marker that fits, or the direction lost for longer than a quick turn takes
    if state == "track" and (clock - S.lastFix > K.LOST or S.F and S.F.lost and clock - S.F.sure > K.LOST_AIM) then
        fix.live = false
        setState("lost")
    end
    if clock - S.since > K.SEARCH then
        S.nap = clock + K.NAP
        S.job, S.was = nil, nil
        setState(S.lastFix and "lost" or "acquire", "nap")
        return
    end
    if c.node then
        c.frames = c.frames + 1
        readMarker()
        if not S then return end
    end
    local F = S.F
    if F then
        if F.busy > K.CALM or F.lost then S.calm = clock end
        if moving then S.stood = clock end
        local r = filterRadius(F)
        if clock - F.sure > K.SEARCH or r > K.GONE then
            letGo()
        elseif r * K.SURE <= K.SHOW_R and not F.lost and F.at == clock and clock - S.shown >= K.EVERY then
            publish()
        end
    end
    -- a camera that just turned: this marker a few frames longer, until it tells how fast
    if S.F and c.x and S.F.good < 2 and clock - c.at < K.SETTLE then return end
    if not c.node or c.x and c.frames >= K.FRAMES and clock - c.at >= K.SWITCH - 1e-4 then
        local still = min(clock - S.stood, clock - S.calm)
        if S.F and c.node and not moving and c.x and not S.job and still >= K.REST_AFTER
            and (S.checked >= S.stood or still >= K.REST_LATE) then
            S.rest = { next = clock + K.REST_LOOK, zoom = c.node.zoom, x = c.x, y = c.y }
            return
        end
        if S.geo then solveSoon() end
        switch()
    end
end

---------------------------------------------------------------------------
-- Every frame
---------------------------------------------------------------------------
function P.Tick(now)
    clock = now
    local dt = last and min(max(now - last, 0), 0.5) or 0
    last = now
    local hot = locked()
    if pending and not hot and not mapOpen() and now >= (pending.after or 0) then
        local s = pending
        pending = nil
        settle(s)
    end
    if closed then
        setState("closed", closed)
        return drive()
    end
    local ok, reason = P.Supported()
    if not ok or not enabled() then
        stop()
        fix = nil
        setState("off", not ok and reason or "setting")
        return drive()
    end
    if not wanted() then
        stop()
        setState("idle")
        return drive()
    end
    if hot then
        if S and not S.frozen then
            -- what the markers showed belongs to the moment before the fight; the flight master stays followed
            S.frozen = true
            S.job, S.rest, S.nap = nil, nil, nil
            if fix then fix.live = false end
        end
        if S or look() then setState("combat") else setState("idle", place.why) end
        return
    end
    if now >= nextLook then
        nextLook = now + K.IDLE
        local where, whyNot = look()
        if not where or S and S.inst ~= place.inst then
            stop()
            if whyNot ~= "dead" then fix = nil end
            setState("idle", whyNot)
            return drive()
        end
        if not S then
            if now < waitUntil then return setState("yield", waitWhy) end
            -- a target still on its way back, or the player's map: not now
            if pending or mapOpen() then return setState(pending and "idle" or "paused", not pending and "map" or nil) end
            begin()
            if not S then return drive() end
        end
    end
    if not S then return end
    local m = ask(_G.IsPlayerMoving)
    if m ~= nil then moving = m == true end
    if S.frozen then
        S.frozen = nil
        -- the fight moved the player and the camera: from the start, the old place only a hint for the search
        dropMarkers()
        S.hint = { minX = S.hint.minX, minY = S.hint.minY, maxX = S.hint.maxX, maxY = S.hint.maxY,
            x = fix and fix.x or S.hint.x, y = fix and fix.y or S.hint.y, z = fix and fix.z or S.hint.z }
        S.F, S.was, S.doubt, S.lastFix, S.since = nil, nil, nil, nil, now
        S.cur.node, S.cur.x = nil, nil
        setState("acquire")
    end
    if mapOpen() then
        if not S.paused then
            -- the rest ends too: it needs the filter, and that is gone when the map closes
            S.paused, S.job, S.rest = true, nil, nil
            setState("paused", "map")
        end
        if moving and fix then fix.live = false end
        if foreign(S) then yield() end
        return
    elseif S.paused then
        S.paused, S.since = nil, now
        -- the filter saw nothing meanwhile: from here anew
        if S.F then S.was, S.F = S.F.q, nil end
        dropMarkers()
        S.cur.node, S.cur.x = nil, nil
        setState(fix and (fix.live and "track" or "lost") or "acquire")
        if S.lastFix and fix and fix.live then S.lastFix = now end
    end
    S.dt = dt
    if S.F and not S.rest then
        local q = S.F.q
        local x, y = q[1], q[2]
        filterStep(S.F, dt)
        S.dx, S.dy = S.dx + q[1] - x, S.dy + q[2] - y
    end
    step()
end

function P.State() return state, why end
function P.Counts() return counts end
function P.Geo() return S and S.geo or nil end
function P.Session()
    if not S then return nil end
    return { inst = S.inst, anchors = #S.use, rest = S.rest ~= nil, lent = S.lent, edges = not S.noEdges }
end

-- Between two solutions the point walks on with the player.
function P.Fix()
    if not fix or closed then return nil end
    fix.yaw, fix.hx, fix.hy = nil, nil, nil
    local F = S and S.F
    if F and fix.live then
        local q = F.q
        fix.x, fix.y, fix.z, fix.yaw = q[1], q[2], q[3], q[4]
        local v = sqrt(q[6] * q[6] + q[7] * q[7])
        if moving and v > 1 then fix.hx, fix.hy = q[6] / v, q[7] / v end
    end
    return fix
end

---------------------------------------------------------------------------
-- When it runs
---------------------------------------------------------------------------
local EVENTS = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LEAVING_WORLD", "SUPER_TRACKING_CHANGED",
    "QUEST_ACCEPTED", "QUEST_WATCH_LIST_CHANGED", "QUEST_TURNED_IN", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED",
    "CVAR_UPDATE" }

-- The frame runs while a session does, a target waits to go back or a viewer waits where a session could begin.
function drive()
    local on = S ~= nil or pending ~= nil
        or (wanted() and not closed and state ~= "off" and not (state == "idle" and why == "place"))
    if on == frame:IsShown() then return end
    if on then
        last = nil
        for _, e in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, e) end
        frame:Show()
    else
        for _, e in ipairs(EVENTS) do pcall(frame.UnregisterEvent, frame, e) end
        frame:Hide()
    end
end

local function now() return GetTime and GetTime() or 0 end

-- Looks at once: a viewer came or went, the setting, another world.
local function refresh()
    nextLook, place.at = 0, -1
    P.Tick(now())
    drive()
end

function P.Want(owner, on)
    if not OWNERS[owner] then return end
    on = on and true or nil
    if owners[owner] == on then return end
    owners[owner] = on
    refresh()
end

frame:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate PosTrack", function() P.Tick(now()) end))
frame:SetScript("OnEvent", function(_, event, ...)
    clock = now()
    if event == "PLAYER_REGEN_DISABLED" then
        fight, fightAt = true, clock
        if S or wanted() then P.Tick(clock) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        fight = false
    elseif event == "PLAYER_LEAVING_WORLD" then
        stop()
    elseif event == "SUPER_TRACKING_CHANGED" then
        if busy or not S or S.paused or locked() then return end
        if foreign(S) then return yield() end
        if S.led and ask(api("GetHighestPrioritySuperTrackingType")) == nil
            and ask(api("GetSuperTrackedMapPin")) == nil then
            cleared(S.cur.node)
        end
    elseif event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" or event == "CVAR_UPDATE" then
        if event == "CVAR_UPDATE" and ns.Plain((...)) ~= "cameraFov" then return end
        if S then
            S.geo, S.rest = nil, nil
            dropMarkers()
        end
    else
        local s = S or pending
        local quest, watched = ...
        if s and s.saved then upkeep(s.saved, event, ns.Plain(quest), ns.Plain(watched)) end
    end
end)

ns.OnEvent("PLAYER_ENTERING_WORLD", function(login, reload)
    if login or reload then
        local kept = AmisiaDB and AmisiaDB.posState
        if AmisiaDB then AmisiaDB.posState = nil end
        if type(kept) == "table" and kept.v == 1 and num(kept.borrowed) and P.Supported() then
            local saved = {}
            for k, v in pairs(type(kept.saved) == "table" and kept.saved or {}) do saved[k] = v end
            pending = { recover = true, lent = kept.borrowed, saved = saved, after = now() + K.LOGIN_WAIT }
            keep(pending)
        end
    end
    place.inst = nil
    if fix and fixInst ~= (ns.RunTimes.InstanceNow() or 0) then fix = nil end
    refresh()
end)

-- A /reload or logout gives the target back at once, map open or not; in combat AmisiaDB.posState stays for the next login.
-- No viewer counts from here on: one that goes in another logout handler (the test) must not begin a session again.
ns.OnEvent("PLAYER_LOGOUT", function()
    clock = now()
    wipe(owners)
    stop()
    if pending and not locked() then
        local s = pending
        pending = nil
        settle(s)
    end
end)

ns.Listen("SETTING", function(path) if path == "dungeonmap.live" then refresh() end end)

-- For the tests: as after a login.
function P._reset()
    stop()
    pending, closed, told, fix, leftover, waitUntil, fight = nil, nil, nil, nil, nil, 0, false
    wipe(owners) wipe(yields) wipe(counts)
    place = { at = -1 }
    moving = false
    refresh()
end
end)
