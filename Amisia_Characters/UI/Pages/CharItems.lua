-- Gegenstände (tab Charaktere, key "charitems", F-293, D-219): every item of the own characters (Gear/CharItems.lua)
-- with how many and whose (bags, bank, mail, worn) and the guild bank as last counted. Head: search, one character
-- or all, the place (pictures), quality and gear slot (F-398). An item click opens its menu, Shift links it, Ctrl dresses it up. State: settings.window.chars
-- (who, place, quality, slot; the search is not kept).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C, I = ns.Chars, ns.CharItems
local S = T.CHARS
local GREY = T.GREY

local page
local query = ""
local missing = false   -- items without a name at the last look

local PLACES = { { "all", L["Alle Orte"], S.PLACE_ICONS.all }, { "bags", L["Taschen##Filter"], S.PLACE_ICONS.bags }, { "bank", L["Bank##Filter"], S.PLACE_ICONS.bank },
    { "mail", L["Post##Filter"], S.PLACE_ICONS.mail }, { "ah", L["Auktionshaus##Charaktere"], S.PLACE_ICONS.ah },
    { "worn", L["Getragen"], S.PLACE_ICONS.worn } }
local QUALITIES = { { value = "all", text = L["Alle Qualitäten"] }, { value = "grey", text = L["nur graue"] }, { value = 2, text = L["ab grün"] },
    { value = 3, text = L["ab blau"] }, { value = 4, text = L["ab lila"] } }
-- the gear slots by the names of the planner, both rings and trinkets once
local SLOTS, SLOT_KEYS = { { value = "all", text = L["Alle Plätze##Charaktere"] } }, {}
for _, x in ipairs(ns.Gear.SLOTS) do
    local key = x.key == "MAINHAND" and "WEAPON" or x.key:gsub("%d$", "")
    if not SLOT_KEYS[key] then
        SLOT_KEYS[key] = true
        SLOTS[#SLOTS + 1] = { value = key, text = key == "WEAPON" and L["Waffen##Filter"] or x.name }
    end
end

local function state()
    local st = C.PageState()
    if not I.PLACE_TEXT[st.place or ""] then st.place = nil end
    if type(st.who) ~= "string" then st.who = nil end
    if st.quality ~= "grey" and st.quality ~= 2 and st.quality ~= 3 and st.quality ~= 4 then st.quality = nil end
    if not SLOT_KEYS[st.slot or ""] then st.slot = nil end
    return st
end

local function buildRow(row)
    W.Cells(row, S.ITEM_COLS)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(S.ITEM_ICON, S.ITEM_ICON)
    row.icon:SetPoint("LEFT", 4, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row:RegisterForClicks("LeftButtonUp")
    row:SetScript("OnEnter", function(self)
        if not self.item then return end
        ns.ItemKit.itemTooltip(self, self.item.item)
        -- the owners where the row cut them, unless the item tooltip names them itself (or another addon does, F-327)
        if not I.TipShows(self.item.item) and not I.OtherShows() then
            local g = ns.Theme.CHARS.TIP
            for _, o in ipairs(self.item.owners) do
                GameTooltip:AddDoubleLine(C.NameText(o.row), ("%d (%s)"):format(o.n, I.PlacesText(o)), 1, 1, 1, g[1], g[2], g[3])
            end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        local e = self.item
        if not e or ns.ItemKit.modifiedClick(e.item) then return end
        W.Menu(self, ns.SearchIndex.ItemMenu(e.item))
    end)
end

local function fillRow(row, e)
    row.icon:SetTexture(I.Icon(e.item) or "Interface\\Icons\\INV_Misc_QuestionMark")
    if e.name then
        row.name:SetText(("|c%s%s|r"):format(T.QUALITY_HEX[e.q or 1] or "ffffffff", e.name))
    else
        row.name:SetText(GREY .. L["lädt ..."] .. "|r")
    end
    row.n:SetText(e.n > 0 and tostring(e.n) or (GREY .. "0|r"))
    -- a wider window gives its room to the owners
    row.who:SetWidth(S.ITEM_COLS[3][3] + (T.PAGE_W_NOW or T.PAGE_W) - T.PAGE_W)
    row.who:SetText(I.OwnersText(e, state().place))
end

local function whoValues()
    local out = { { value = "all", text = L["Alle Charaktere"] } }
    for _, r in ipairs(C.All()) do
        if r.e and (r.e.bags or r.e.bank or r.e.mail or r.e.worn) then out[#out + 1] = { value = r.name, text = r.name } end
    end
    return out
end

local function build(parent)
    local f = W.Page(parent)
    page = f
    f:Bands({ "row", "row" })
    f.search = W.SearchBox(f, S.SEARCH_W, function(text)
        query = text or ""
        ns.Refresh()
    end, L["Item suchen"])
    -- the list follows every letter
    f.search:HookScript("OnTextChanged", function(self, user)
        if not user then return end
        query = self:GetText() or ""
        ns.Refresh()
    end)
    W.Tooltip(f.search, L["Item suchen"], L["Ab zwei Zeichen. Groß, klein und Umlaute sind egal."])
    f.who = W.Picker(f, S.PICK_W, function(v)
        state().who = v ~= "all" and v or nil
        ns.Refresh()
    end)
    f.tabs = C.IconTabs(f, PLACES, function(key)
        state().place = key ~= "all" and key or nil
        ns.Refresh()
    end)
    f.places = f.tabs.buttons
    f.quality = W.Picker(f, S.PICK_W, function(v)
        state().quality = v ~= "all" and v or nil
        ns.Refresh()
    end)
    f.slot = W.Picker(f, S.PICK_W, function(v)
        state().slot = v ~= "all" and v or nil
        ns.Refresh()
    end)
    f.quality:SetValues(QUALITIES)
    f.slot:SetValues(SLOTS)
    f.counts = W.Text(f, T.FONT.hint, S.COUNT_W)
    f.counts:SetJustifyH("RIGHT")
    f:Place(1, f.tabs.items, { f.counts })
    f:Place(2, { f.search, f.who, f.quality, f.slot })
    f.head = f:Columns({ { "name", S.ITEM_COLS[1][2], S.ITEM_COLS[1][3], "Item" },
        { "n", S.ITEM_COLS[2][2], S.ITEM_COLS[2][3], L["Anzahl"], justify = "RIGHT" },
        { "who", S.ITEM_COLS[3][2], S.ITEM_COLS[3][3], L["Wer##Charaktere"] } })
    f:Footer({ "hint" })
    f.list = f:List(S.ITEM_ROWS, S.ITEM_H, buildRow, fillRow, { fill = true })
    f.empty = f:Empty()
    return f
end

local function refresh(f)
    local st = state()
    local values, known = whoValues(), false
    for _, v in ipairs(values) do if v.value == st.who then known = true end end
    if st.who and not known then st.who = nil end
    if f.search:GetText() ~= query and not f.search:HasFocus() then
        f.search:SetText(query)
        f.search.lastCommit = query
    end
    f.who:SetValues(values)
    f.who:SetValue(st.who or "all")
    f.quality:SetValue(st.quality or "all")
    f.slot:SetValue(st.slot or "all")
    f.tabs:Choose(st.place or "all")
    local list, unnamed = I.List({ text = query, place = st.place, char = st.who, quality = st.quality, slot = st.slot })
    missing = unnamed > 0
    -- another search or choice starts at its top
    local key = table.concat({ query, st.place or "", st.who or "", st.quality or "", st.slot or "" }, "\0")
    if f.shownKey ~= key then f.list.offset = 0 end
    f.shownKey = key
    f.list:SetItems(list)
    f.counts:SetText(#list == 1 and L["1 Item"] or L["%d verschiedene Items"]:format(#list))
    f.counts:SetShown(#list > 0)
    local r = st.who and C.Find(st.who)
    if #values == 1 then
        f.empty:Set(L["Noch nichts bekannt"], L["Amisia merkt sich Taschen und Ausrüstung jedes Charakters, sobald du ihn spielst, seine Bank und seine Post, sobald du sie öffnest."])
    elseif r and st.place == "bank" and not r.e.bankAt then
        f.empty:Set(L["Bank noch nie geöffnet"], L["Geh mit %s einmal zur Bank, dann steht hier, was darin liegt."]:format(r.name))
    elseif r and st.place == "mail" and not r.e.mailAt then
        f.empty:Set(L["Briefkasten noch nie geöffnet"], L["Geh mit %s einmal zum Briefkasten, dann steht hier, was darin liegt."]:format(r.name))
    else
        f.empty:Set(L["Nichts gefunden"], L["Kein Item passt. Bank und Post kennt Amisia nur, wenn du sie mit dem Charakter einmal geöffnet hast."])
    end
    f.empty:SetShown(#list == 0)
    f.hint:SetText(L["Klick: Menü. Umschalt-Klick: Link in den Chat. Strg-Klick: Anprobe."])
end

ns.RegisterPanel{ key = "charitems", label = L["Gegenstände"], sub = L["Wer von deinen Charakteren welches Item hat: Taschen, Bank, Post und Ausrüstung."],
    icon = "Interface\\Icons\\INV_Misc_Bag_08", order = 81, group = "characters", forever = true, create = build, refresh = refresh }

local function shown() return page ~= nil and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == "charitems" end
ns.Listen("CHARS_CHANGED", W.RefreshWhileShown(shown, 1))
W.RefreshOnItemNames(function() return missing end, shown)

-- Opens the page with a search text and one character (both optional).
function ns.ShowCharItems(text, who)
    query = tostring(text or "")
    local st = state()
    st.who, st.place, st.quality, st.slot = who, nil, nil, nil
    if page and page.search then
        page.search:ClearFocus()
        page.search:SetText(query)
        page.search.lastCommit = query
    end
    ns.ShowPage("charitems")
end
end)
