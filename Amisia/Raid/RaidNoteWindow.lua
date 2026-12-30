-- The two note windows (F-196, F-413, D-126, D-314, tokens T.RAIDNOTE): "Raid-Notiz" (AmisiaRaidNote, RN.Window; in an own party
-- "Gruppen-Notiz", F-213) with the current note, and "Eigene Notiz" (AmisiaOwnNote, RN.OwnWindow) with the own note or, in a
-- dungeon, the own dungeon note (F-212, ns.DungeonNotes). With raidnote.bare a window is its text alone; the frame and the buttons
-- come with the mouse. Drag moves, the grip sizes, the lock fixes both (clicks go through). No protected frames: they open, close
-- and scroll in a fight; moving and sizing wait. settings.raidNoteWindow, settings.ownNoteWindow = { point, x, y, w, h, locked }.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local S = T.RAIDNOTE
local RN = ns.RaidNote

local LOCK_TEX = "Interface\\Buttons\\LockButton-Locked-Up"
local OPEN_TEX = "Interface\\Buttons\\LockButton-Unlocked-Up"
local GREY = "|cff8f86a3"

local function dungeonKey()
    -- in a raid the own note stays (the cooldowns); the dungeon note only in a dungeon
    if RN.Mode() == "raid" then return nil end
    local _, kind = IsInInstance()
    if ns.Plain(kind) ~= "party" then return nil end
    local NT = ns.DungeonNotes
    return NT and NT.HereKey and NT.HereKey() or nil
end

-- The own dungeon note as the window shows it: its text (own, so item links stay) with raid marks, then each boss note.
local function dungeonText(k)
    local NT = ns.DungeonNotes
    if not NT then return "" end
    local lines = {}
    local t = NT.Get(k)
    if t ~= "" then lines[#lines + 1] = RN.Marks(t) end
    for _, b in ipairs(NT.BossNotes(k)) do
        lines[#lines + 1] = "|cffffd100" .. b.name .. ":|r " .. RN.Marks(b.text)
    end
    return table.concat(lines, "\n")
end

local function dungeonName(k)
    local f = ns.Runs and ns.Runs.Fact(k)
    return f and ns.Dungeons and ns.Dungeons.Name(f) or k
end

local function bare() return ns.Get("raidnote.bare") ~= false end

-- One note window. def: name, key (its table in AmisiaDB.settings), h, y (its own place), title(), from(), text().
local function noteWindow(def)
    local RW = {}
    local F

    local function state()
        AmisiaDB.settings = AmisiaDB.settings or {}
        local st = AmisiaDB.settings[def.key]
        if type(st) ~= "table" then
            st = {}
            AmisiaDB.settings[def.key] = st
        end
        local w, h = tonumber(st.w), tonumber(st.h)
        st.w = (w and w >= S.MIN_W and w <= S.MAX_W) and math.floor(w) or nil
        st.h = (h and h >= S.MIN_H and h <= S.MAX_H) and math.floor(h) or nil
        st.locked = st.locked == true or nil
        return st
    end

    -- What of the window shows: everything, or (raidnote.bare) the text alone until the mouse is over it; locked, the mouse brings
    -- only the lock and the close button.
    local function paint()
        local locked = state().locked
        local near = not bare() or F.near or F.sizing or false
        local frame = near and not (bare() and locked)
        F:EnableMouse(not locked)
        F.ground:SetShown(frame)
        for _, e in ipairs(F.edges) do e:SetShown(frame) end
        F.TitleContainer:SetShown(frame)
        F.from:SetShown(frame)
        F.settings:SetShown(frame and not locked)
        F.grip:SetShown(frame and not locked)
        F.lock:SetShown(near)
        F.CloseButton:SetShown(near)
        if F.note.bar then F.note.bar:SetAlpha(near and 1 or 0) end
        F.lock.icon:SetTexture(locked and LOCK_TEX or OPEN_TEX)
    end

    -- IsMouseOver also answers for a locked window, which takes no mouse
    local watch = ns.Perf.Wrap("OnUpdate RaidNote hover", function(self, elapsed)
        self.since = (self.since or 0) + (elapsed or 0)
        if self.since < S.HOVER then return end
        self.since = 0
        local near = self:IsMouseOver() and true or false
        if near ~= self.near then
            self.near = near
            paint()
        end
    end)

    local function refresh()
        if not F or not F:IsShown() then return end
        F:SetTitle(def.title())
        F.from:SetText(def.from())
        F.note:SetText(def.text())
    end
    RW.Refresh = refresh

    function RW.Restyle()
        if not F then return end
        local a = (tonumber(ns.Get("raidnote.alpha")) or 70) / 100
        F.ground:SetColorTexture(0, 0, 0, a)
        local size = tonumber(ns.Get("raidnote.font")) or 12
        local base = _G.GameFontHighlight
        local font, _, flags
        if base and base.GetFont then font, _, flags = base:GetFont() end
        -- without a ground the text needs an outline over a bright floor
        if font and F.note.fs.SetFont then F.note.fs:SetFont(font, size, bare() and "OUTLINE" or flags) end
        F:SetScript("OnUpdate", bare() and watch or nil)
        paint()
        refresh()
    end

    local function place()
        local st = state()
        F:SetSize(st.w or S.W, st.h or def.h)
        W.PlaceWindow(F, st, "RIGHT", UIParent, "RIGHT", -S.EDGE_X, def.y)
    end

    local function buildGrip()
        local g = W.GripButton(F)
        local sx, sy, sw, sh
        local function cursor()
            local x, y = GetCursorPosition()
            local scale = F:GetEffectiveScale()
            scale = scale > 0 and scale or 1
            return (x or 0) / scale, (y or 0) / scale
        end
        g:SetScript("OnMouseDown", function(self, button)
            if button ~= "LeftButton" or InCombatLockdown() or state().locked then return end
            local left, top = F:GetLeft(), F:GetTop()
            if left and top then
                F:ClearAllPoints()
                F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
            end
            sx, sy = cursor()
            sw, sh = F:GetWidth(), F:GetHeight()
            F.sizing = true
            self:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate RaidNote resize", function()
                local x, y = cursor()
                local w = math.max(S.MIN_W, math.min(S.MAX_W, sw + (x - sx)))
                local h = math.max(S.MIN_H, math.min(S.MAX_H, sh + (sy - y)))
                F:SetSize(w, h)
            end))
        end)
        local function stop(self)
            if not sx then return end
            self:SetScript("OnUpdate", nil)
            sx, sy = nil, nil
            F.sizing = nil
            local st = state()
            st.w, st.h = math.floor(F:GetWidth() + 0.5), math.floor(F:GetHeight() + 0.5)
            local left, top = F:GetLeft(), F:GetTop()
            if left and top then
                F:ClearAllPoints()
                F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, top - (UIParent:GetHeight() or 0))
            end
            W.SaveWindowPlace(F, st)
            refresh()
        end
        g:SetScript("OnMouseUp", stop)
        g:SetScript("OnHide", stop)
        W.Tooltip(g, L["Größe ändern"], L["Ziehen ändert die Größe des Fensters."])
        return g
    end

    local function build()
        if F then return F end
        F = W.Window(def.name, S.W, def.h, { flat = true, resize = false, title = def.title(), strata = "MEDIUM", escape = false,
            bg = { 0, 0, 0, 0.7 }, onShow = refresh,
            onDragStop = function(f) W.SaveWindowPlace(f, state()) end })
        F:SetResizable(true)
        -- moving waits until after a fight (not a protected frame, but a drag in a fight is a click too many)
        F:SetScript("OnDragStart", function(self)
            if InCombatLockdown() or state().locked then return end
            self:StartMoving()
        end)
        F.from = W.Text(F, T.FONT.hint, S.W - 2 * S.PAD - S.LINK_W)
        F.from:SetPoint("TOPLEFT", S.PAD, -S.TOP)
        F.from:SetPoint("TOPRIGHT", -(S.PAD + S.LINK_W), -S.TOP)
        -- the way to its switches (D-166): the section "Raid- und Gruppen-Notiz", at the end of the "from" line
        F.settings = W.SettingsLink(F, "raidnote")
        F.settings:SetPoint("RIGHT", F, "TOPRIGHT", -S.PAD, -(S.TOP + S.FROM_H / 2))
        F.note = W.ScrollText(F)
        F.note:SetPoint("TOPLEFT", S.PAD, -(S.TOP + S.FROM_H))
        F.note:SetPoint("BOTTOMRIGHT", -(S.PAD + S.BAR), S.PAD + S.GRIP / 2)
        F.note:HookScript("OnSizeChanged", function() if not F.sizing then refresh() end end)
        F.lock = W.IconButton(F, S.LOCK, { file = OPEN_TEX }, function()
            if InCombatLockdown() then return end
            local st = state()
            st.locked = not st.locked or nil
            paint()
        end, "L")
        F.lock:SetPoint("RIGHT", F.CloseButton, "LEFT", -S.LOCK_GAP, 0)
        W.Tooltip(F.lock, L["Sperren"], L["Sperrt Stelle und Größe; gesperrt gehen Mausklicks durch das Fenster. Nicht im Kampf."])
        F.grip = buildGrip()
        place()
        RW.Restyle()
        return F
    end

    function RW.Show()
        build()
        F:Show()
        refresh()
    end

    function RW.Hide() if F then F:Hide() end end
    function RW.Shown() return F ~= nil and F:IsShown() end
    function RW.Toggle()
        if RW.Shown() then RW.Hide() else RW.Show() end
    end

    function RW.Reset()
        if AmisiaDB and AmisiaDB.settings then AmisiaDB.settings[def.key] = nil end
        if F and not InCombatLockdown() then
            place()
            paint()
            refresh()
        end
    end

    ns.Listen("RAIDNOTE", refresh)
    ns.Listen("DUNGEON_NOTES", refresh)
    -- the roster comes in bursts and a long note is dear to draw: one refresh 0.5 s after the first
    local rosterPending = false
    ns.OnEvent("GROUP_ROSTER_UPDATE", function()
        if rosterPending or not RW.Shown() then return end
        rosterPending = true
        C_Timer.After(0.5, function()
            rosterPending = false
            refresh()
        end)
    end)
    return RW
end

local RW = noteWindow({ name = "AmisiaRaidNote", key = "raidNoteWindow", h = S.H, y = 0,
    title = function() return RN.Mode() == "party" and L["Gruppen-Notiz"] or L["Raid-Notiz"] end,
    from = function()
        local c = RN.Shown()
        return c and L["von %s, %s"]:format(c.by, date("%H:%M", c.at)) or ""
    end,
    text = function()
        local c = RN.Shown()
        if c then return RN.Render(c.text) end
        return GREY .. (RN.Mode() == "party" and L["Keine Gruppen-Notiz. Der Gruppenleiter schickt sie."]
            or L["Keine Raid-Notiz. Die Raidleitung schickt sie vor dem Pull."]) .. "|r"
    end })
RN.Window = RW

local OW = noteWindow({ name = "AmisiaOwnNote", key = "ownNoteWindow", h = S.OWN_WIN_H, y = -((S.H + S.OWN_WIN_H) / 2 + S.OWN_WIN_GAP),
    title = function()
        local k = dungeonKey()
        return k and L["Deine Notiz zu %s"]:format(dungeonName(k)) or L["Eigene Notiz"]
    end,
    from = function() return L["Nur für dich, wird nie gesendet."] end,
    text = function()
        local k = dungeonKey()
        if k then return dungeonText(k) end
        local own = RN.Own()
        if own ~= "" then return RN.Render(own) end
        return GREY .. L["Keine eigene Notiz. Du schreibst sie auf der Seite Raid- und Gruppen-Notiz."] .. "|r"
    end })
RN.OwnWindow = OW
function OW.HasText() return dungeonKey() ~= nil or RN.Own() ~= "" end

function ns.ResetRaidNotePosition()
    RW.Reset()
    OW.Reset()
end

-- Entering a dungeon (F-213): once per entry the window of the group note and that of the own dungeon note.
local lastInst
function RW.OnEnter(reload)
    OW.Refresh() -- an open window changes to the note of this place
    local inside, kind = IsInInstance()
    if not ns.Plain(inside) or ns.Plain(kind) ~= "party" then
        lastInst = nil
        return
    end
    local id = select(8, GetInstanceInfo())
    if id == lastInst then return end
    lastInst = id
    if reload or not ns.Get("raidnote.dungeonOpen") then return end
    if RN.Mode() == "party" and RN.Party() then RN.ShowSoon() end
    if dungeonKey() then RN.ShowSoon(OW) end
end
ns.OnEvent("PLAYER_ENTERING_WORLD", function(_, reload)
    C_Timer.After(3, function() RW.OnEnter(reload) end)
end)

function RW._reset() lastInst = nil end
end)
