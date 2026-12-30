-- The light over the map pin (F-206, D-132, AmisiaBeacon, T.BEACON): while the client follows its map pin
-- (C_SuperTrack.IsSuperTrackingUserWaypoint), a golden column of light with a ring and a name/distance box stands over the place.
-- It hangs at the client's navigation frame (C_Navigation.GetFrame) and hides while the place is off screen or clamped to the
-- edge. The client gives only a screen point without height, so the column shrinks with distance (B.Layout) and map.beaconDrop
-- lowers its foot. Plain BACKGROUND frame, no mouse, no protected call; setting map.beacon.
-- The client has a navigation frame only while it follows the pin and stops following (ClearAllSuperTracked) at the screen edge,
-- so Amisia follows it itself (B.Follow, at most every T.BEACON.REFOLLOW s); no waypoint is set. It stays unfollowed after the
-- player stops following and after NAVIGATION_DESTINATION_REACHED until a new pin (D-132).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme

local B = {}
ns.MapBeacon = B

local BEAM_TEX = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\beacon_beam"
local RING_TEX = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\beacon_ring"

local f            -- the frame, made the first time it shows
local nav          -- the client's navigation frame while there is one
local acc = 0      -- time since the last distance text
local laid         -- the last layout ("height:drop"), so a frame without a change sets nothing

local function api(name)
    local N = _G.C_Navigation
    return N and type(N[name]) == "function" and N[name] or nil
end

local function ask(fn)
    if not fn then return nil end
    local ok, v = pcall(fn)
    if not ok then return nil end
    return ns.Plain(v)
end

local KIND = Enum and Enum.SuperTrackingType or {}
local PIN, CORPSE = KIND.UserWaypoint or 1, KIND.Corpse or 2

local function pinFollowed()
    local S = _G.C_SuperTrack
    return ask(S and S.IsSuperTrackingUserWaypoint) == true
end

-- What leads the client's following (Enum.SuperTrackingType); nil for nothing or a client that does not tell.
local function leads()
    local S = _G.C_SuperTrack
    return ask(S and S.GetHighestPrioritySuperTrackingType)
end

-- The pin can stay followed under a quest or a flight master (Gear/PosTrack.lua): the navigation frame is theirs then.
local function otherLeads()
    local kind = leads()
    return kind ~= nil and kind ~= PIN
end

local function tracking() return pinFollowed() and not otherLeads() end

-- Whether the light should show at all: the setting, the client's pin followed, a navigation frame.
function B.Wanted()
    if not ns.Get("map.beacon") then return false end
    if not tracking() then return false end
    local get = api("GetFrame")
    local fr = get and select(2, pcall(get)) or nil
    nav = type(fr) == "table" and fr or nil
    return nav ~= nil
end

function B.OnScreen()
    if ask(api("HasValidScreenPosition")) == false then return false end
    if ask(api("WasClampedToScreen")) == true then return false end
    return true
end

-- The name over the light: Amisia's target while the client's pin is its own, else "Kartenmarkierung".
function B.Label()
    local t = ns.MapTarget and ns.MapTarget()
    if t and t.ours and type(t.label) == "string" and t.label ~= "" then return t.label end
    return L["Kartenmarkierung"]
end

function B.DistanceText()
    local d = ask(api("GetDistance"))
    if type(d) ~= "number" or d < 0 then return "" end
    return ns.Map.DistText(d)
end

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- Units on the screen one yard high at distance d (nil or not a number: T.BEACON.FAR; at least NEAR).
function B.PerYard(d)
    local S = T.BEACON
    if type(d) ~= "number" or d <= 0 then d = S.FAR end
    d = math.max(d, S.NEAR)
    local h = UIParent and UIParent:GetHeight() or 768
    return (h / 2) / math.tan(math.rad(S.FOV) / 2) / d
end

-- The column's height and how far its foot goes down under the client's point, at distance d.
function B.Size(d)
    local S = T.BEACON
    local px = B.PerYard(d)
    local drop = tonumber(ns.Get("map.beaconDrop")) or 0
    return clamp(S.BEAM_YD * px, S.BEAM_MIN, S.BEAM_MAX), math.max(0, drop) * px
end

-- Sizes and places the column for distance d: the foot drop under the client's point, the lowest part
-- fading towards the ground, widths and ring in proportion to the height.
function B.Layout(d)
    if not (f and nav) then return end
    local S = T.BEACON
    local h, drop = B.Size(d)
    local key = string.format("%.1f:%.1f", h, drop)
    if key == laid then return end
    laid = key
    local r = clamp(h / S.BEAM_H, S.THIN, S.WIDE)
    local foot = math.floor(h * S.FOOT + 0.5)
    f:SetSize(S.GLOW_W * r, h)
    f.glow:SetSize(S.GLOW_W * r, h - foot)
    f.glow:SetPoint("BOTTOM", f, "BOTTOM", 0, foot)
    f.glowFoot:SetSize(S.GLOW_W * r, foot)
    f.beam:SetSize(S.BEAM_W * r, h - foot)
    f.beam:SetPoint("BOTTOM", f, "BOTTOM", 0, foot)
    f.beamFoot:SetSize(S.BEAM_W * r, foot)
    f.ring:SetSize(S.RING_W * r, S.RING_H * r)
    f:ClearAllPoints()
    f:SetPoint("BOTTOM", nav, "CENTER", 0, -drop)
end

local function fill()
    f.name:SetText(B.Label())
    f.dist:SetText(B.DistanceText())
    local S = T.BEACON
    local w = math.max(f.name:GetStringWidth() or 0, f.dist:GetStringWidth() or 0)
    f.box:SetWidth(math.min(S.BOX_MAX, math.max(S.BOX_MIN, w + 2 * S.PAD)))
end

local function build()
    if f then return f end
    local S = T.BEACON
    f = CreateFrame("Frame", "AmisiaBeacon", UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:SetSize(S.GLOW_W, S.BEAM_H)
    f:EnableMouse(false)
    -- the wide soft glow and the bright core, both added to the background; each has a foot (the texture upside down over
    -- part of its height, light rising from FOOT_LOW at the ground), sized by B.Layout
    local function part(layer, w, a, foot)
        local t = f:CreateTexture(nil, layer)
        t:SetTexture(BEAM_TEX)
        t:SetSize(w, S.BEAM_H)
        t:SetPoint("BOTTOM", f, "BOTTOM", 0, 0)
        t:SetBlendMode("ADD")
        t:SetVertexColor(S.COLOR[1], S.COLOR[2], S.COLOR[3], a)
        if foot then t:SetTexCoord(0, 1, 1, S.FOOT_LOW) end
        return t
    end
    f.glow = part("BACKGROUND", S.GLOW_W, S.GLOW_ALPHA)
    f.glowFoot = part("BACKGROUND", S.GLOW_W, S.GLOW_ALPHA, true)
    f.beam = part("ARTWORK", S.BEAM_W, 1)
    f.beamFoot = part("ARTWORK", S.BEAM_W, 1, true)
    f.ring = f:CreateTexture(nil, "ARTWORK")
    f.ring:SetTexture(RING_TEX)
    f.ring:SetSize(S.RING_W, S.RING_H)
    f.ring:SetPoint("CENTER", f, "BOTTOM", 0, 0)
    f.ring:SetBlendMode("ADD")
    f.ring:SetVertexColor(S.COLOR[1], S.COLOR[2], S.COLOR[3], 1)
    local box = CreateFrame("Frame", nil, f)
    box:SetSize(S.BOX_MIN, S.BOX_H)
    box:SetPoint("BOTTOM", f, "TOP", 0, S.BOX_GAP)
    box:EnableMouse(false)
    W.Flat(box, 0, 0, 0, S.SHADE)
    W.Border(box, T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.6)
    f.box = box
    f.name = W.Text(box, T.FONT.body, S.BOX_MAX - 2 * S.PAD)
    f.name:SetPoint("TOP", box, "TOP", 0, -S.PAD_Y)
    f.name:SetJustifyH("CENTER")
    f.dist = W.Text(box, T.FONT.title, S.BOX_MAX - 2 * S.PAD)
    f.dist:SetPoint("BOTTOM", box, "BOTTOM", 0, S.PAD_Y)
    f.dist:SetJustifyH("CENTER")
    f:SetAlpha(0)
    -- every frame while shown: hidden at once when the place leaves the screen, the size with the
    -- distance; the text a few times a second
    f:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate MapBeacon", function(_, elapsed)
        local on = B.OnScreen()
        f:SetAlpha(on and 1 or 0)
        if on then B.Layout(ask(api("GetDistance"))) end
        acc = acc + (elapsed or 0)
        if acc >= S.TICK then
            acc = 0
            fill()
        end
    end))
    f:Hide()
    return f
end

function B.Update()
    if not B.Wanted() then
        nav = nil
        if f then f:Hide() end
        return
    end
    build()
    laid = nil
    B.Layout(ask(api("GetDistance")))
    acc = 0
    fill()
    f:SetAlpha(B.OnScreen() and 1 or 0)
    f:Show()
end

function B.Shown() return f ~= nil and f:IsShown() and f:GetAlpha() > 0 end

-- Following the pin (see the head): reached = the client said the place is reached (no following
-- until a new pin), lastFollow = when Amisia last followed it, waiting = a follow is planned.
local reached, lastFollow, waiting = false, nil, false
-- fresh = a new pin not followed yet (it goes before a followed quest), followed = the pin was followed at the last look,
-- stopped = the player stopped it (no following until a new pin), clearedAt = the client's last ClearAllSuperTracked
local fresh, followed, stopped, clearedAt = false, false, false, nil

local function hasPin()
    local M = _G.C_Map
    return M and type(M.HasUserWaypoint) == "function" and ask(M.HasUserWaypoint) == true or false
end

-- Follows the client's pin when the light wants it and nothing else holds it back; true when it did. anew: as a new pin
-- (the setting was switched).
function B.Follow(anew)
    if anew then fresh, stopped = true, false end
    if not ns.Get("map.beacon") or reached or stopped then return false end
    -- D-62: super tracking only where the client allows it safely (not in an instance, a fight or the lockdown);
    -- after the fight PLAYER_REGEN_ENABLED, after the instance PLAYER_ENTERING_WORLD follow again
    if ns.Map and ns.Map.ClientSafe and not ns.Map.ClientSafe() then return false end
    local S = _G.C_SuperTrack
    if not (S and type(S.SetSuperTrackedUserWaypoint) == "function") then return false end
    if not hasPin() then return false end
    if tracking() then
        fresh = false
        return false
    end
    if not fresh and otherLeads() then return false end
    local now = GetTime()
    if lastFollow and now - lastFollow < T.BEACON.REFOLLOW then
        if not waiting then
            waiting = true
            C_Timer.After(T.BEACON.REFOLLOW - (now - lastFollow), function()
                waiting = false
                if B.Follow() then B.Update() end
            end)
        end
        return false
    end
    lastFollow, fresh = now, false
    pcall(S.SetSuperTrackedUserWaypoint, true)
    return true
end

-- A moment later: after the client's own call that placed the pin unfollowed or stopped following.
local function followSoon()
    C_Timer.After(0, function()
        B.Follow()
        B.Update()
    end)
end

-- The pin is followed no more: the player's choice, unless the client cleared everything (the hook below, which may run
-- after the event), a new pin is on its way or the way to the corpse leads.
local function watchStop()
    local was = followed
    followed = pinFollowed()
    if followed then stopped = false end
    if followed or not was or fresh then return end
    C_Timer.After(0, function()
        if fresh or pinFollowed() or not hasPin() or leads() == CORPSE then return end
        if clearedAt and GetTime() - clearedAt < T.BEACON.REFOLLOW then return end
        stopped = true
    end)
end

for _, e in ipairs({ "NAVIGATION_FRAME_CREATED", "NAVIGATION_FRAME_DESTROYED" }) do
    ns.OnEvent(e, function() B.Update() end)
end
ns.OnEvent("SUPER_TRACKING_CHANGED", function()
    watchStop()
    B.Update()
end)
ns.OnEvent("USER_WAYPOINT_UPDATED", function()
    reached, stopped, fresh = false, false, true
    B.Update()
    followSoon()
end)
-- what a loading screen ends is nobody's choice
ns.OnEvent("PLAYER_LEAVING_WORLD", function() followed = false end)
ns.OnEvent("PLAYER_ENTERING_WORLD", function()
    followed = pinFollowed()
    B.Update()
    followSoon()
end)
ns.OnEvent("PLAYER_REGEN_ENABLED", followSoon)
ns.OnEvent("NAVIGATION_DESTINATION_REACHED", function() reached = true end)
if _G.C_SuperTrack and type(_G.C_SuperTrack.ClearAllSuperTracked) == "function" and hooksecurefunc then
    hooksecurefunc(_G.C_SuperTrack, "ClearAllSuperTracked", function()
        clearedAt = GetTime()
        followSoon()
    end)
end
ns.Listen("MAP_TARGET", function() if f and f:IsShown() then fill() end end)

function B._reset()
    nav, acc, laid = nil, 0, nil
    reached, lastFollow, waiting = false, nil, false
    fresh, followed, stopped, clearedAt = false, false, false, nil
    if f then f:Hide() end
end
end)
