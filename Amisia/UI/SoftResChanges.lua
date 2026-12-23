-- The window "SRs nach dem Schließen geändert" (F-360, AmisiaSRChangesFrame, tokens T.SRCHANGES): one row per raider who swapped after the
-- round was opened again (Raid/SoftResWatch.lua): what he had and what he has now. The host sets it back or allows it, the raid
-- leader only reads. Opens by itself, never in combat; closed by hand it comes back only for a new swap.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local R, Watch = ns.SRRound, ns.SRWatch
local S = T.SRCHANGES
local GREY = T.GREY

local CW = {}
Watch.Window = CW
local F

local function names(ids)
    if #ids == 0 then return GREY .. L["nichts##SR"] .. "|r" end
    local out = {}
    for i, id in ipairs(ids) do out[i] = W.ItemText(id) end
    return table.concat(out, ", ")
end

local function tip(self)
    local e = self.item or self:GetParent().item
    if not e then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.ClassColored(e.name, e.class))
    GameTooltip:AddLine(L["Vorher: %s"]:format(names(e.lost)), 1, 1, 1, true)
    GameTooltip:AddLine(L["Jetzt: %s"]:format(names(e.gained)), 1, 1, 1, true)
    GameTooltip:Show()
end

local function build()
    F = W.Window("AmisiaSRChangesFrame", S.W, S.H, { strata = "DIALOG" })
    F:SetPoint("CENTER", UIParent, "CENTER", 0, S.Y)
    F:SetTitle(L["SRs nach dem Schließen geändert"])
    F.info = W.Text(F, T.FONT.hint, S.W - 2 * T.WINDOW_PAD, true)
    F.info:SetPoint("TOPLEFT", T.WINDOW_PAD, S.INFO_Y)
    F.info:SetHeight(S.INFO_H)
    F.info:SetJustifyV("TOP")
    F.list = W.List(F, S.ROWS, S.ROW_H, function(r)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(S.ICON, S.ICON)
        r.icon:SetPoint("LEFT", S.ICON_X, 0)
        r.name = W.Text(r, T.FONT.body, S.TEXT_W)
        r.name:SetPoint("TOPLEFT", S.TEXT_X, S.NAME_Y)
        r.what = W.Text(r, T.FONT.text, S.TEXT_W)
        r.what:SetPoint("TOPLEFT", S.TEXT_X, S.WHAT_Y)
        r.permit = W.FramedLink(r, L["Erlauben"], function(self)
            local e = self:GetParent().item
            if e then R.Permit(e.name) Watch.Check() end
        end)
        r.reset = W.FramedLink(r, L["Zurücksetzen"], function(self)
            local e = self:GetParent().item
            if e then R.ResetTo(e.name) Watch.Check() end
        end)
        W.FitChip(r.permit, S.BUTTON_MIN)
        W.FitChip(r.reset, S.BUTTON_MIN)
        r.permit:SetPoint("RIGHT", -S.ICON_X, 0)
        r.reset:SetPoint("RIGHT", r.permit, "LEFT", -T.CHIP_GAP, 0)
        r:SetScript("OnEnter", tip)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end, function(r, e)
        W.SetClassIcon(r.icon, e.class)
        r.name:SetText(ns.ClassColored(e.name, e.class))
        r.what:SetText(names(e.lost) .. " -> " .. names(e.gained))
        r.permit:SetShown(F.host)
        r.reset:SetShown(F.host)
    end)
    F.list:SetPoint("TOPLEFT", T.WINDOW_PAD, S.LIST_Y)
    F.list:SetPoint("TOPRIGHT", -(T.WINDOW_PAD + T.SCROLL_ROOM), S.LIST_Y)
end

local function fill(rows, host)
    F.host = host and true or false
    F.info:SetText(host and L["Diese Raider hatten schon reserviert und haben nach dem Wiederöffnen getauscht. \"Zurücksetzen\" gibt ihnen den alten Stand zurück und flüstert es ihnen."]
        or L["Diese Raider hatten schon reserviert und haben nach dem Wiederöffnen getauscht. Zurücksetzen kann es nur die Lootleitung."])
    F.list:SetItems(rows)
end

function CW.Show(rows, host)
    if not F then build() end
    fill(rows, host)
    F:Show()
    if F.Raise then F:Raise() end
end

-- Follows while it is open; empty it closes.
function CW.Update(rows, host)
    if not F or not F:IsShown() then return end
    if #rows == 0 then F:Hide() return end
    fill(rows, host)
end

function CW.Hide() if F then F:Hide() end end
function CW.Shown() return F ~= nil and F:IsShown() end

end)
