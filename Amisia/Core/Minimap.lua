-- Amisia minimap button and addon compartment entry: left click opens the Amisia window, right click
-- a quick menu with the window's tabs (each opens its pages in the same menu), the target window, the raid note, the guild queue (in a guild), the dungeon bar (in a
-- dungeon while closed), the pull and break timer (leading or assisting a group), the settings and the
-- recording switch. Drag the button around the minimap; Alt + drag
-- places it anywhere on the screen (F-195, D-125: settings.minimap.x/y, the centre in the button's own
-- scale from the screen's bottom left; a plain drag puts it back on the edge); /amisia minimap hides
-- or shows it.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local ICON = "Interface\\AddOns\\Amisia\\Media\\Icons\\Amisia"
local DEFAULT_ANGLE = 200
local button

local function settings()
    AmisiaDB.settings.minimap = AmisiaDB.settings.minimap or {}
    local m = AmisiaDB.settings.minimap
    m.angle = tonumber(m.angle) or DEFAULT_ANGLE
    -- a free place only as a pair of numbers
    if type(m.x) ~= "number" or type(m.y) ~= "number" or m.x ~= m.x or m.y ~= m.y then m.x, m.y = nil, nil end
    return m
end

-- The side windows a tab's menu names right after the page they go with (actions that are no page):
-- page key -> entry, or nil.
local function windowAfter(key)
    if key == "gear" and ns.Gear and ns.Gear.Available() and ns.ToggleGearFrame then
        return { L["Ausrüstungstabelle"], function() ns.ToggleGearFrame() end }
    end
    return nil
end

local menuOwner   -- what the menu hangs on: the button, else the cursor (UIParent)
local function openMenu(group)
    -- the menu just closed for the click that runs this: open it again with the other entries
    ns.W.Menu(menuOwner or UIParent, ns.MinimapMenuEntries(group))
end

-- The quick menu, built from the registry as the window's tabs are (ns.PANEL_GROUPS, ns.Visible:
-- the view, expert mode, data there): without group one entry per tab with a visible page (a click
-- shows that tab's pages in the same menu), then the settings and the recording switch; with group
-- the tab's visible pages in their order (a side window after its page), "Zurück".
function ns.MinimapMenuEntries(group)
    local e = {}
    if group then
        for _, p in ipairs(ns.panels) do
            if ns.PanelGroup(p) == group and ns.Visible(p) then
                e[#e + 1] = { p.label, function() ns.ShowPage(p.key) end }
                e[#e + 1] = windowAfter(p.key)
            end
        end
        e[#e + 1] = { L["Zurück"], function() openMenu(nil) end }
        return e
    end
    for _, g in ipairs(ns.PANEL_GROUPS) do
        local names = {}
        for _, p in ipairs(ns.panels) do
            if ns.PanelGroup(p) == g.key and ns.Visible(p) then names[#names + 1] = p.label end
        end
        if #names > 0 then
            e[#e + 1] = { g.label .. " ...", function() openMenu(g.key) end, sub = g.key,
                tipTitle = g.label, tip = table.concat(names, ", ") }
        end
    end
    -- F-203: the target window in the first level (Forever, Gear/Map.lua)
    if ns.TargetWindow then
        e[#e + 1] = { L["Zielfenster"], function() ns.TargetWindow.Open() end, tipTitle = L["Zielfenster"],
            tip = ns.TargetWindow.Tip() }
    end
    -- F-196: the window "Raid-Notiz" in the first level (Raid/RaidNoteWindow.lua), also in a fight
    if ns.RaidNote and ns.RaidNote.Window then
        e[#e + 1] = { L["Raid-Notiz"], function() ns.RaidNote.Window.Toggle() end, tipTitle = L["Raid-Notiz"],
            tip = L["Das Fenster mit den Cooldowns und Einteilungen der Raidleitung."] }
    end
    -- F-309: the SR window while a round runs (Forever, Raid/SoftResRound.lua)
    if ns.SRRound and ns.SRRound.Window and ns.SRRound.View() then
        e[#e + 1] = { L["SR-Fenster"], function() ns.SRRound.Window.Toggle() end, tipTitle = L["SR-Fenster"],
            tip = L["Das Fenster der SR-Runde: Items reservieren und sehen, wer was will."] }
    end
    -- F-227: the window "Gilden-Warteschlange" in a guild, also without an own queue; the tooltip counts
    -- the members in a queue now
    if ns.GuildQueue and IsInGuild() then
        local n = ns.GuildQueue.Count()
        e[#e + 1] = { L["Gilden-Warteschlange"], function() ns.GuildQueue.Toggle() end, tipTitle = L["Gilden-Warteschlange"],
            tip = n > 0 and L["%d aus der Gilde warten gerade auf ein Schlachtfeld."]:format(n)
                or L["Gerade wartet niemand aus der Gilde (mit Amisia) auf ein Schlachtfeld."] }
    end
    -- F-168: the dungeon bar while inside a dungeon it knows and the bar is closed (module Dungeons & Raids)
    if ns.DungeonBar and ns.DungeonBar.CanShow and ns.DungeonBar.CanShow() then
        e[#e + 1] = { L["Dungeon-Leiste zeigen"], function() ns.DungeonBar.Show() end, tipTitle = L["Dungeon-Leiste"],
            tip = L["Holt die geschlossene Leiste mit Bossen, Quests, Zeit und Route dieses Dungeons zurück."] }
    end
    -- F-291: the small dungeon map while inside an instance with a map and the window closed (module Dungeons & Raids)
    if ns.DungeonMapWindow and ns.DungeonMapWindow.CanShow() then
        e[#e + 1] = { L["Dungeonkarte zeigen"], function() ns.DungeonMapWindow.Show() end, tipTitle = L["Dungeonkarte"],
            tip = L["Die Karte dieses Dungeons mit seinen Bossen in einem kleinen Fenster neben dem Spiel."] }
    end
    -- F-164: the pull and the break timer while leading or assisting a group (as the main window's status menu)
    if ns.PullTimer and IsInGroup() and ns.PullTimer.Mode() and ns.PullTimerMenu then
        for _, pe in ipairs(ns.PullTimerMenu()) do e[#e + 1] = pe end
    end
    e[#e + 1] = { L["Einstellungen"], function() ns.ShowPage("settings") end }
    -- the raid recording's switch
    e[#e + 1] = { ns.IsEnabled() and L["Aufnahme pausieren"] or L["Aufnahme fortsetzen"], function() ns.SetEnabled(not ns.IsEnabled()) end }
    return e
end

-- What both the button and the compartment entry do on a click.
local function click(mouse)
    if mouse == "RightButton" then
        menuOwner = (button and button:IsShown()) and button or UIParent
        ns.W.Menu(menuOwner, ns.MinimapMenuEntries())
    else
        ns.ToggleMain()
    end
end

local function tooltip(owner, anchor)
    GameTooltip:SetOwner(owner, anchor or "ANCHOR_LEFT")
    GameTooltip:AddLine("Amisia |cff8f86a3" .. (ns.VERSION or "") .. "|r", 0.89, 0.72, 0.34)
    local act = ns.Active and ns.Active()
    if act then
        GameTooltip:AddLine(L["Aufnahme läuft: %s"]:format(act.zone or "?"), 0.31, 0.75, 0.48)
    elseif ns.IsEnabled and not ns.IsEnabled() then
        GameTooltip:AddLine(L["Aufnahme pausiert"], 0.88, 0.64, 0.27)
    end
    -- the guild's orders an own character can craft (F-231)
    local orders = ns.GuildOrders and ns.GuildOrders.TooltipLine()
    if orders then GameTooltip:AddLine(orders, 0.8, 0.8, 0.8) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L["Linksklick"], L["Amisia-Fenster"], 1, 1, 1, 0.8, 0.8, 0.8)
    GameTooltip:AddDoubleLine(L["Rechtsklick"], L["Schnellmenü"], 1, 1, 1, 0.8, 0.8, 0.8)
    if owner == button then
        GameTooltip:AddDoubleLine(L["Ziehen"], L["Am Rand verschieben"], 1, 1, 1, 0.8, 0.8, 0.8)
        GameTooltip:AddDoubleLine(L["Alt + Ziehen"], L["Frei verschieben"], 1, 1, 1, 0.8, 0.8, 0.8)
    end
    GameTooltip:Show()
end

local function place()
    if not button then return end
    local m = settings()
    if m.x then
        button:ClearAllPoints()
        button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", m.x, m.y)
        return
    end
    local angle = math.rad(m.angle)
    local radius = (Minimap:GetWidth() or 140) / 2 + 5
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

-- While dragging, the button follows the cursor around the minimap's edge.
local function follow()
    local mx, my = Minimap:GetCenter()
    if not mx then return end
    local cx, cy = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale() or 1
    local m = settings()
    m.x, m.y = nil, nil
    m.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx)) % 360
    place()
end
follow = ns.Perf.Wrap("OnUpdate Minimap drag", follow)   -- /amisia leistung (F-184)

-- With Alt held at the drag's start the button follows the cursor freely; kept on the screen.
local function followFree()
    if not button then return end
    local cx, cy = GetCursorPosition()
    local scale = button:GetEffectiveScale() or 1
    if scale <= 0 then scale = 1 end
    local w, h = (UIParent:GetWidth() or 0) * (UIParent:GetEffectiveScale() or 1) / scale,
        (UIParent:GetHeight() or 0) * (UIParent:GetEffectiveScale() or 1) / scale
    local half = (button:GetWidth() or 31) / 2
    local x, y = cx / scale, cy / scale
    if w > 2 * half then x = math.min(math.max(x, half), w - half) end
    if h > 2 * half then y = math.min(math.max(y, half), h - half) end
    local m = settings()
    m.x, m.y = math.floor(x + 0.5), math.floor(y + 0.5)
    place()
end
followFree = ns.Perf.Wrap("OnUpdate Minimap drag", followFree)

-- Back to the minimap's edge at its last angle (the reset of the window positions, D-125).
function ns.ResetMinimapPosition()
    local m = AmisiaDB and AmisiaDB.settings and AmisiaDB.settings.minimap
    if m then m.x, m.y = nil, nil end
    place()
end

local function build()
    if button or not Minimap then return end
    button = CreateFrame("Button", "AmisiaMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetMovable(true)

    -- black under the icon (a see-through ground sits on black, not on the map)
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER", 0, 1)
    bg:SetTexture(ns.W.DISC)
    bg:SetVertexColor(0, 0, 0, 1)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(21, 21)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture(ICON)
    button.icon = icon
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    button:SetScript("OnClick", function(_, mouse) click(mouse) end)
    button:SetScript("OnEnter", function(self) tooltip(self, "ANCHOR_LEFT") end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", IsAltKeyDown() and followFree or follow)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

    place()
    ns.ShowMinimapButton(ns.Get("ui.minimap"))
end
ns.OnEvent("PLAYER_LOGIN", build)

function ns.ShowMinimapButton(on)
    if not button then build() end
    if not button then return end
    if on then button:Show() else button:Hide() end
end

ns.RegisterSlash("minimap", { desc = L["Minimap-Button ein- oder ausblenden"], run = function()
    ns.Set("ui.minimap", not ns.Get("ui.minimap"))
    ns.msg(ns.Get("ui.minimap") and L["Minimap-Button eingeblendet."] or L["Minimap-Button ausgeblendet. Einstellungen > Oberfläche > Minimap-Button holt ihn zurück."])
end })

-- The addon compartment (the addon menu at the minimap) calls these by name, from the TOC.
function Amisia_OnAddonCompartmentClick(_, mouse) click(mouse) end
function Amisia_OnAddonCompartmentEnter(_, frame) tooltip(frame, "ANCHOR_LEFT") end
function Amisia_OnAddonCompartmentLeave() GameTooltip:Hide() end
end)
