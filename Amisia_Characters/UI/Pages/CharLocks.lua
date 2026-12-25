-- IDs & Abklingzeiten (tab Charaktere, key "charlocks", F-292, D-219): per raid and instance with an ID one column per
-- own character (free, or locked with bosses and reset), as many as fit, arrows turn on. Below, the profession
-- cooldowns of every own character with what the recipe lacks. Both are the core's data (ns.RaidIDsOwn,
-- ns.ProfCooldowns.Own); nothing is kept here.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C = ns.Chars
local S = T.CHARS
local GREY, RED, GREEN = T.GREY, T.RED, T.GREEN
local NONE = GREY .. "-|r"
local FIRST_X = 6 + S.INST_W
local MAX_COLS = math.floor((T.MAIN.W_MAX - T.MAIN.W + T.PAGE_W - T.SCROLL_ROOM - FIRST_X) / S.COL_W)

local page
local first = 0   -- characters turned past
local shownChars = {}

local function columns()
    return math.max(1, math.min(MAX_COLS, math.floor(((T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM - FIRST_X) / S.COL_W)))
end

-- The characters with a column: those of the highest level and everyone with an ID, the pinned one first, then by level.
local function raiders()
    local out, max, pin = {}, C.MaxLevel(), C.PageState().pin
    for _, r in ipairs(C.All()) do
        if (r.level or 0) >= max or (r.ids and #r.ids > 0) then out[#out + 1] = r end
    end
    table.sort(out, function(a, b)
        if (a.name == pin) ~= (b.name == pin) then return a.name == pin end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return a.name < b.name
    end)
    return out
end

-- The instances: the open raids (Data/DungeonData.lua), then every other one with an ID, by name: { { m, name } }.
local function instances(chars)
    local out, seen, rest = {}, {}, {}
    local today = date("%Y-%m-%d")
    for _, d in ipairs(ns.DUNGEON_FACTS and ns.DUNGEON_FACTS.list or {}) do
        if d.kind == "raid" and d.inst and not seen[d.inst] and (not d.from or d.from <= today) then
            seen[d.inst] = true
            out[#out + 1] = { m = d.inst, name = ns.RaidIDsName(d.inst) }
        end
    end
    for _, r in ipairs(chars) do
        for _, x in ipairs(r.ids or {}) do
            if not seen[x.m] then
                seen[x.m] = true
                rest[#rest + 1] = { m = x.m, name = ns.RaidIDsName(x.m) }
            end
        end
    end
    table.sort(rest, function(a, b) return a.name < b.name end)
    for _, x in ipairs(rest) do out[#out + 1] = x end
    return out
end

-- The ID a row has for instance m (the latest reset), nil when free; false when its IDs are unknown.
local function idOf(r, m)
    if not r.ids then return false end
    local best
    for _, x in ipairs(r.ids) do
        if x.m == m and (not best or x.r > best.r) then best = x end
    end
    return best
end

local function cellTooltip(self)
    local r, inst = shownChars[self.col], self:GetParent().item
    if not r or not inst then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(inst.name, 1, 0.82, 0)
    GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
    local any = false
    for _, x in ipairs(r.ids or {}) do
        if x.m == inst.m then
            any = true
            GameTooltip:AddLine(L["Gesperrt: %d von %d Bossen besiegt, frei ab %s."]:format(x.k, x.t, ns.Cal.When(x.r)), 0.85, 0.85, 0.85, true)
        end
    end
    if not any then
        GameTooltip:AddLine(r.ids and L["Keine ID: frei."] or L["Einmal einloggen, dann kennt Amisia es."], 0.85, 0.85, 0.85, true)
    end
    GameTooltip:Show()
end

local function buildLock(row)
    row.inst = W.Text(row, T.FONT.text, S.INST_W - 8)
    row.inst:SetPoint("LEFT", 6, 0)
    row.cells = {}
    for i = 1, MAX_COLS do
        local c = CreateFrame("Frame", nil, row)
        c:SetSize(S.COL_W - 4, S.LOCK_H - 1)
        c:SetPoint("LEFT", FIRST_X + (i - 1) * S.COL_W, 0)
        c:EnableMouse(true)
        c.col = i
        c.top = W.Text(c, T.FONT.text, S.COL_W - 4)
        c.sub = W.Text(c, T.FONT.hint, S.COL_W - 4)
        c.sub:SetPoint("LEFT", 0, S.LINE2_Y)
        c:SetScript("OnEnter", cellTooltip)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.cells[i] = c
    end
    row:SetScript("OnEnter", function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.item.name, 1, 0.82, 0)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function fillLock(row, inst)
    row.inst:SetText(inst.name)
    local n = columns()
    for i, c in ipairs(row.cells) do
        local r = i <= n and shownChars[i] or nil
        c:SetShown(r ~= nil)
        if r then
            local x = idOf(r, inst.m)
            c.top:ClearAllPoints()
            c.top:SetPoint("LEFT", 0, x and S.LINE1_Y or 0)
            c.top:SetText(x and (RED .. ("%d/%d"):format(x.k, x.t) .. "|r") or x == nil and (GREEN .. L["frei##ID"] .. "|r") or NONE)
            c.sub:SetText(x and ns.Cal.When(x.r) or "")
        end
    end
end

local function cdLines()
    local out = {}
    local PC = ns.ProfCooldowns   -- the module Berufe (F-370)
    if not PC then return out end
    for _, r in ipairs(C.All()) do
        for _, l in ipairs(r.cds) do out[#out + 1] = { row = r, line = l, left = PC.LeftOf(l.at) } end
    end
    -- the ready ones first, then the next
    table.sort(out, function(a, b)
        if a.left ~= b.left then return a.left < b.left end
        if a.row.name ~= b.row.name then return a.row.name < b.row.name end
        return a.line.label < b.line.label
    end)
    return out
end

local function buildCd(row)
    W.Cells(row, S.CD_COLS)
    row:SetScript("OnEnter", function(self)
        local e, PC = self.item, ns.ProfCooldowns
        if not e or not PC then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(e.line.label, 1, 0.82, 0)
        GameTooltip:AddLine(C.NameText(e.row), 1, 1, 1)
        GameTooltip:AddLine(PC.TimeText(e.line.at), 0.85, 0.85, 0.85)
        local miss = PC.MissingText(e.row.name, e.line.spell)
        if miss then GameTooltip:AddLine(miss, 0.88, 0.64, 0.27, true) end
        GameTooltip:AddLine(L["Klick: Einzelheiten des Charakters"], 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self) if self.item then ns.ShowCharacter(self.item.row.name) end end)
end

local function fillCd(row, e)
    row.who:SetText(C.NameText(e.row))
    local PC = ns.ProfCooldowns
    row.what:SetText((PC and PC.LineIcon(e.line.spell) or "") .. e.line.label)
    if not PC then return end
    local miss = PC.MissingText(e.row.name, e.line.spell)
    row.when:SetText(PC.TimeText(e.line.at) .. (miss and (" " .. GREY .. miss .. "|r") or ""))
end

local function turn(by)
    first = first + by
    ns.Refresh()
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    local top = f:Bands({ "row" })
    f.count = W.Text(f, T.FONT.title, 240)
    f.count:SetText(L["Raid-IDs"])
    f.range = W.Text(f, T.FONT.hint, 170)
    f.range:SetJustifyH("RIGHT")
    f.prev = W.ArrowButton(f, "left", T.ARROW_SMALL, function() turn(-columns()) end)
    f.next = W.ArrowButton(f, "right", T.ARROW_SMALL, function() turn(columns()) end)
    W.Tooltip(f.prev, L["Vorherige Charaktere"])
    W.Tooltip(f.next, L["Weitere Charaktere"])
    f:Place(1, { f.count }, { f.range, f.prev, f.next })
    local cols = { { "inst", 6, S.INST_W - 8, L["Instanz"] } }
    for i = 1, MAX_COLS do cols[#cols + 1] = { "c" .. i, FIRST_X + (i - 1) * S.COL_W, S.COL_W - 4, "" } end
    local _, heads = f:Columns(cols, { sort = function(key)
        local r = shownChars[tonumber(key:match("%d+")) or 0]
        if r then ns.ShowCharacter(r.name) end
    end })
    f.heads = heads
    for i = 1, MAX_COLS do
        local b = heads["c" .. i]
        b:SetScript("OnEnter", function(self)
            local r = shownChars[i]
            if not r then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(C.NameText(r), 1, 1, 1)
            GameTooltip:AddLine(L["Klick: Einzelheiten des Charakters"], 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    f.locks = f:List(S.LOCK_ROWS, S.LOCK_H, buildLock, fillLock)
    f.noLocks = W.Text(f, T.FONT.hint, T.PAGE_W - 2 * T.LAYOUT.TEXT_X, true)
    f.noLocks:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X, top - T.LAYOUT.COLHEAD_H - 8)
    f.noLocks:SetText(L["Noch kein Charakter auf der höchsten Stufe und keiner mit einer Instanz-ID. Sobald einer eine ID hat, steht sie hier."])
    f:Footer({ "hint" })
    -- the cooldowns under the five rows of IDs, down to the page's end
    f.cds = W.Page(f, { view = true, top = f.listTop - S.LOCK_ROWS * S.LOCK_H - T.LAYOUT.GAP })
    local v = f.cds
    v:Bands({ "row" })
    v.title = W.Text(v, T.FONT.title, 300)
    v.title:SetText(L["Berufs-Abklingzeiten"])
    v:Place(1, { v.title }, {})
    v:Columns({ { "who", S.CD_COLS[1][2], S.CD_COLS[1][3], L["Charakter"] }, { "what", S.CD_COLS[2][2], S.CD_COLS[2][3], L["Abklingzeit"] },
        { "when", S.CD_COLS[3][2], S.CD_COLS[3][3], L["Bereit##Charaktere"] } })
    -- the footer is the page's: its room stays free
    v.Bottom = function() return f:Bottom() end
    v.list = v:List(S.CD_ROWS, S.CD_H, buildCd, fillCd, { fill = true })
    v.none = W.Text(v, T.FONT.hint, T.PAGE_W - 2 * T.LAYOUT.TEXT_X, true)
    v.none:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X, v.listTop - 8)
    v.none:SetText(ns.HasModule("professions") and L["Keine bekannt. Amisia liest sie beim Login und wenn du dein Berufsfenster öffnest."]
        or L["Die Abklingzeiten brauchen das Modul Berufe (Einstellungen > Module)."])
    W.FollowWidth(f, function() if page:IsVisible() then ns.RefreshSoon() end end)
    return f
end

local function refresh(f)
    local all, n = raiders(), columns()
    -- whole pages: the last one starts where the arrows bring it
    if first >= #all then first = math.max(0, math.floor((#all - 1) / n) * n) end
    first = math.max(0, first)
    shownChars = {}
    for i = 1, n do shownChars[i] = all[first + i] end
    for i = 1, MAX_COLS do
        local b, r = f.heads["c" .. i], shownChars[i]
        b:SetShown(r ~= nil)
        -- crest and realm stand in the tooltip
        if r then b.label:SetText(ns.ClassColored(r.name, r.class)) end
    end
    local list = instances(all)
    local any = #all > 0 and #list > 0
    f.heads.inst:SetShown(any)
    f.locks:SetShown(any)
    f.locks:SetItems(any and list or {})
    f.noLocks:SetShown(not any)
    local more = #all > n
    f.range:SetShown(any and more)
    f.prev:SetShown(any and more)
    f.next:SetShown(any and more)
    f.prev:SetEnabled(first > 0)
    f.next:SetEnabled(first + n < #all)
    f.range:SetText(L["%d bis %d von %d Charakteren"]:format(math.min(first + 1, #all), math.min(first + n, #all), #all))
    local cds = cdLines()
    f.cds.list:SetItems(cds)
    f.cds.none:SetShown(#cds == 0)
    f.hint:SetText(L["IDs und Abklingzeiten liest Amisia, wenn du den Charakter spielst; \"-\" heißt: noch nicht gelesen."])
end

ns.RegisterPanel{ key = "charlocks", label = L["IDs & Abklingzeiten"], sub = L["Welcher Charakter welche Raid-ID hat und wo eine Berufs-Abklingzeit bereit ist."],
    icon = "Interface\\Icons\\INV_Misc_PocketWatch_01", order = 82, group = "characters", forever = true, create = build, refresh = refresh }

ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(function()
    return page ~= nil and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == "charlocks"
end, 1))
end)
