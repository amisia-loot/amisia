-- The small dungeon map (F-291, AmisiaDungeonMap, tokens T.DMAPWIN, ns.DungeonMapWindow): the instance map of
-- UI/DungeonMapView.lua in a window of its own beside the game, with the floor arrows, the status line and, under them,
-- the switches "Position" and "Folgen" (UI/DungeonMapPlayer.lua) and the link "Einstellungen". It shows the dungeon or
-- raid stood in (the dungeon bar's, DBar.Here), or the one the page opened it with until the next instance.
-- Opened by the segment "Karte" of the dungeon bar, "Kleine Karte" on the part Karte of the pages, "Dungeonkarte zeigen"
-- in the minimap menu, the key binding "Amisia: Dungeonkarte" (Bindings.xml, which the client reads by itself) and
-- `/amisia karte klein`; by itself on entering a dungeon only with dungeonmap.auto. It closes on leaving the instance
-- (not for a ghost on its way back). A plain frame without protected calls: it opens, moves and sizes in a fight too.
-- Escape leaves it open, as the other tool windows. Moved at its title, sized by the grip; place and size in
-- settings.dungeonMapWin = { point, x, y, w, h, asked (the question of "Position" was answered with yes) }, reset by
-- "Fensterposition zurücksetzen". Here too: the settings section "Dungeonkarte" (dungeonmap).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local S = T.DMAPWIN
local R = ns.Runs
local V = ns.DungeonMapView

local MW = {}
ns.DungeonMapWindow = MW

local F
local asked          -- the key the page opened it with; nil: the instance stood in
local entry          -- R.entry of the instance last seen
local inside = false -- stood in an instance the facts know when last looked

function MW.State()
    if not AmisiaDB then return nil end
    AmisiaDB.settings = AmisiaDB.settings or {}
    if type(AmisiaDB.settings.dungeonMapWin) ~= "table" then AmisiaDB.settings.dungeonMapWin = {} end
    return AmisiaDB.settings.dungeonMapWin
end

local function here() return (ns.DungeonBar.Here()) end

-- A saved width or height within its limits, else the window's own.
local function sizeOr(v, least, most, own)
    v = tonumber(v)
    return v and v >= least and v <= most and v or own
end

local function place()
    if not F then return end
    local st = MW.State() or {}
    F:SetSize(sizeOr(st.w, S.MIN_W, S.MAX_W, S.W), sizeOr(st.h, S.MIN_H, S.MAX_H, S.H))
    W.PlaceWindow(F, st, "RIGHT", UIParent, "RIGHT", -S.EDGE_X, S.EDGE_Y)
end

function ns.ResetDungeonMapPosition()
    local st = MW.State()
    if st then st.point, st.x, st.y, st.w, st.h = nil, nil, nil, nil, nil end
    place()
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
-- The grip in the lower right corner: a drag sizes the window from its upper left corner.
local function buildGrip()
    local g = CreateFrame("Button", nil, F)
    g:SetSize(S.GRIP, S.GRIP)
    g:SetPoint("BOTTOMRIGHT", -3, 3)
    g:SetFrameLevel(F:GetFrameLevel() + 10)
    g:SetNormalTexture(T.RUNTIMER.GRIP_TEX .. "Up")
    g:SetPushedTexture(T.RUNTIMER.GRIP_TEX .. "Down")
    g:SetHighlightTexture(T.RUNTIMER.GRIP_TEX .. "Highlight")
    local sx, sy, sw, sh
    local function cursor()
        local x, y = GetCursorPosition()
        local scale = F:GetEffectiveScale()
        scale = scale > 0 and scale or 1
        return (x or 0) / scale, (y or 0) / scale
    end
    local function anchor()
        local left, top = F:GetLeft(), F:GetTop()
        if not (left and top) then return end
        F:ClearAllPoints()
        F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top - (UIParent:GetHeight() or 0))
    end
    g:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        anchor()
        sx, sy = cursor()
        sw, sh = F:GetWidth(), F:GetHeight()
        self:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate DungeonMap resize", function()
            local x, y = cursor()
            F:SetSize(math.max(S.MIN_W, math.min(S.MAX_W, sw + x - sx)), math.max(S.MIN_H, math.min(S.MAX_H, sh + sy - y)))
        end))
    end)
    local function stop(self)
        if not sx then return end
        self:SetScript("OnUpdate", nil)
        sx, sy = nil, nil
        local st = MW.State()
        if st then st.w, st.h = math.floor(F:GetWidth() + 0.5), math.floor(F:GetHeight() + 0.5) end
        W.SaveWindowPlace(F, st)
    end
    g:SetScript("OnMouseUp", stop)
    g:SetScript("OnHide", stop)   -- hidden in the middle of a drag
    W.Tooltip(g, L["Größe ändern"], L["Ziehen ändert die Größe des Fensters."])
    return g
end

local function build()
    if F then return F end
    F = W.Window("AmisiaDungeonMap", S.W, S.H, { title = L["Dungeonkarte"], strata = "MEDIUM", escape = false,
        onDragStop = function(f) W.SaveWindowPlace(f, MW.State()) end })
    F.map = V.New(F, { bar = true, small = true })
    F.map:SetPoint("TOPLEFT", S.PAD, -S.TOP)
    F.map:SetPoint("BOTTOMRIGHT", -S.PAD, S.FOOT_Y + T.CHIP_H)
    F.map:Show()
    local p = ns.DungeonMapPlayer.Attach(F.map, "mini", F)
    F.player = p
    function p.OnSwitches()
        W.Row(F, { p.live, p.follow }, T.LAYOUT.ITEM_GAP, S.PAD - T.TAB_PAD, S.FOOT_Y, { point = "BOTTOMLEFT", shown = true })
    end
    p.OnSwitches()
    F.settings = W.SettingsLink(F, "dungeonmap")
    F.settings:SetPoint("BOTTOMRIGHT", -(S.PAD + S.GRIP_ROOM), S.FOOT_Y)
    F.grip = buildGrip()
    place()
    return F
end

-- Fills the window with the map it is asked for: the page's, else the instance stood in (none: as it is). again: the
-- same map too (opened anew: kills and marks may have changed while it was closed).
local function fill(again)
    if not F then return end
    local key, sure = ns.DungeonBar.Here()
    if asked then key, sure = asked, true end
    if not key then return end
    local f = R.Fact(key)
    -- a map of several dungeons before the first kill (D-106): the client's name of the instance, as on the bar
    F:SetTitle(not sure and (select(3, ns.RunTimes.InstanceNow())) or f and ns.Dungeons.Name(f) or key)
    if again or F.map.key ~= key then V.Show(F.map, key) end
end

---------------------------------------------------------------------------
-- Opening and closing
---------------------------------------------------------------------------
function MW.Shown() return F ~= nil and F:IsShown() and F.map.key or nil end

-- Whether key has a map to show.
function MW.Has(key) return key ~= nil and V.Has(key) end

-- Shows the map of key (nil: of the instance stood in); false and a line in the chat without one.
function MW.Show(key)
    local now = here()
    if not (key or now) then
        ns.msg(L["Die kleine Dungeonkarte zeigt den Dungeon, in dem du stehst. Für einen anderen: Seite Dungeons oder Raids, Reiter Karte, \"Kleine Karte\"."])
        return false
    end
    asked = key ~= now and key or nil
    build()
    F:Show()
    fill(true)
    return true
end

function MW.Hide() if F then F:Hide() end end

-- A second call with the same map closes it.
function MW.Toggle(key)
    local want = key or here()
    if want and MW.Shown() == want then
        MW.Hide()
        return false
    end
    return MW.Show(key)
end

-- Whether the minimap menu offers it: in an instance with a map, the window not shown.
function MW.CanShow()
    local key = here()
    return MW.Has(key) and not MW.Shown()
end

-- Another world, a kill: the map follows the instance stood in, opens by itself (dungeonmap.auto, a dungeon entered,
-- not after a /reload) and closes outside.
local function look(quiet)
    local key = here()
    if not key then
        if not inside or UnitIsGhost and ns.Plain(UnitIsGhost("player")) then return end
        inside = false
        asked = nil
        MW.Hide()
        return
    end
    inside = true
    if entry ~= R.entry then
        entry, asked = R.entry, nil
        if not quiet and ns.Get("dungeonmap.auto") and not ns.Dungeons.IsRaid(key) and MW.Has(key) then MW.Show() end
    end
    if F and F:IsShown() then fill() end
end
ns.OnEvent("PLAYER_ENTERING_WORLD", function(login, reload) look(login or reload) end)
ns.OnEvent("ZONE_CHANGED_NEW_AREA", function() look() end)
ns.OnEvent("PLAYER_UNGHOST", function() look() end)
ns.Listen("RUN", function() if F and F:IsShown() then look() end end)

-- The key binding (Bindings.xml of this folder; the client reads its names from these globals)
_G.BINDING_HEADER_AMISIA = "Amisia"
_G.BINDING_NAME_AMISIA_DUNGEON_MAP = L["Amisia: Dungeonkarte"]
_G.AmisiaDungeonMapKey = function() MW.Toggle() end

ns.RegisterSettings{ key = "dungeonmap", label = L["Dungeonkarte"], order = 51, group = "dungeons", pages = { "dungeons", "raidjournal" }, items = {
    { key = "dungeonmap.live", type = "toggle", label = L["Eigene Position in Dungeons zeigen"], default = false,
      tip = L["Ein Punkt auf der Dungeonkarte zeigt, wo du stehst. Amisia leiht sich dafür das verfolgte Ziel des Spiels, solange eine Karte der Instanz offen ist, nie im Kampf; danach kommt es zurück. Auch als \"Position\" an der Karte."] },
    { key = "dungeonmap.follow", type = "toggle", label = L["Karte folgt mir"], default = true,
      tip = L["Die Karte hält deinen Punkt im Bild und wechselt auf deine Ebene. Auch als \"Folgen\" an der Karte."] },
    { key = "dungeonmap.portraits", type = "toggle", label = L["Bossbilder auf der Karte"], default = true,
      tip = L["Die Bosse stehen mit ihrem runden Bild auf der Karte, getötete grau, der nächste golden. Aus: Totenköpfe."] },
    { key = "dungeonmap.style", type = "choice", label = L["Stil der Karten"], default = "drawn",
      values = { { "drawn", L["gezeichnet"] }, { "game", L["Spielgrafik"] } },
      tip = L["Gezeichnet: Pergamentkarten mit farbigen Räumen, wo es sie gibt (Raids und alte Dungeons). Spielgrafik: die Minikarte des Spiels."] },
    { key = "dungeonmap.way", type = "choice", label = L["Weg auf der Karte"], default = "all",
      values = { { "all", L["ganzer Weg"] }, { "next", L["nur zum nächsten Boss"] }, { "off", L["aus##Weg"] } },
      tip = L["Eine Linie zeigt den üblichen Weg durch den Dungeon oder Raid, das Stück zum nächsten Boss in Gold. Wo es mehrere Ebenen gibt, führt ein Klick auf eine Tür zur anderen Ebene."] },
    { key = "dungeonmap.next", type = "toggle", label = L["Nächsten Boss mit Entfernung nennen"], default = true,
      tip = L["Unter der Karte steht mit deiner Position der nächste Boss und wie weit er entfernt ist (Luftlinie)."] },
    { key = "dungeonmap.auto", type = "toggle", label = L["Kleine Karte beim Betreten eines Dungeons öffnen"], default = false,
      tip = L["Aus: Sie öffnet mit \"Karte\" in der Dungeon-Leiste, \"Kleine Karte\" auf der Seite, im Minimap-Menü oder mit einer Taste (Tastenbelegung des Spiels, Amisia). In Raids nur so."] },
    { key = "dungeonmap.diag", type = "toggle", label = L["Messdaten der Position aufzeichnen"], default = true,
      tip = L["Schreibt auf, wie genau die Position gemessen wurde: nur in deinem Spielstand, ohne Namen und begrenzt. Hilft, die Position zu verbessern."] },
    { key = "dungeonmap.test", type = "button", label = L["Position testen"], run = function() ns.PosDiag.Start() end,
      tip = L["Misst 20 Sekunden lang, wie genau Amisia deinen Ort findet, und sagt es dir im Chat. Am besten draußen: dort kennt das Spiel deinen echten Ort. Dein verfolgtes Ziel kommt danach zurück. Auch: /amisia selbsttest position"] },
    { key = "dungeonmap.testFight", type = "button", label = L["Position im Kampf testen"], run = function() ns.PosDiag.Start(true) end,
      tip = L["Vor einem Kampf klicken: Amisia liest dann 15 Sekunden lang mit, ob das Spiel seinen Navigationspunkt im Kampf noch zeigt. Im Kampf schaltet es nichts um."] },
} }

-- for the tests
function MW._reset()
    MW.Hide()
    asked, entry, inside = nil, nil, false
end
end)
