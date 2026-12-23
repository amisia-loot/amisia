-- The bar of a running break (F-361, D-271, AmisiaBreakBar, tokens T.BREAKBAR): "Pause", the time left, a bar that runs down, until
-- when and who announced it. It follows Raid/PullTimer.lua (event PULLTIMER), also for a break another one announced. A drag moves
-- it (settings.breakBar), a right click hides it for this break; the setting pull.breakBar switches it off.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local S = T.BREAKBAR

local BB = {}
ns.BreakBar = BB
local F
local hidden       -- the break hidden by a right click
local drawn        -- the second drawn last

local function state()
    if not AmisiaDB then return nil end
    AmisiaDB.settings = AmisiaDB.settings or {}
    if type(AmisiaDB.settings.breakBar) ~= "table" then AmisiaDB.settings.breakBar = {} end
    return AmisiaDB.settings.breakBar
end

local function place()
    local s = AmisiaDB and AmisiaDB.settings
    W.PlaceWindow(F, s and type(s.breakBar) == "table" and s.breakBar or nil, "TOP", UIParent, "TOP", 0, S.Y)
end

local function build()
    F = CreateFrame("Button", "AmisiaBreakBar", UIParent)
    F:SetSize(S.W, S.H)
    F:SetFrameStrata("MEDIUM")
    F:SetClampedToScreen(true)
    F:SetMovable(true)
    F:EnableMouse(true)
    F:RegisterForDrag("LeftButton")
    F:RegisterForClicks("RightButtonUp")
    W.Flat(F, 0, 0, 0, S.SHADE)
    W.Border(F, T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.5)
    F.title = W.Text(F, T.FONT.big, S.W - 2 * S.PAD - S.TIME_W)
    F.title:SetPoint("TOPLEFT", S.PAD, -S.TOP)
    F.title:SetHeight(S.TITLE_H)
    F.title:SetText(L["Pause##Raid"])
    F.time = W.Text(F, T.FONT.big, S.TIME_W)
    F.time:SetPoint("TOPRIGHT", -S.PAD, -S.TOP)
    F.time:SetHeight(S.TITLE_H)
    F.time:SetJustifyH("RIGHT")
    F.empty = F:CreateTexture(nil, "ARTWORK")
    F.empty:SetPoint("TOPLEFT", S.PAD, S.BAR_Y)
    F.empty:SetSize(S.W - 2 * S.PAD, S.BAR_H)
    F.empty:SetColorTexture(S.EMPTY[1], S.EMPTY[2], S.EMPTY[3], S.EMPTY[4])
    F.fill = F:CreateTexture(nil, "OVERLAY")
    F.fill:SetPoint("TOPLEFT", S.PAD, S.BAR_Y)
    F.fill:SetHeight(S.BAR_H)
    F.note = W.Text(F, T.FONT.hint, S.W - 2 * S.PAD)
    F.note:SetPoint("TOPLEFT", S.PAD, S.NOTE_Y)
    F.note:SetHeight(S.NOTE_H)
    F:SetScript("OnDragStart", function(self) self:StartMoving() end)
    F:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        W.SaveWindowPlace(self, state())
    end)
    F:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" then return end
        hidden = select(4, ns.PullTimer.BreakNow())
        self:Hide()
    end)
    F:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L["Pause##Raid"], 1, 0.82, 0)
        GameTooltip:AddLine(L["Ziehen: verschieben. Rechtsklick: für diese Pause ausblenden."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    F:SetScript("OnLeave", function() GameTooltip:Hide() end)
    F:Hide()
    place()
end

local function draw(left, total, from)
    F.time:SetText(("%d:%02d"):format(math.floor(left / 60), left % 60))
    local c = left <= S.LAST_S and S.LAST or S.FILL
    F.fill:SetColorTexture(c[1], c[2], c[3], c[4])
    F.fill:SetWidth(math.max(1, (S.W - 2 * S.PAD) * math.min(1, left / math.max(1, total))))
    local til = date("%H:%M", time() + left)
    F.note:SetText(from and L["bis %s, angesagt von %s"]:format(til, ns.StripOwnRealm(from) or from) or L["bis %s"]:format(til))
end

local function update()
    local left, total, from, which = ns.PullTimer.BreakNow()
    if not which then hidden = nil end
    if not which or hidden == which or ns.Get("pull.breakBar") == false then
        drawn = nil
        if F and F:IsShown() then F:Hide() end
        return
    end
    if not F then build() end
    if not F:IsShown() then drawn = nil F:Show() end
    -- PULLTIMER comes four times a second, the text changes once
    if drawn == left then return end
    drawn = left
    draw(left, total, from)
end
BB.Update = update

-- Back to its first place (ns.ResetPositions).
function ns.ResetBreakBarPosition()
    if AmisiaDB and AmisiaDB.settings then AmisiaDB.settings.breakBar = nil end
    if F then place() end
end

ns.Listen("PULLTIMER", update)
end)
