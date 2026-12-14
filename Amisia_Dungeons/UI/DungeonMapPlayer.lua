-- The own position on an instance map (F-290, ns.DungeonMapPlayer): one for every view of UI/DungeonMapView.lua, the
-- part Karte of the pages and the small dungeon map. It tells ns.PosTrack when a map wants the position (the view in
-- sight, dungeonmap.live on, the character in the instance shown, that map with a place in the world), turns its place
-- into the point (ns.PosFloor: the floor and the pixels), lets the point glide from one solution to the next
-- (T.DMAP.GLIDE), follows it and its floor, and says in the view's status line what it knows: the state, or the next
-- boss of the dungeon bar's order with the way to it (dungeonmap.next).
--
--   M.Attach(view, owner, parent) -> a   owner: PosTrack's word for the viewer ("journal", "mini"). a.live and a.follow
--                     are the switches "Position" and "Folgen" on parent, shown while they have something to switch;
--                     the caller places them in a.OnSwitches() (called when one comes or goes)
--   M.Of(view)        a of that view
--   M.Refresh()       looks at everything again (a world entered, a setting changed)
--   M.Tick(a, dt)     one frame of the point (the view's OnUpdate; a test calls it)
--   M.StatusOf(a)     the status line's text, nil: the view's own hint
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local S = T.DMAP
local V = ns.DungeonMapView

local M = {}
ns.DungeonMapPlayer = M
local all = {}

local TEXT = {
    on = L["Position: an"],
    search = L["Suche Position ..."],
    combat = L["Im Kampf pausiert"],
    map = L["Pausiert, solange die Weltkarte offen ist"],
    busy = L["Ein anderes Addon nutzt die Verfolgung"],
    closed = L["Das Spiel zeigt deine Position hier nicht."],
    noPlace = L["Für diese Karte kennt Amisia keine Koordinaten."],
    floor = L["Du bist auf Ebene %d"],
    unsure = L["Ebene %d? Wähle deine mit den Pfeilen."],
    next = L["Nächster Boss: %s"],
    nextWay = L["Nächster Boss: %s · %d m"],
    nextFloor = L["Nächster Boss: %s · andere Ebene"],
    you = L["Deine Position (auf etwa %d m)"],
    last = L["Letzte bekannte Position"],
}

local abs, min, max, sqrt, pi, atan2 = math.abs, math.min, math.max, math.sqrt, math.pi, math.atan2

local function live() return ns.Get("dungeonmap.live") == true end

-- Whether view v can show a position at all: the client's functions, a place in the world for its map.
local function able(v)
    local P = ns.PosTrack
    return P ~= nil and v.art ~= nil and V.HasPlace(v) and P.Supported() and true or false
end

-- The place found last, when it lies in the instance of a's map; nil while the map wants none.
local function placeOf(a)
    local f = a.on and ns.PosTrack.Fix() or nil
    local tm = a.view.tileMap
    return f and tm and f.inst == tm.inst and f or nil
end

---------------------------------------------------------------------------
-- The status line
---------------------------------------------------------------------------
-- "Nächster Boss: Name · 85 m": the next one as the dungeon bar tells it (strictly in order); its name alone when the
-- map has no spot for it. Nil when all are killed, on a map of several dungeons before the first kill (D-106), and on
-- that of another one of them than the one stood in.
local function nextText(a, f)
    local v = a.view
    if ns.Get("dungeonmap.next") == false then return nil end
    local here, sure = ns.DungeonBar.Here()
    if sure == false or here ~= v.key then return nil end
    local b = V.NextBoss(v.key)
    if not b then return nil end
    for _, s in ipairs(v.tileMap.spots) do
        if s.key == v.key and s.n == b.i then
            local fl = v.tileMap.floors[s.floor]
            local px, py = ns.PosFloor.ToFloor(fl, f.x, f.y)
            -- over a floor without a picture nobody can tell the two apart: the way all the same
            local over = fl.bare and px and px >= 0 and py >= 0 and px <= fl.w and py <= fl.h
            if s.floor ~= a.floor and not over then return TEXT.nextFloor:format(b.name) end
            local dx, dy = s.x / 100 * fl.w - px, s.y / 100 * fl.h - py
            return TEXT.nextWay:format(b.name, math.floor(sqrt(dx * dx + dy * dy) / fl.s + 0.5))
        end
    end
    return TEXT.next:format(b.name)
end

function M.StatusOf(a)
    local v = a.view
    local P = ns.PosTrack
    if not (P and v.art and live() and V.StandsIn(v.key) and P.Supported()) then return nil end
    if not V.HasPlace(v) then return TEXT.noPlace end
    local st, why = P.State()
    if st == "combat" then return TEXT.combat end
    if st == "closed" then return TEXT.closed end
    if st == "paused" and why == "map" then return TEXT.map end
    if st == "yield" and why == "busy" then return TEXT.busy end
    if st == "off" or st == "idle" then return nil end
    local f = placeOf(a)
    if not (f and f.live and a.floor) then return TEXT.search end
    if a.unsure and a.chosen ~= a.floor then return TEXT.unsure:format(a.floor) end
    return nextText(a, f) or a.floor ~= v.floor and TEXT.floor:format(a.floor) or TEXT.on
end

---------------------------------------------------------------------------
-- The point
---------------------------------------------------------------------------
local function clear(a)
    a.x = nil
    if a.view.player then V.SetPlayer(a.view, nil) end
end

-- The view follows only while there is a point to follow, then on its floor; what the player chose stays in a.wish.
local function followNow(a)
    local v = a.view
    a.own = true
    V.SetFollow(v, a.wish and a.floor ~= nil)
    a.own = nil
    if v.follow and a.floor ~= v.floor then V.Show(v, v.key, a.floor) end
end

-- The floor of the place found last. Once per solution: PosFloor counts them. a.unsure: another floor under the point
-- fits as well; the status line says so until the player chose one with the arrows (a.chosen).
local function findFloor(a)
    local v = a.view
    local f = placeOf(a)
    if f then
        local floor, _, unsure = ns.PosFloor.Pick(v.tileMap, f.x, f.y, f.z, a.floor, a.memo)
        a.floor, a.unsure = floor, unsure
    else
        a.floor, a.unsure = nil, nil
    end
    if a.chosen ~= a.floor then a.chosen = nil end
    followNow(a)
end

-- The player looks at another floor: where the place lies on it as well as on the one taken (two floors over each other
-- whose heights nobody knows), it is that one.
local function takeShown(a)
    local v = a.view
    local f = placeOf(a)
    if not f or a.floor == v.floor then return end
    local memo = {}
    local best, cands = ns.PosFloor.Pick(v.tileMap, f.x, f.y, f.z, v.floor, memo)
    if best ~= v.floor or memo.pickCount then return end
    for _, i in ipairs(cands) do
        if i == v.floor then a.floor, a.chosen = i, i end
    end
end

-- The direction the wedge shows: where the camera looks, else where the player walks, nil for neither.
local function yawOf(f)
    if not f.live then return nil end
    if f.yaw then return f.yaw end
    return f.hx and f.hy and atan2(f.hy, f.hx) or nil
end

local function classColor()
    local _, class = UnitClass("player")
    return class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] or T.GOLD
end

function M.Tick(a, dt)
    local v = a.view
    local f = a.floor == v.floor and placeOf(a) or nil
    local fl = f and v.tileMap.floors[a.floor]
    if not (fl and fl.s) then return clear(a) end
    local yaw = yawOf(f)
    local dx, dy = f.x - (a.x or f.x), f.y - (a.y or f.y)
    local k = min(1, (dt or 0) / S.GLIDE)
    local p = a.point
    if a.x and dx * dx + dy * dy < S.SNAP * S.SNAP then
        local turn = yaw and a.yaw and (yaw - a.yaw + pi) % (2 * pi) - pi or 0
        -- nothing moved: nothing to draw
        if abs(dx) + abs(dy) < 0.02 and abs(turn) < 0.01 and abs(f.r - a.r) < 0.05 and p.live == f.live
            and (yaw == nil) == (a.yaw == nil) and v.player == p and not a.again then return end
        a.x, a.y, a.r = a.x + dx * k, a.y + dy * k, a.r + (f.r - a.r) * k
        a.yaw = yaw and a.yaw and a.yaw + turn * k or yaw
    else
        a.x, a.y, a.r, a.yaw = f.x, f.y, f.r, yaw
    end
    a.again = nil
    p.x, p.y = ns.PosFloor.ToFloor(fl, a.x, a.y)
    p.r, p.live, p.color = a.r * fl.s, f.live, a.color
    p.turn = a.yaw and ns.PosFloor.Turn(fl, a.yaw) or nil
    V.SetPlayer(v, p)
    if not v.me.hover then
        v.me.hover = true
        v.me:SetScript("OnEnter", function(self)
            local g = placeOf(a)
            if not g then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(g.live and TEXT.you:format(max(1, math.ceil(g.r))) or TEXT.last, 1, 0.82, 0)
            GameTooltip:Show()
        end)
        v.me:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    if v.follow then V.Center(v, p.x, p.y) end
end

---------------------------------------------------------------------------
-- The switches and what wants the position
---------------------------------------------------------------------------
local function paint(a)
    local v = a.view
    V.SetStatus(v, M.StatusOf(a))
    local can = able(v)
    local follow = can and live()
    a.live:SetOn(live())
    a.follow:SetOn(a.wish)
    if a.live:IsShown() ~= can or a.follow:IsShown() ~= follow or not a.placed then
        a.placed = true
        a.live:SetShown(can)
        a.follow:SetShown(follow)
        if a.OnSwitches then a.OnSwitches() end
    end
end

-- Who wants the position now. Two views may share an owner (the pages Dungeons and Raids).
local function want()
    local P = ns.PosTrack
    if not P then return end
    local owners = {}
    for _, a in ipairs(all) do
        local v = a.view
        a.on = live() and v:IsVisible() and able(v) and V.StandsIn(v.key) and true or false
        owners[a.owner] = owners[a.owner] or a.on
        a.ticker:SetShown(a.on)
    end
    for owner, on in pairs(owners) do P.Want(owner, on) end
end

local function look(a)
    if not a.on then
        a.floor = nil
        followNow(a)
        clear(a)
    elseif a.floor then
        followNow(a)
    else
        findFloor(a)
    end
    paint(a)
end

function M.Refresh()
    want()
    for _, a in ipairs(all) do look(a) end
end

-- A view went out of sight: looked at a frame later, as a page's refresh hides its parts and shows them again at once
-- (the session would end, the target go back and the search begin anew each time).
local hiding = false
local function hiddenSoon()
    if hiding then return end
    hiding = true
    C_Timer.After(0, function()
        hiding = false
        M.Refresh()
    end)
end

-- "Position": on for the first time it says what it borrows (settings.dungeonMapWin.asked).
local function switchLive()
    if live() then return ns.Set("dungeonmap.live", false) end
    local st = ns.DungeonMapWindow.State()
    if not st or st.asked then return ns.Set("dungeonmap.live", true) end
    W.Confirm(L["Eigene Position in Dungeons"], L["Amisia leiht sich dafür das verfolgte Ziel des Spiels, solange diese Karte offen ist: der Pfeil des Spiels zu deiner Quest ist so lange weg und kommt danach zurück."],
        L["Einschalten"], function()
            st.asked = true
            ns.Set("dungeonmap.live", true)
        end)
end

function M.Attach(v, owner, parent)
    local a = { view = v, owner = owner, memo = {}, point = {}, color = classColor(), wish = ns.Get("dungeonmap.follow") ~= false }
    a.live = W.TabCheck(parent, L["Position"], switchLive)
    W.Tooltip(a.live, L["Eigene Position in Dungeons"], L["Zeigt auf dieser Karte, wo du stehst, solange du in der Instanz bist. Der Kreis um den Punkt ist so groß wie die Unsicherheit. Im Kampf pausiert die Messung."])
    a.follow = W.TabCheck(parent, L["Folgen"], function()
        a.wish = not a.wish
        ns.Set("dungeonmap.follow", a.wish)
        followNow(a)
        a.again = true
        paint(a)
    end)
    W.Tooltip(a.follow, L["Folgen"], L["Hält deinen Punkt im Bild und wechselt auf deine Ebene. Ziehen oder ein Ebenenpfeil beendet das Folgen."])
    a.ticker = CreateFrame("Frame", nil, v)
    a.ticker:Hide()
    a.ticker:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate DungeonMapPlayer", function(_, dt) M.Tick(a, dt) end))
    v.OnFollow = function(_, on)
        -- a drag or a floor arrow: no following until the next click on the switch
        if not a.own and not on then a.wish = false end
        paint(a)
    end
    v.OnShowFloor = function()
        if a.map ~= v.tileMap then
            a.map, a.floor, a.x = v.tileMap, nil, nil
            wipe(a.memo)
        end
        want()
        takeShown(a)
        if a.floor ~= v.floor then clear(a) end
        a.again = true
        look(a)
    end
    v:HookScript("OnShow", M.Refresh)
    v:HookScript("OnHide", hiddenSoon)
    all[#all + 1] = a
    paint(a)
    return a
end

function M.Of(v)
    for _, a in ipairs(all) do
        if a.view == v then return a end
    end
end

ns.Listen("POS_FIX", function()
    local now = GetTime()
    for _, a in ipairs(all) do
        -- a place may come every frame; the floor and the way to the boss need no more than a look every S.LOOK
        if a.on and (not a.floor or now - (a.at or 0) >= S.LOOK or now < a.at) then
            a.at = now
            findFloor(a)
            paint(a)
        end
    end
end)
ns.Listen("POS_STATE", function()
    for _, a in ipairs(all) do paint(a) end
end)
ns.Listen("SETTING", function(path)
    if type(path) ~= "string" or path:sub(1, 11) ~= "dungeonmap." then return end
    if path == "dungeonmap.follow" then
        for _, a in ipairs(all) do a.wish = ns.Get(path) ~= false end
    end
    M.Refresh()
end)
ns.Listen("RUN", M.Refresh)
ns.OnEvent("PLAYER_ENTERING_WORLD", M.Refresh)
end)
