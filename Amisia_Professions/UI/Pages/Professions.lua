-- Professions page: recipes of one profession in the client's recipe-list colours (the own rank decides), filtered by name,
-- known, learnable, source and guild; the chosen recipe in the detail field (reagents, source, Merchant's Favor, orders, guild
-- crafters with a whisper button). The picker also holds "Lager" and "Händlergunst". "Rezepte | Route" (F-137): Gear/ProfRoute.lua.
-- The overview (F-151, D-78) is the view when none is chosen. "Abklingzeiten" (F-232, Gear/ProfCooldowns.lua), "Aufträge" (F-231,
-- Gear/GuildOrders.lua; "Auftrag stellen" opens a small window).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, Pr, T, Cr, Route, Status = ns.W, ns.Prof, ns.Theme, ns.Crafters, ns.ProfRoute, ns.ProfStatus
local P = T.PROFPAGE
local GREY = T.GREY
local GREEN = "|cff40bf40"
local ICON = "Interface\\Icons\\Trade_BlackSmithing"
local QUALITY = T.QUALITY_HEX
local SOURCES = { { value = "all", text = L["Alle Quellen"] }, { value = "T", text = L["Lehrer"] },
    { value = "V", text = L["Händler"] }, { value = "F", text = L["Händlergunst"] }, { value = "D", text = "Drop" },
    { value = "Q", text = "Quest" } }
local KNOWN = { { value = "all", text = L["Alle"] }, { value = "known", text = L["Bekannt"] },
    { value = "unknown", text = L["Unbekannt"] } }
local SHORT = { all = L["Alle"] }
local CAMP, FAVOR, OVERVIEW = "camp", "favor", "overview"
local COOLDOWNS = "cooldowns" -- the tab Abklingzeiten (F-232), a view like FAVOR
local ORDERS = "orders" -- the tab Aufträge (F-231), a view like FAVOR
-- F-345: crates, writs and specialisations, views like ORDERS
local CRATES, WRITS, SPECS = "crates", "writs", "specs"
local MARKS = P.MARK_ICONS
local RECIPES, ROUTE = "recipes", "route" -- settings.professions.mode
local ROW_HINT = L["Klick: Details. Shift-Klick: Link in den Chat."]

local page
local nameMissing = false

local function state()
    local s = AmisiaDB.settings
    s.professions = type(s.professions) == "table" and s.professions or {}
    local t = s.professions
    t.sel = type(t.sel) == "table" and t.sel or {}
    if t.guildFilter ~= "has" and t.guildFilter ~= "none" then t.guildFilter = nil end
    if t.find ~= "mat" then t.find = nil end
    if type(t.matSearch) ~= "string" or t.matSearch == "" then t.matSearch = nil end
    return t
end

local function color(c, text) return ("|c%s%s|r"):format(c, text) end

-- A search asks the heard crafters of its hits whose list is old and who are online for a fresh one, 1 s after entry (Crafters.AskOld, F-035); a newer search replaces it.
local askSeq = 0
local function askSoon()
    askSeq = askSeq + 1
    local mine = askSeq
    C_Timer.After(1, function()
        if mine ~= askSeq or not page or not page:IsShown() or not Cr.AskOld then return end
        local s = state()
        if not s.search or s.search == "" then return end
        local spells = {}
        for _, e in ipairs(page.list and page.list.items or {}) do
            if e.recipe then spells[#spells + 1] = e.recipe.spell end
        end
        Cr.AskOld(spells)
    end)
end

local function itemText(id, fallback)
    local name, q = Pr.ItemInfo(id)
    if not name then nameMissing = true end
    return color(QUALITY[q or 1] or QUALITY[1], name or fallback or ("Item " .. tostring(id)))
end

-- The first open of a session shows the overview whatever view is saved (D-78); a mark, card, picker, command or ns.ShowRecipe choose a view and end it. Memory only.
local atStart = true
local function chosen() atStart = false end
local orderFocus, orderJump = nil, false -- the order a click in the chat asked for (F-381): marked, scrolled to once
local toGuild = false -- /amisia berufe gilde: scroll to the guild's cards once (F-233)

local function view()
    if atStart then return OVERVIEW end
    local v = state().view
    if v == CAMP or v == FAVOR or v == OVERVIEW or v == COOLDOWNS or v == ORDERS then return v end
    if (v == CRATES or v == WRITS) and ns.ProfFavor and ns.ProfFavor.Available() then return v end
    if v == SPECS and ns.ProfFavor and ns.ProfFavor.HasSpecs(tonumber(state().skill)) then return v end
    v = tonumber(v)
    if v and Pr.Key(v) then return v end
    return OVERVIEW
end

local function wearable(id)
    local f = C_Item and C_Item.GetItemInfoInstant
    if type(f) ~= "function" then return false end
    local ok, _, _, _, loc = pcall(f, id)
    loc = ok and ns.Plain(loc) or nil
    return type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_NON_EQUIP"
        and loc ~= "INVTYPE_BAG"
end

local function upgradeMark(item)
    if not item or item <= 0 or not wearable(item) or not ns.UpgradeOf then return nil end
    local ok, u = pcall(ns.UpgradeOf, item)
    if not ok or type(u) ~= "table" then return nil end
    local short = ns.UpgradeShort and ns.UpgradeShort(u)
    if not short then return nil end
    return u.up and (GREEN .. short .. "|r") or (GREY .. short .. "|r"), u
end

-- The member mode (F-182, D-114): the recipes one guild member shares for one profession. Memory only: another view or tab, the chip "Von: Name", "Filter zurücksetzen", ns.ShowProfessions/ShowRecipe and /reload end it.
local member

local function memberKnown(v)
    if not (member and member.skill == v and Cr and Cr.KnownOf) then return nil end
    local set, n, why = Cr.KnownOf(member.name, v)
    return set or {}, n, why
end

local function listOf(v)
    local s = state()
    if v == CAMP then
        local out = {}
        for _, c in ipairs(Pr.Camp()) do out[#out + 1] = { camp = c } end
        return out
    elseif v == FAVOR then
        local fav = Pr.Favor()
        local out, ranks = {}, {}
        for _, p in ipairs(Pr.Own()) do ranks[p.skill] = p.rank end
        for _, e in ipairs(fav and fav.recipes or {}) do
            local r = e.recipe
            local known = Pr.Known(r.spell, r.skill)
            out[#out + 1] = { recipe = r, name = Pr.RecipeName(r), known = known, price = e.price, standing = e.standing,
                color = Pr.Difficulty(r, ranks[r.skill], known) }
        end
        return out
    end
    return Pr.List(v, { search = s.search, known = s.known ~= "all" and s.known or nil, learnable = s.learnable,
        source = s.source ~= "all" and s.source or nil, guild = s.guildFilter, of = (memberKnown(v)) })
end

local function entryText(values, v)
    for _, e in ipairs(values) do if e.value == v then return e.text end end
    return tostring(v)
end

local function activeFilters()
    local s, out = state(), {}
    if s.search and s.search ~= "" then out[#out + 1] = { key = "search", name = L["Suche: %s"]:format(s.search) } end
    if s.known and s.known ~= "all" then out[#out + 1] = { key = "known", name = entryText(KNOWN, s.known) } end
    if s.source and s.source ~= "all" then
        out[#out + 1] = { key = "source", name = L["Quelle: %s"]:format(entryText(SOURCES, s.source)) }
    end
    if s.learnable then out[#out + 1] = { key = "learnable", name = L["Lernbar"] } end
    if s.guildFilter then
        out[#out + 1] = { key = "guildFilter", name = s.guildFilter == "none" and L["Gilde: Kann niemand"] or L["Gilde: Kann jemand"] }
    end
    if member and member.skill == view() then out[#out + 1] = { key = "member", name = L["Von: %s"]:format(member.name) } end
    return out
end

local function recipesText(n)
    return n == 1 and L["1 Rezept"] or L["%d Rezepte"]:format(n)
end

-- Help of an empty list: per filter that is on and whose removal alone brings recipes back, how many; else how many without all of them. Second value: a filter is on.
local function emptyHelp(v)
    local filters = activeFilters()
    if #filters == 0 then return L["Keine Rezepte zu diesen Filtern."], false end
    local s = state()
    local function take(key)
        local keep
        if key == "member" then keep, member = member, nil else keep, s[key] = s[key], nil end
        return keep
    end
    local function put(key, val)
        if key == "member" then member = val else s[key] = val end
    end
    local parts = {}
    for _, flt in ipairs(filters) do
        local keep = take(flt.key)
        local n = #listOf(v)
        put(flt.key, keep)
        if n > 0 then parts[#parts + 1] = L["Ohne \"%s\": %s"]:format(flt.name, recipesText(n)) end
    end
    if #parts == 0 then
        local keep = {}
        for _, flt in ipairs(filters) do keep[flt.key] = take(flt.key) end
        local n = #listOf(v)
        for k, val in pairs(keep) do put(k, val) end
        parts[1] = L["Erst ohne alle Filter: %s"]:format(recipesText(n))
    end
    return L["Keine Rezepte zu diesen Filtern."] .. "\n" .. table.concat(parts, "\n"), true
end

local function guildCount(v)
    local has = ns.Crafters and ns.Crafters.Has
    if not has then return 0 end
    local n = 0
    for _, r in ipairs(Pr.Recipes(v)) do
        if has(r.spell) then n = n + 1 end
    end
    return n
end

local function resetFilters()
    local s = state()
    s.known, s.source, s.learnable, s.guildFilter, s.search = nil, nil, nil, nil, nil
    member = nil
    if page and page.search then
        page.search:SetText("")
        page.search:ClearFocus()
    end
    ns.Refresh()
end

local function campName(c)
    local name = Pr.ItemInfo(c.item)
    if not name then
        nameMissing = true
        name = Pr.SpellName(c.recipe) or ("Item " .. c.item)
    end
    return name
end

local function rgb(hex)
    local r, g, b = tostring(hex):match("^%x%x(%x%x)(%x%x)(%x%x)$")
    if not r then return 1, 1, 1 end
    return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

local function entryIcon(item, spell)
    local icon = item and item > 0 and C_Item and C_Item.GetItemIconByID and ns.Plain(C_Item.GetItemIconByID(item)) or nil
    if not icon and spell and spell > 0 then
        local f = (C_Spell and C_Spell.GetSpellTexture) or _G.GetSpellTexture
        if type(f) == "function" then
            local ok, tex = pcall(f, spell)
            icon = ok and ns.Plain(tex) or nil
        end
    end
    return icon or Pr.ICON_UNKNOWN
end

-- An icon in Amisia's rounded ring (D-81) in its item's quality colour (gold when gold is given).
local function roundFrame(parent, size, x)
    local fr = CreateFrame("Frame", nil, parent)
    fr:SetSize(size, size)
    fr:SetPoint("LEFT", x, 0)
    fr.icon = fr:CreateTexture(nil, "ARTWORK")
    fr.icon:SetAllPoints()
    if ns.GoalsKit and T.PLANNER and T.PLANNER.DOLL then ns.GoalsKit.roundIcon(fr, T.PLANNER.DOLL, fr.icon) end
    return fr
end

local function ringColor(fr, item)
    if not fr.ring then return end
    local q
    if item and item > 0 then
        q = select(2, Pr.ItemInfo(item))
        -- not cached yet: GET_ITEM_INFO_RECEIVED draws the ring again
        if not q then nameMissing = true end
    end
    local c = T.QUALITY_RGB[q or 1] or T.QUALITY_RGB[1]
    fr.ringColor = { c[1], c[2], c[3], 1 }
    fr.ring:SetVertexColor(c[1], c[2], c[3], 1)
end

local TAGS = { { "T", L["Lehrer"] }, { "F", L["Gunst"] }, { "V", L["Händler"] }, { "Q", "Quest" }, { "D", "Drop" } }
local function sourceTag(r)
    local kinds = Pr.SourceKinds(r) or {}
    for _, t in ipairs(TAGS) do
        if kinds[t[1]] then return t[2] end
    end
    return ""
end

local function guildKnows(spell)
    if not (Cr.Has and Cr.Has(spell)) then return false end
    for _, c in ipairs(Cr.ForSpell(spell)) do
        if not c.own then return true end
    end
    return false
end

local function inGuild() return type(IsInGuild) == "function" and ns.Plain(IsInGuild()) == true end

-- Second line of an "Aus Material" row (F-233): profession and guild crafters; of a wish: nobody yet or who can now.
local function subLine(e)
    if e.mats then
        local makers = Cr.ForSpell(e.recipe.spell)
        local who = #makers > 0 and Cr.Text(makers, 3, true) or L["niemand"]
        return GREY .. Pr.Name(e.recipe.skill) .. " · |r" .. GREY .. L["Gilde: %s"]:format(who) .. "|r"
    elseif e.wish then
        if e.wish.hit then return GREEN .. L["kann jetzt: %s"]:format(e.wish.hit) .. "|r" end
        return GREY .. L["noch niemand"] .. "|r"
    end
    return nil
end

local function placeName(r, sub)
    r.name:ClearAllPoints()
    if sub then
        r.name:SetPoint("TOPLEFT", P.ROW_TEXT_X, P.ROW_LINE1_Y)
        r.sub:SetText(sub)
        r.sub:Show()
    else
        r.name:SetPoint("LEFT", P.ROW_TEXT_X, 0)
        r.sub:Hide()
    end
end

local function fillRow(r, e)
    r.sel:SetShown(page and page.selected == e)
    if e.head then
        placeName(r, nil)
        r.name:SetText(color("ffffd100", e.head))
        r.mark:SetText("")
        r.rank:SetText("")
        r.dotMe:Hide()
        r.dotGuild:Hide()
        r.iconFrame:Hide()
        r.bar:SetColorTexture(0, 0, 0, 0)
        return
    end
    r.iconFrame:Show()
    placeName(r, subLine(e))
    local item, spell, col
    if e.camp then
        local c = e.camp
        local rank = c.skill > 0 and Pr.Rank(c.skill) or nil
        col = (rank and rank >= c.rank) and Pr.COLORS.green or (rank and Pr.COLORS.red) or Pr.COLORS.none
        r.name:SetText(color(col, campName(c)))
        r.mark:SetText(c.slots > 0 and (GREY .. L["%d Pl."]:format(c.slots) .. "|r") or "")
        r.rank:SetText(c.skill > 0 and (GREY .. c.rank .. "|r") or "")
        item, spell = c.item, c.recipe
        r.dotMe:Hide()
        r.dotGuild:Hide()
    else
        local rec = e.recipe
        col = Pr.COLORS[e.color] or Pr.COLORS.none
        local name = e.name
        if e.known == true then
            local now = Route.Craftable(rec.spell)
            if now and now > 0 then
                name = name .. " " .. GREEN .. ("(%d)"):format(now) .. "|r"
            else
                name = name .. " " .. GREY .. L["(bekannt)"] .. "|r"
            end
        end
        r.name:SetText(color(col, name))
        if e.mats then
            r.mark:SetText(GREY .. ("%dx"):format(e.mats[1][2]) .. "|r")
        else
            local later = e.known ~= true and Status.Later(rec)
            r.mark:SetText(not later and upgradeMark(rec.item)
                or (GREY .. (later == 1 and L["später"] or later and L["unbestätigt"] or sourceTag(rec)) .. "|r"))
        end
        if e.price then
            r.rank:SetText(GREY .. e.price .. "|r")
        else
            r.rank:SetText(GREY .. Pr.EarliestRank(rec) .. "|r")
        end
        item, spell = rec.item, rec.spell
        r.dotMe:SetShown(e.known == true)
        r.dotGuild:SetShown(guildKnows(rec.spell))
    end
    r.iconFrame.icon:SetTexture(entryIcon(item, spell))
    ringColor(r.iconFrame, item)
    r.bar:SetColorTexture(rgb(col))
end

local function buildRow(r)
    local e = P.ROW_EDGE
    r.edges = W.Border(r, e[1], e[2], e[3], e[4])
    r.sel = CreateFrame("Frame", nil, r)
    r.sel:SetAllPoints()
    W.Border(r.sel, W.GOLD[1], W.GOLD[2], W.GOLD[3], 1)
    W.Flat(r.sel, W.GOLD[1], W.GOLD[2], W.GOLD[3], 0.08, "BORDER")
    r.sel:Hide()
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetPoint("TOPLEFT", 1, -1)
    r.bar:SetPoint("BOTTOMLEFT", 1, 1)
    r.bar:SetWidth(P.ROW_BAR_W)
    r.iconFrame = roundFrame(r, P.ROW_ICON, P.ROW_ICON_X)
    r.name = W.Text(r, T.FONT.text, P.LIST_W - P.ROW_TEXT_X - P.ROW_MARK_R - P.ROW_MARK_W - 4)
    r.name:SetPoint("LEFT", P.ROW_TEXT_X, 0)
    r.sub = W.Text(r, T.FONT.hint, P.LIST_W - P.ROW_TEXT_X - P.ROW_MARK_R - P.ROW_MARK_W - 4)
    r.sub:SetPoint("TOPLEFT", P.ROW_TEXT_X, P.ROW_LINE2_Y)
    r.sub:Hide()
    r.mark = W.Text(r, T.FONT.hint, P.ROW_MARK_W)
    r.mark:SetJustifyH("RIGHT")
    r.mark:SetPoint("RIGHT", -P.ROW_MARK_R, 0)
    r.dotMe = r:CreateTexture(nil, "ARTWORK")
    r.dotMe:SetSize(P.DOT, P.DOT)
    r.dotMe:SetTexture(P.DOT_ME)
    r.dotMe:SetPoint("RIGHT", -P.DOT_ME_R, 0)
    r.dotGuild = r:CreateTexture(nil, "ARTWORK")
    r.dotGuild:SetSize(P.DOT, P.DOT)
    r.dotGuild:SetTexture(P.DOT_GUILD)
    r.dotGuild:SetPoint("RIGHT", -P.DOT_GUILD_R, 0)
    r.rank = W.Text(r, T.FONT.text, P.ROW_RANK_W)
    r.rank:SetJustifyH("RIGHT")
    r.rank:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
end

-- what a craft gives at one's rank, in words (the client's colours say the same)
local GAIN_WORDS = { orange = L["sicher ein Skillpunkt"], yellow = L["oft ein Skillpunkt"], green = L["selten ein Skillpunkt"],
    grey = L["kein Skillpunkt mehr"] }
local function detailsText(r)
    local lines = {}
    -- the learn rank: the game's own, an estimate with "?" (F-155), "(vom Lehrer)" when a trainer said it
    local early, taught = Pr.EarliestRank(r), Pr.LearnRank(r)
    local learn = tostring(early) .. (Pr.LearnExact(r) and "" or "?")
    lines[#lines + 1] = L["Lernbar ab Rang %s"]:format(learn)
        .. (Pr.LearnFromTrainer(r) and (GREY .. " " .. (early < taught and L["(beim Lehrer ab %d)"]:format(taught) or L["(vom Lehrer)"]) .. "|r") or "")
    local rank = Pr.Rank(r.skill)
    local known = Pr.Known(r.spell, r.skill)
    -- how long it gives skill points: sure to yellow, seldom from green on, none from grey on
    if r.grey > 0 then
        local d = rank and Pr.Difficulty(r, rank, known)
        lines[#lines + 1] = L["Skillpunkte: %s, %s, %s"]:format(color(Pr.COLORS.orange, L["sicher bis %d"]:format(r.yellow)),
            color(Pr.COLORS.yellow, L["oft bis %d"]:format(r.green)), color(Pr.COLORS.green, L["selten bis %d"]:format(r.grey)))
        if d and GAIN_WORDS[d] then
            lines[#lines + 1] = L["Mit deinem Rang %d: %s"]:format(rank, color(Pr.COLORS[d], GAIN_WORDS[d]))
        end
    end
    -- what the own character still needs for it (F-367), first of all
    if known == true then
        table.insert(lines, 1, GREEN .. L["Bekannt"] .. "|r")
    else
        local text, tone = Status.Text(r)
        -- whether one knows it is open: only what is missing for sure
        if known == false or tone ~= "green" then table.insert(lines, 1, color(Pr.COLORS[tone], text)) end
        if known == nil and rank then lines[#lines + 1] = GREY .. L["Ob bekannt: Berufsfenster einmal öffnen."] .. "|r" end
    end
    local station = Route.Station(r.spell)
    if station then lines[#lines + 1] = T.ORANGE .. L["Braucht eine Station: %s"]:format(station) .. "|r" end
    if r.count > 1 then lines[#lines + 1] = L["Stellt %d Stück her."]:format(r.count) end
    lines[#lines + 1] = L["Gelernt bei:"]
    local src = Pr.Sources(r)
    for _, s in ipairs(src) do lines[#lines + 1] = "  " .. s.text end
    for _, itemId in ipairs(r.items) do
        local ri = Pr.RecipeItem(itemId)
        if ri then
            local need = {}
            if ri.rank > 0 then need[#need + 1] = L["Rang %d"]:format(ri.rank) end
            if ri.faction > 0 then need[#need + 1] = L["Ruf %s: %s"]:format(select(2, Status.Standing(ri.faction)), Pr.STANDING[ri.standing] or "?") end
            lines[#lines + 1] = L["  Rezept: %s%s"]:format(itemText(itemId), #need > 0 and (GREY .. " (" .. table.concat(need, ", ") .. ")|r") or "")
        end
    end
    if Pr.HasWrit(r) then lines[#lines + 1] = L["Handwerksauftrag für dieses Item möglich (Händlergunst)."] end
    return table.concat(lines, "\n"), src
end

local function entryRecipe(e)
    if not e then return nil end
    if e.recipe then return e.recipe end
    local c = e.camp
    return c and c.recipe > 0 and Pr.Recipe(c.recipe) or nil
end

local function campText(c)
    local lines = {}
    if c.skill > 0 then
        local rank = Pr.Rank(c.skill)
        lines[#lines + 1] = L["%s · ab Rang %d%s"]:format(Pr.Name(c.skill), c.rank, rank and L[" (dein Rang %d)"]:format(rank) or "")
    end
    if c.slots > 0 then lines[#lines + 1] = L["Lagerfeuer mit %d Plätzen für weitere Lagerobjekte."]:format(c.slots) end
    if c.over > 0 then
        local other
        for _, o in ipairs(Pr.Camp()) do if o.item == c.over then other = o end end
        lines[#lines + 1] = L["Ersetzt %s und behält dessen Wirkung."]:format(other and campName(other) or ("Item " .. c.over))
    end
    local desc, loading = Pr.SpellDescription(c.use)
    -- the text comes when the client has loaded the spell (PROF_SPELL_LOADED redraws the page)
    lines[#lines + 1] = desc or (GREY .. (loading and L["Beschreibung lädt ..."] or L["Keine Beschreibung vom Client."]) .. "|r")
    return table.concat(lines, "\n")
end

local function guildText(spell, offline)
    local makers = Cr.ForSpell(spell)
    if #makers == 0 then return GREY .. L["Hergestellt von: niemand aus der Gilde bekannt"] .. "|r", false end
    local shown, hidden = {}, 0
    for _, c in ipairs(makers) do
        if c.online or c.own or offline then shown[#shown + 1] = c else hidden = hidden + 1 end
    end
    local text = #shown > 0 and Cr.Text(shown, 12, true) or (GREY .. L["Gerade niemand online."] .. "|r")
    if hidden > 0 then text = text .. "\n" .. GREY .. L["%d offline"]:format(hidden) .. "|r" end
    -- the crafters passed on by another member (F-240)
    local viaN = 0
    for _, c in ipairs(shown) do
        local via = Cr.ViaText and Cr.ViaText(c)
        if via then
            viaN = viaN + 1
            if viaN <= 3 then text = text .. "\n" .. GREY .. ("%s: %s"):format(c.name, via) .. "|r" end
        end
    end
    if viaN > 3 then text = text .. "\n" .. GREY .. L["%d weitere weitergegeben"]:format(viaN - 3) .. "|r" end
    local asking = {}
    for _, c in ipairs(makers) do
        if Cr.Asking and Cr.Asking(c.name) then asking[#asking + 1] = c.name end
    end
    if #asking > 0 then text = text .. "\n" .. GREY .. L["fragt nach neuer Liste: %s"]:format(table.concat(asking, ", ")) .. "|r" end
    return text, true
end

local function rdWidth()
    return (T.PAGE_W_NOW or T.PAGE_W) - P.DETAIL_X - 2 * P.RD_PAD - (T.SCROLL_ROOM - T.SCROLLBAR_GAP)
end

local function newBox(parent, title)
    local b = CreateFrame("Frame", nil, parent)
    local bg = P.RD_BOX_BG
    b.ground = W.Flat(b, bg[1], bg[2], bg[3], bg[4])
    local e = P.ROW_EDGE
    W.Border(b, e[1], e[2], e[3], e[4])
    b.head = W.Text(b, T.FONT.head)
    b.head:SetPoint("TOPLEFT", P.RD_BOX_PAD, -P.RD_BOX_PAD)
    b.head:SetPoint("RIGHT", -P.RD_BOX_PAD, 0)
    b.head:SetText(title)
    return b
end

local function itemName(id)
    local name = Pr.ItemInfo(id)
    if not name then nameMissing = true end
    return name or ("Item " .. tostring(id))
end

-- "have / need": green enough in bags and bank, orange with alts, red (F-159).
local function haveText(have, twinks, need)
    local c = have >= need and GREEN or (have + twinks >= need and T.ORANGE) or T.RED
    local own = tostring(have)
    if twinks > 0 and have < need then own = own .. "+" .. twinks end
    return c .. ("%s / %d"):format(own, need) .. "|r"
end

local function addHolders(item)
    local list = Route.TwinksBy(item)
    if #list == 0 then return end
    GameTooltip:AddLine(L["Bei deinen Twinks:"], 1, 0.82, 0)
    for i, c in ipairs(list) do
        if i > 6 then
            GameTooltip:AddLine(L["... und %d weitere"]:format(#list - 6), 0.6, 0.6, 0.6)
            break
        end
        local name = c.name
        GameTooltip:AddDoubleLine(name, c.bank > 0 and L["%d (Bank %d)"]:format(c.n, c.bank) or tostring(c.n), 1, 1, 1, 1, 1, 1)
    end
end

-- Menu "Woher?" of a reagent (F-160): vendors, recipes, gathering zones, mobs; a click sets the waypoint, opens the map or the recipe.
local function whereMenu(owner, item)
    if not item then return end
    if GameTooltip then GameTooltip:Hide() end
    local entries = { { L["Woher kommt %s?"]:format(itemName(item)), nil, head = true } }
    for _, src in ipairs(Route.ReagentSources(item)) do
        local fn
        -- the map is the module Dungeons & Raids' (F-228): without it no waypoint, no map
        if src.point and ns.MapSetPoint then
            fn = function()
                local ok, why = ns.MapSetPoint(src.point, src.name or itemName(item), nil, item)
                if not ok and why then ns.msg(why) end
            end
        elseif src.map and ns.MapShowOnWorldMap then
            fn = function() ns.MapShowOnWorldMap({ map = src.map }) end
        elseif src.recipe then
            fn = function() if ns.ShowRecipe then ns.ShowRecipe(src.recipe.skill, src.recipe.spell) end end
        end
        entries[#entries + 1] = { src.text, fn, tip = fn and src.tip or nil }
    end
    W.Menu(owner, entries, { width = P.WHERE_W })
end

ns.ProfWhereMenu = whereMenu   -- the levelling window's materials too (F-376)

local function reagentRow(box, i)
    local row = box.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, box)
    row:SetHeight(P.RD_REAG_H)
    row:RegisterForClicks("LeftButtonUp")
    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
    row.hl:SetAllPoints()
    row.hl:SetColorTexture(1, 1, 1, P.CARD_HOVER)
    row:SetScript("OnClick", function(self) whereMenu(self, self.item) end)
    row:SetScript("OnEnter", function(self)
        if not (self.item and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.item) else GameTooltip:SetText(itemName(self.item)) end
        addHolders(self.item)
        GameTooltip:AddLine(L["Klick: woher es kommt (Händler, Sammeln, Drop, Rezept)."], 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(P.RD_REAG_ICON, P.RD_REAG_ICON)
    row.icon:SetPoint("LEFT", 0, 0)
    row.have = W.Text(row, T.FONT.text, P.RD_HAVE_W)
    row.have:SetJustifyH("RIGHT")
    row.have:SetPoint("RIGHT", 0, 0)
    row.name = W.Text(row, T.FONT.text)
    row.name:SetPoint("LEFT", P.RD_REAG_ICON + 4, 0)
    row.name:SetPoint("RIGHT", row.have, "LEFT", -4, 0)
    box.rows[i] = row
    return row
end

-- Places the boxes one under the other at the width the window gives.
local function textHeight(fs)
    local _, breaks = (fs:GetText() or ""):gsub("\n", "")
    return math.max(math.ceil(fs:GetStringHeight() or 0), (breaks + 1) * P.RD_LINE_H)
end

local function layoutRecipe(rd)
    local w = rdWidth()
    rd.child:SetWidth(w)
    local inner = w - 2 * P.RD_BOX_PAD
    local y = 0
    local function place(box, h)
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT", rd.child, "TOPLEFT", 0, y)
        box:SetWidth(w)
        box:SetHeight(h)
        y = y - h - P.RD_BOX_GAP
    end
    rd.info:SetWidth(inner)
    local infoH = textHeight(rd.info)
    local ctrl = (rd.count:IsShown() or rd.go:IsShown()) and (4 + P.RD_CTRL_H) or 0
    place(rd.details, P.RD_BOX_PAD + P.RD_HEAD_H + infoH + ctrl + P.RD_BOX_PAD)
    if rd.reag:IsShown() then
        local n = 0
        for _, row in ipairs(rd.reag.rows) do if row:IsShown() then n = n + 1 end end
        rd.reag.note:SetWidth(inner)
        local noteH = rd.reag.note:IsShown() and textHeight(rd.reag.note) or 0
        for i, row in ipairs(rd.reag.rows) do
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", rd.reag, "TOPLEFT", P.RD_BOX_PAD, -(P.RD_BOX_PAD + P.RD_HEAD_H + (i - 1) * P.RD_REAG_H))
            row:SetWidth(inner)
        end
        place(rd.reag, P.RD_BOX_PAD + P.RD_HEAD_H + n * P.RD_REAG_H + noteH + P.RD_BOX_PAD)
    end
    if rd.guild:IsShown() then
        rd.who:SetWidth(inner)
        local whoH = textHeight(rd.who)
        place(rd.guild, P.RD_BOX_PAD + P.RD_HEAD_H + P.RD_CTRL_H + whoH + 4 + P.RD_CTRL_H + P.RD_BOX_PAD)
    end
    rd.child:SetHeight(math.max(1, -y))
end

local function showRecipe(f, e)
    local rd = f.rd
    rd.entry = e
    local r = entryRecipe(e)
    local camp = e and e.camp
    if not r and not camp then
        rd.iconFrame.icon:SetTexture(Pr.ICON_UNKNOWN)
        rd.title:SetText("")
        rd.sub:SetText(GREY .. L["Ein Rezept wählen."] .. "|r")
        rd.scroll:Hide()
        rd.star:Hide()
        rd.bell:Hide()
        return
    end
    rd.scroll:Show()
    rd.star:SetShown(r ~= nil)
    local item = camp and camp.item or r.item
    rd.iconFrame.icon:SetTexture(entryIcon(item, r and r.spell))
    ringColor(rd.iconFrame, item)
    if camp then
        rd.title:SetText(itemText(item, campName(camp)))
    else
        rd.title:SetText(r.item > 0 and itemText(r.item, e.name) or color(Pr.COLORS.none, e.name))
    end
    if r then rd.star.icon:SetAlpha(Pr.IsFav(r.spell) and 1 or P.STAR_OFF) end
    local bell = r ~= nil and (Pr.IsWatched(r.spell) or (inGuild() and not Cr.Has(r.spell) and not Pr.OwnKnows(r.spell)))
    rd.bell:SetShown(bell)
    if bell then rd.bell.icon:SetAlpha(Pr.IsWatched(r.spell) and 1 or P.STAR_OFF) end
    rd.title:SetPoint("RIGHT", bell and rd.bell or rd.star, "LEFT", -4, 0)
    local parts = {}
    local mark = upgradeMark(item)
    if mark then parts[#parts + 1] = L["Upgrade: %s"]:format(mark) end
    if camp then parts[#parts + 1] = L["Lager"] end
    if r then parts[#parts + 1] = Pr.Name(r.skill) end
    if r and guildKnows(r.spell) then parts[#parts + 1] = GREEN .. L["In der Gilde bekannt"] .. "|r" end
    rd.sub:SetText(table.concat(parts, " · "))
    local text, src = "", {}
    if r then text, src = detailsText(r) end
    if camp then text = campText(camp) .. (r and ("\n\n" .. text) or "") end
    rd.info:SetText(text)
    rd.point = nil
    for _, s in ipairs(src or {}) do
        if s.point then
            rd.point, rd.pointLabel = s.point, s.text
            break
        end
    end
    rd.go:SetShown(rd.point ~= nil)
    rd.count:SetShown(r ~= nil)
    rd.add:SetShown(r ~= nil)
    rd.reag:SetShown(r ~= nil)
    rd.guild:SetShown(r ~= nil)
    if not r then
        layoutRecipe(rd)
        return
    end
    local list = Pr.Reagents(r.spell)
    for i, g in ipairs(list or {}) do
        local row = reagentRow(rd.reag, i)
        row.item = g[1]
        row.icon:SetTexture(entryIcon(g[1]))
        row.name:SetText(itemText(g[1]))
        row.have:SetText(haveText(Route.Have(g[1]), Route.Twinks(g[1]), g[2]))
        row:Show()
    end
    local head = L["Reagenzien"]
    if Pr.Known(r.spell, r.skill) == true then
        local now, bank = Route.Craftable(r.spell)
        if now then
            head = head .. " " .. GREY .. L["· herstellbar: %d"]:format(now)
                .. (bank > now and (" " .. L["(%d mit Bank)"]:format(bank)) or "") .. "|r"
        end
    end
    rd.reag.head:SetText(head)
    for i = #(list or {}) + 1, #rd.reag.rows do rd.reag.rows[i]:Hide() end
    rd.reag.note:SetShown(list == nil or #list == 0)
    rd.reag.note:SetText(GREY .. (list and L["Keine Reagenzien."] or L["Reagenzien: noch unbekannt (Client antwortet nicht)"]) .. "|r")
    local offline = state().offline and true or false
    rd.offline:SetChecked(offline)
    local who, any = guildText(r.spell, offline)
    -- F-242: who of the guild holds the recipe's bind-on-pickup reagents
    for _, b in ipairs(ns.ProfBound and ns.ProfBound.ForReagents(list) or {}) do
        who = who .. "\n" .. L["Gebunden in der Gilde, %s: %s"]:format(itemName(b.item), b.text)
        any = true
    end
    rd.who:SetText(who)
    rd.guild.ground:SetColorTexture(unpack(any and P.RD_GUILD_BG or P.RD_BOX_BG))
    rd.askWho = Cr.AskWhom(r.spell)
    rd.ask:SetShown(rd.askWho ~= nil)
    rd.order:SetShown(ns.GuildOrders ~= nil and inGuild() and ns.Get("orders.on") ~= false)
    rd.order:ClearAllPoints()
    if rd.askWho then
        rd.order:SetPoint("LEFT", rd.ask, "RIGHT", P.ORDER_BTN_GAP, 0)
    else
        rd.order:SetPoint("BOTTOMLEFT", P.RD_BOX_PAD - T.TAB_PAD, P.RD_BOX_PAD)
    end
    layoutRecipe(rd)
end

-- "Auftrag stellen" (F-231): small window for a guild order: count 1-20, who brings the material, a note of 60 bytes, guild chat line (orders.announce).
local orderDlg
local function orderDialog()
    if orderDlg then return orderDlg end
    local GO, D = ns.GuildOrders, T.ORDERDLG
    local d = W.Window("AmisiaOrderDialog", D.W, D.H, { title = L["Gildenauftrag"], strata = "FULLSCREEN_DIALOG" })
    d:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
    d.what = W.Text(d, T.FONT.body, D.W - 2 * T.WINDOW_PAD)
    d.what:SetPoint("TOPLEFT", T.WINDOW_PAD, -D.TITLE_Y)
    -- the rows; with several recipes (F-373) their list stands in place of the count and the rows below move down by extra
    local rows = {}
    local function put(i, frame, x, dy) rows[#rows + 1] = { i, frame, x, dy or 0 } end
    local function label(i, text)
        local fs = W.Text(d, T.FONT.text, D.LABEL_W)
        put(i, fs, T.WINDOW_PAD, -3)
        fs:SetText(text)
        return fs
    end
    function d:Layout(extra)
        for _, r in ipairs(rows) do
            r[2]:ClearAllPoints()
            r[2]:SetPoint("TOPLEFT", r[3], -(D.ROW1_Y + (r[1] - 1) * D.ROW_GAP + (r[1] > 1 and extra or 0)) + r[4])
        end
        self:SetHeight(D.H + extra)
    end
    d.countLabel = label(1, L["Anzahl"])
    d.list = W.Text(d, T.FONT.text, D.W - 2 * T.WINDOW_PAD, true)
    d.list:SetJustifyV("TOP")
    put(1, d.list, T.WINDOW_PAD)
    d.count = W.NumberStepper(d, D.COUNT_W)
    d.count:Configure(1, GO.LIM.nMax, 1)
    d.count:SetValue(1)
    put(1, d.count, T.WINDOW_PAD + D.LABEL_W)
    label(2, L["Material"])
    d.mats = W.Choice(d, D.MATS_W)
    local values = {}
    for _, k in ipairs(GO.MATS) do values[#values + 1] = { k, GO.MAT_NAMES[k] } end
    d.mats:SetValues(values)
    d.mats:SetValue("B")
    put(2, d.mats, T.WINDOW_PAD + D.LABEL_W)
    d.noteLabel = label(3, L["Notiz"])
    d.note = W.LineEdit(d, D.NOTE_W, function() end)
    d.note:SetMaxLetters(GO.LIM.noteBytes)
    put(3, d.note, T.WINDOW_PAD + D.LABEL_W)
    W.Tooltip(d.note, L["Notiz"], L["Höchstens 60 Zeichen, z. B. \"zahle 5g\" oder \"Stoff hab ich\"."])
    d.announce = W.Toggle(d)
    put(4, d.announce, T.WINDOW_PAD)
    d.announceLabel = W.Text(d, T.FONT.text)
    d.announceLabel:SetPoint("LEFT", d.announce, "RIGHT", 4, 0)
    d.announceLabel:SetText(L["Im Gildenchat ankündigen"])
    W.Tooltip(d.announce, L["Im Gildenchat ankündigen"], L["Eine Zeile \"Suche Hersteller\" im Gildenchat für Mitglieder ohne Amisia."])
    d.hint = W.Text(d, T.FONT.hint, D.W - 2 * T.WINDOW_PAD, true)
    put(5, d.hint, T.WINDOW_PAD)
    d:Layout(0)
    d.ok = W.Button(d, L["Auftrag stellen"], D.BUTTON_W, function()
        if d.batch then
            local n, no = GO.CreateAll(d.batch, d.mats.current, d.note:GetText(), d.announce:GetChecked() and true or false)
            if n == 0 then
                d.hint:SetText(T.RED .. (no or "") .. "|r")
                return
            end
            d:Hide()
            ns.msg((n == 1 and L["1 Gildenauftrag gestellt."] or L["%d Gildenaufträge gestellt."]:format(n)) .. " " .. L["Sie stehen unter Berufe > Aufträge."]
                .. (no and (" " .. no) or ""))
            ns.Refresh()
            return
        end
        local id, why = GO.Create(d.spell, d.count.current, d.mats.current, d.note:GetText(), d.announce:GetChecked() and true or false)
        if not id then
            d.hint:SetText(T.RED .. (why or "") .. "|r")
            return
        end
        d:Hide()
        local e = GO._store(false).own[id]
        ns.msg(L["Gildenauftrag gestellt: %s. Er steht unter Berufe > Aufträge."]:format(GO.What(e)))
        ns.Refresh()
    end)
    d.cancel = W.Button(d, L["Abbrechen"], D.BUTTON_W, function() d:Hide() end)
    W.FitChip(d.ok, D.BUTTON_W)
    W.FitChip(d.cancel, D.BUTTON_W)
    W.Row(d, { d.ok, d.cancel }, T.LAYOUT.ITEM_GAP, T.WINDOW_PAD, D.BOTTOM, { point = "BOTTOMRIGHT", right = true })
    orderDlg = d
    return d
end

-- The window's fields as each opening finds them; extra: how far the rows below the first move down.
local function openOrder(d, extra)
    d.mats:SetValue("B")
    d.note:SetText("")
    d.announce:SetChecked(ns.Get("orders.announce") and true or false)
    d.hint:SetText(GREY .. L["Wer das Rezept kann, sieht den Auftrag und nimmt ihn an. Übergeben wird im Spiel."] .. "|r")
    d.count:SetShown(d.batch == nil)
    d.countLabel:SetShown(d.batch == nil)
    d.list:SetShown(d.batch ~= nil)
    d:Layout(extra)
end

function ns.ShowOrderDialog(spell, name)
    local r = Pr.Recipe(tonumber(spell))
    if not r or not ns.GuildOrders then return nil end
    local d = orderDialog()
    d.spell, d.batch = r.spell, nil
    openOrder(d, 0)
    d.what:SetText(r.item > 0 and itemText(r.item, name) or (name or Pr.RecipeName(r)))
    d.count:SetValue(1)
    d:Show()
    return d
end

-- F-373: one order for each recipe the crafting list asks of others (GO.Wanted), as many as places are free.
function ns.ShowOrderListDialog()
    local GO = ns.GuildOrders
    if not GO then return nil end
    local all, list, lines = GO.Wanted(), {}, {}
    local free = GO.LIM.ownMax - GO.OpenCount()
    for i, e in ipairs(all) do
        if i > free then break end
        list[i] = e
        lines[i] = ("%dx %s"):format(e.n, e.recipe.item > 0 and itemText(e.recipe.item, Pr.RecipeName(e.recipe)) or Pr.RecipeName(e.recipe))
    end
    if #all == 0 then return nil end
    if free <= 0 then
        ns.msg(L["Du hast schon %d offene Gildenaufträge; schließe erst einen."]:format(GO.LIM.ownMax))
        return nil
    end
    local d = orderDialog()
    d.spell, d.batch = nil, list
    openOrder(d, #lines * T.LAYOUT.LINE_H - T.ORDERDLG.ROW_GAP + T.LAYOUT.GAP)
    d.what:SetText(#all > #list and L["Bestellen (%d von %d, mehr gehen nicht zugleich):"]:format(#list, #all) or L["Bei der Gilde bestellen:"])
    d.list:SetText(table.concat(lines, "\n"))
    d:Show()
    return d
end

local function buildRecipeDetail(f, top)
    local rd = W.Inset(f)
    rd:SetPoint("TOPLEFT", P.DETAIL_X, top)
    rd:SetPoint("TOPRIGHT", 0, top)
    rd:SetHeight(f.list:GetHeight())
    rd.layoutRole = "detail"
    local fit = f.list.Fit
    f.list.Fit = function(l, n)
        fit(l, n)
        rd:SetHeight(l:GetHeight())
    end
    rd.iconFrame = roundFrame(rd, P.RD_ICON, P.RD_PAD)
    rd.iconFrame:ClearAllPoints()
    rd.iconFrame:SetPoint("TOPLEFT", P.RD_PAD, -P.RD_PAD)
    rd.star = W.IconButton(rd, P.STAR, { file = P.STAR_ICON }, function()
        local r = entryRecipe(rd.entry)
        if not r then return end
        Pr.SetFav(r.spell, not Pr.IsFav(r.spell))
        ns.Refresh()
    end, "*")
    rd.star:SetPoint("TOPRIGHT", -P.RD_PAD, -P.RD_PAD)
    W.Tooltip(rd.star, L["Favorit"], L["Merkt das Rezept unter Favoriten (für diesen Charakter)."])
    rd.bell = W.IconButton(rd, P.STAR, { file = P.BELL_ICON }, function()
        local r = entryRecipe(rd.entry)
        if not r then return end
        local on = not Pr.IsWatched(r.spell)
        if not Pr.SetWatch(r.spell, on) then
            ns.msg(L["Du suchst schon %d Rezepte; nimm erst eins heraus."]:format(Pr.WATCH_MAX))
        elseif on then
            ns.msg(L["Gemerkt: Lernt jemand aus der Gilde %s, sagt Amisia es dir. Die Liste steht unter Favoriten, \"Gesucht\"."]:format(
                rd.entry.name or Pr.RecipeName(r)))
        end
        ns.Refresh()
    end, "!")
    rd.bell:SetPoint("RIGHT", rd.star, "LEFT", -P.BELL_GAP, 0)
    W.Tooltip(rd.bell, L["Melden, wenn es jemand lernt"], function()
        local r = entryRecipe(rd.entry)
        if r and Pr.IsWatched(r.spell) then
            return L["Du suchst dieses Rezept. Lernt es jemand aus der Gilde mit Amisia, sagt der Chat es einmal. Klick: nicht mehr suchen."]
        end
        return L["Niemand aus der Gilde mit Amisia kann dieses Rezept. Klick: Amisia sagt es dir einmal im Chat, sobald es jemand lernt (nur für dich, nichts wird gesendet)."]
    end)
    rd.bell:Hide()
    rd.title = W.Text(rd, T.FONT.title)
    rd.title:SetPoint("TOPLEFT", P.RD_TITLE_X, P.RD_TITLE_Y)
    rd.title:SetPoint("RIGHT", rd.star, "LEFT", -4, 0)
    rd.head = CreateFrame("Button", nil, rd)
    rd.head:SetPoint("TOPLEFT", rd.iconFrame, "TOPLEFT")
    rd.head:SetPoint("BOTTOMRIGHT", rd.iconFrame, "BOTTOMRIGHT")
    rd.sub = W.Text(rd, T.FONT.hint)
    rd.sub:SetPoint("TOPLEFT", P.RD_TITLE_X, P.RD_SUB_Y)
    rd.sub:SetPoint("RIGHT", -P.RD_PAD, 0)
    rd.scroll = CreateFrame("ScrollFrame", nil, rd)
    rd.scroll:SetPoint("TOPLEFT", P.RD_PAD, -P.RD_BODY_Y)
    rd.scroll:SetPoint("BOTTOMRIGHT", -(P.RD_PAD + T.SCROLL_ROOM - T.SCROLLBAR_GAP), P.RD_PAD)
    rd.child = CreateFrame("Frame", nil, rd.scroll)
    rd.child:SetSize(rdWidth(), 10)
    rd.scroll:SetScrollChild(rd.child)
    W.Scroll(rd.scroll, rd)
    rd.details = newBox(rd.child, L["Details"])
    rd.info = W.Text(rd.details, T.FONT.text, rdWidth() - 2 * P.RD_BOX_PAD, true)
    rd.info:SetJustifyV("TOP")
    rd.info:SetPoint("TOPLEFT", P.RD_BOX_PAD, -(P.RD_BOX_PAD + P.RD_HEAD_H))
    rd.count = W.Stepper(rd.details, P.RD_COUNT_W)
    rd.count:Configure(1, 99, 1)
    rd.count:SetValue(1)
    rd.count:SetPoint("BOTTOMLEFT", P.RD_BOX_PAD, P.RD_BOX_PAD)
    W.Tooltip(rd.count, L["Anzahl"], L["Wie oft du es herstellen willst (Shift: zehn auf einmal)."])
    rd.add = W.Link(rd.details, L["+ Liste"], function()
        local r = entryRecipe(rd.entry)
        if not r then return end
        if Pr.QueueAdd(r.spell, rd.count.current or 1) then
            ns.msg(L["%dx %s auf der Herstellliste."]:format(rd.count.current or 1, rd.entry.name or Pr.RecipeName(r)))
        else
            ns.msg(L["Die Herstellliste ist voll."])
        end
        ns.Refresh()
    end)
    W.FitChip(rd.add)
    rd.add:SetPoint("LEFT", rd.count, "RIGHT", T.LAYOUT.ITEM_GAP, 0)
    W.Tooltip(rd.add, L["+ Liste"], L["Setzt das Rezept so oft auf die Herstellliste; dort stehen alle Reagenzien zusammen."])
    rd.go = W.Link(rd.details, L["Wegpunkt"], function()
        if rd.point and ns.MapSetPoint then
            local ok, why = ns.MapSetPoint(rd.point, rd.pointLabel)
            if not ok and why then ns.msg(why) end
        end
    end)
    W.FitChip(rd.go)
    rd.go:SetPoint("BOTTOMRIGHT", -P.RD_BOX_PAD + T.TAB_PAD, P.RD_BOX_PAD)
    W.Tooltip(rd.go, L["Wegpunkt"], L["Setzt den Wegpunkt auf die erste Quelle mit Ort."])
    rd.reag = newBox(rd.child, L["Reagenzien"])
    rd.reag.rows = {}
    rd.reag.note = W.Text(rd.reag, T.FONT.text, rdWidth() - 2 * P.RD_BOX_PAD, true)
    rd.reag.note:SetPoint("TOPLEFT", P.RD_BOX_PAD, -(P.RD_BOX_PAD + P.RD_HEAD_H))
    rd.guild = newBox(rd.child, L["Gildenmitglieder, die es können"])
    rd.offline = W.Toggle(rd.guild, function(on)
        state().offline = on or nil
        ns.Refresh()
    end)
    rd.offline:SetPoint("TOPLEFT", P.RD_BOX_PAD, -(P.RD_BOX_PAD + P.RD_HEAD_H + 2))
    rd.offlineLabel = W.Text(rd.guild, T.FONT.text)
    rd.offlineLabel:SetPoint("LEFT", rd.offline, "RIGHT", 4, 0)
    rd.offlineLabel:SetText(L["Offline zeigen"])
    rd.who = W.Text(rd.guild, T.FONT.text, rdWidth() - 2 * P.RD_BOX_PAD, true)
    rd.who:SetJustifyV("TOP")
    rd.who:SetPoint("TOPLEFT", P.RD_BOX_PAD, -(P.RD_BOX_PAD + P.RD_HEAD_H + P.RD_CTRL_H))
    rd.ask = W.Link(rd.guild, L["Fragen"], function()
        local r, who = entryRecipe(rd.entry), rd.askWho
        if not r or not who then return end
        local link
        if r.item > 0 then link = select(3, Pr.ItemInfo(r.item)) end
        Cr.Whisper(who.name, link or rd.entry.name or Pr.RecipeName(r))
    end)
    W.FitChip(rd.ask)
    rd.ask:SetPoint("BOTTOMLEFT", P.RD_BOX_PAD - T.TAB_PAD, P.RD_BOX_PAD)
    W.Tooltip(rd.ask, L["Fragen"], L["Öffnet ein Flüstern an jemanden aus der Gilde, der das Rezept kennt (online zuerst)."])
    rd.order = W.Link(rd.guild, L["Auftrag stellen"], function()
        local r = entryRecipe(rd.entry)
        if r then ns.ShowOrderDialog(r.spell, rd.entry.name) end
    end)
    W.FitChip(rd.order)
    rd.order:SetPoint("BOTTOMLEFT", P.RD_BOX_PAD - T.TAB_PAD, P.RD_BOX_PAD)
    W.Tooltip(rd.order, L["Auftrag stellen"], L["Bittet die Gilde, das herzustellen: wer das Rezept kann, sieht den Gildenauftrag und nimmt ihn an."])
    rd.order:Hide()
    W.FollowWidth(rd, function() if rd:IsShown() and rd.entry then layoutRecipe(rd) end end)
    rd:Hide()
    return rd
end

-- The route (F-137)
local FAV, QUEUE = "fav", "queue" -- settings.professions.mode besides RECIPES and ROUTE (D-82)
local MAT = "mat" -- settings.professions.find: the switch "Aus Material" (F-233)
local function mode()
    local m = state().mode
    if m == ROUTE or m == FAV or m == QUEUE then return m end
    return RECIPES
end
local function routeShown(v) return mode() == ROUTE and type(v) == "number" and Route.Has(v) end
local function money(c) return Pr.Money(math.floor((c or 0) + 0.5)) end
local function times(n) return math.max(0, math.ceil((n or 0) - 1e-6)) end

local function nearestVendor(vendors)
    local points, owner = {}, {}
    for _, npc in ipairs(vendors or {}) do
        if npc.point then
            points[#points + 1] = npc.point
            owner[npc.point] = npc
        end
    end
    local point = ns.MapNearest and ns.MapNearest(points) or points[1]
    return point and owner[point] or (vendors and vendors[1]), point
end

-- The waypoint to the nearest vendor (Map: the client's waypoint only where D-62 allows it).
local function goToVendor(vendors, what)
    local npc, point = nearestVendor(vendors)
    if not point then
        ns.msg(L["Kein Händler mit bekanntem Ort für %s."]:format(what))
        return
    end
    if ns.MapSetPoint then
        local ok, why = ns.MapSetPoint(point, npc and npc.name or what)
        if not ok and why then ns.msg(why) end
    end
end

local function perPiece(r)
    local parts = {}
    for _, g in ipairs(Pr.Reagents(r.spell) or {}) do parts[#parts + 1] = ("%d %s"):format(g[2], itemName(g[1])) end
    return table.concat(parts, ", ")
end

local function stepCost(s)
    if s.kind == "trainer" then return s.cost and money(s.cost) or "" end
    if s.kind == "buy" then return money(s.price) end
    if s.kind ~= "recipe" then return "" end
    if s.unpriced > 0 then return s.cost >= 1 and (money(s.cost) .. " + ?") or "?" end
    return money(s.cost)
end

-- Where a trainer stands: "Name, Zone".
local function npcPlace(npc)
    local zone = npc.point and Pr.ZoneName(npc.point.map) or (npc.zone and Pr.ZoneName(npc.zone))
    return (npc.name or ("NPC " .. tostring(npc.id))) .. (zone and (", " .. zone) or "")
end

-- A step's two lines: what to do, and the expected crafts with reagents (third value: the second line without reagents when they do not fit).
local function stepLines(s)
    if s.kind == "skipped" then
        return L["%d herausgenommen: %s"]:format(#s.list, table.concat(s.names, ", ")), L["Klick: wieder in die Route lassen"]
    elseif s.kind == "trainer" then
        -- who teaches this tier, not just anybody (F-412); a book or a quest where no trainer does
        local w = page and ns.LevelStep.TierWhere(page.routeSkill, s.tier)
        local npc = w and w.npc and w.npc.point and w.npc
        local what = w and w.kind == "book" and L["Bei %d: Buch kaufen, %s lernen (bis %d)"] or w and w.kind == "quest" and L["Bei %d: Quest machen, %s lernen (bis %d)"]
            or L["Bei %d: zum Lehrer, %s lernen (bis %d)"]
        return what:format(s.at, s.name or L["nächste Stufe"], s.cap),
            npc and (w.kind == "trainer" and L["Klick: Wegpunkt zum nächsten Lehrer (%s)"] or L["Klick: Wegpunkt (%s)"]):format(npcPlace(npc)) or L["Kein Lehrer mit bekanntem Ort."]
    elseif s.kind == "buy" and s.own then
        return L["Rezept benutzen: %s"]:format(itemName(s.item)), s.own == "mail" and L["Es ist noch in der Post."] or L["Es liegt in deiner Tasche oder Bank."]
    elseif s.kind == "buy" and s.market then
        return L["Rezept kaufen (Auktionshaus): %s"]:format(itemName(s.item)), (s.gone and L["zuletzt %s, jetzt nicht im Angebot oder lange nicht nachgesehen"]:format(money(s.price))
            or L["zuletzt %s, %s · Klick: Wegpunkt zum Auktionshaus"]:format(money(s.price), ns.AhPrices.AgeText(s.age)))
    elseif s.kind == "buy" then
        local npc = nearestVendor(s.vendors)
        local text = L["Rezept kaufen: %s"]:format(itemName(s.item))
        if npc and npc.name then text = text .. L[" bei %s"]:format(npc.name) end
        return text, (npc and npc.point) and L["Klick: Wegpunkt zum Händler"] or L["Ort des Händlers unbekannt"]
    elseif s.kind == "gap" then
        return ("%d-%d: %s"):format(s.from, s.to, s.why == "noreagents" and L["kein Rezept mit bekannten Reagenzien"]
            or s.why == "low" and L["nur Rezepte, die kaum noch Punkte geben"] or L["kein Rezept, das noch Punkte gibt"]), ""
    end
    local name = Pr.RecipeName(s.recipe)
    if s.done then return ("%d-%d: %s"):format(s.since or s.from, s.to, name) end
    -- how often one crafts it, not how many points it gives (those are the ranks before it)
    local line1 = L["%d-%d: etwa %dx %s"]:format(s.from, s.to, s.times, color(Pr.COLORS[s.colorFrom] or Pr.COLORS.none, name))
    local head = {}
    if s.station then table.insert(head, 1, T.ORANGE .. L["braucht %s"]:format(s.station) .. "|r") end
    if s.guess then table.insert(head, 1, T.ORANGE .. L["Lehrer unbestätigt"] .. "|r") end
    if s.pre then
        local pre = L["davor %dx %s"]:format(s.preTimes, Pr.RecipeName(s.pre))
        if not s.preKnown then pre = pre .. " (" .. L["noch lernen"] .. ")" end
        head[#head + 1] = pre
    end
    if not s.known then head[#head + 1] = s.learnCost > 0 and L["lernen: %s"]:format(money(s.learnCost)) or L["noch lernen"] end
    local short = table.concat(head, " · ")
    head[#head + 1] = L["je Stück: %s"]:format(perPiece(s.recipe))
    return line1, table.concat(head, " · "), #head > 1 and short or nil
end

local function fillStep(r, s)
    r.sel:SetShown(page ~= nil and page.routeStep == s)
    r.tick:SetShown(s.done == true)
    r.out:SetShown((s.kind == "recipe" or s.kind == "buy") and not s.done)
    local line1, line2, short = stepLines(s)
    if s.done then
        r.line1:SetText(GREY .. line1 .. "|r")
        r.line2:SetText("")
        r.cost:SetText("")
        return
    end
    r.line1:SetText(line1)
    r.line2:SetText(line2)
    if short and (r.line2:GetStringWidth() or 0) > (r.line2:GetWidth() or 0) then r.line2:SetText(short) end
    r.cost:SetText(stepCost(s))
end

local function stepTooltip(owner, s)
    if not s or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if s.kind == "skipped" then
        GameTooltip:SetText(L["Aus der Route genommen"])
        for _, name in ipairs(s.names) do GameTooltip:AddLine(name, 1, 1, 1) end
        GameTooltip:AddLine(L["Klick: wieder in die Route lassen"], 0.6, 0.6, 0.6, true)
    elseif s.kind == "recipe" then
        local rc = s.recipe
        GameTooltip:SetText(Pr.RecipeName(rc))
        if s.guess then
            GameTooltip:AddLine(L["Vermutlich bringt es ein Lehrer bei, keine Quelle bestätigt das. Kennt er es nicht, nimm es mit dem X heraus."],
                1, 0.6, 0.2, true)
        end
        if s.station then
            GameTooltip:AddLine(L["Geht nur an einer Station: %s. Die Route nimmt es, weil hier sonst kein Rezept einen Punkt gibt."]:format(s.station),
                1, 0.6, 0.2, true)
        end
        GameTooltip:AddLine(L["orange bis %d, gelb bis %d, grün bis %d, danach grau"]:format(rc.yellow, rc.green, rc.grey), 1, 1, 1, true)
        GameTooltip:AddLine(s.unpriced > 0 and L["Gewählt: Teil des billigsten Wegs, Materialien ohne bekannten Preis geschätzt. Was du schon hast, zählt weniger."]
            or L["Gewählt: Teil des billigsten Wegs. Was du schon hast, zählt weniger."], 1, 1, 1, true)
        if s.luck > 0 then
            GameTooltip:AddLine(L["Etwa %d Herstellungen; mit Pech bei den Punkten bis zu %d."]:format(s.times, s.times + s.luck), 1, 1, 1, true)
        end
        GameTooltip:AddLine(L["Je Stück: %s"]:format(perPiece(rc)), 1, 1, 1, true)
        if rc.count > 1 then GameTooltip:AddLine(L["Stellt %d Stück her."]:format(rc.count), 1, 1, 1) end
        if s.pre then
            GameTooltip:AddLine(L["Davor etwa %dx %s (je Stück: %s), zählt mit, solange es Punkte gibt."]:format(s.preTimes,
                Pr.RecipeName(s.pre), perPiece(s.pre)), 1, 1, 1, true)
            if not s.preKnown then GameTooltip:AddLine(L["%s noch lernen."]:format(Pr.RecipeName(s.pre)), 1, 1, 1, true) end
        end
        if s.known then
            GameTooltip:AddLine(L["Bekannt"], 0.25, 0.75, 0.25)
        elseif s.learnCost > 0 then
            GameTooltip:AddLine(L["Beim Lehrer lernen: %s"]:format(money(s.learnCost)), 1, 1, 1)
        else
            GameTooltip:AddLine(L["Noch nicht bekannt: beim Lehrer oder Händler lernen."], 1, 1, 1, true)
        end
        if s.unpriced > 0 then GameTooltip:AddLine(L["Materialien ohne bekannten Preis zählen nicht zu den Kosten."], 0.6, 0.6, 0.6, true) end
        if s.marketAge then
            GameTooltip:AddLine(L["Mit Preisen des Auktionshauses, der älteste von: %s."]:format(ns.AhPrices.AgeText(s.marketAge)), 0.6, 0.6, 0.6, true)
        end
        -- F-243: the vendor's price for the products, and the balance
        if s.sell and s.sell > 0 then
            GameTooltip:AddLine(L["Verkauf beim Händler: etwa %s (%d Stück)"]:format(money(s.sell), times(s.made)), 1, 1, 1, true)
            if s.unpriced <= 0 then
                local diff = s.sell - s.cost
                GameTooltip:AddLine(diff >= 0 and L["Gewinn: etwa %s"]:format(money(diff)) or L["Verlust: etwa %s"]:format(money(-diff)), 1, 1, 1)
            end
        end
        GameTooltip:AddLine(L["Klick: die Rezept-Details. X: dieses Rezept nicht mehr einplanen."], 0.6, 0.6, 0.6, true)
    elseif s.kind == "trainer" then
        GameTooltip:SetText(L["Zum Lehrer"])
        GameTooltip:AddLine(s.cost and L["Lernkosten: %s"]:format(money(s.cost)) or L["Lernkosten: unbekannt"], 1, 1, 1)
        local w = page and ns.LevelStep.TierWhere(page.routeSkill, s.tier)
        local npc = w and w.npc and w.npc.point and w.npc
        if w and w.kind == "book" then GameTooltip:AddLine(L["Kein Lehrer bringt diese Stufe bei: du kaufst ein Buch (%s)."]:format(itemName(w.item)), 1, 1, 1, true) end
        if w and w.kind == "quest" then GameTooltip:AddLine(L["Kein Lehrer bringt diese Stufe bei: du machst eine Quest (%s)."]:format(Pr.QuestName(w.quest)), 1, 1, 1, true) end
        if npc then
            GameTooltip:AddLine(npcPlace(npc), 1, 1, 1, true)
            GameTooltip:AddLine(w.kind ~= "trainer" and L["Klick: Wegpunkt."] or Pr.HasTrainerTiers(page.routeSkill) and L["Klick: Wegpunkt. Das ist der nächste Lehrer, der diese Stufe beibringt; nicht jeder tut das."]
                or L["Klick: Wegpunkt. Nicht jeder Lehrer bringt jede Stufe bei."], 0.6, 0.6, 0.6, true)
        end
    elseif s.kind == "buy" then
        GameTooltip:SetText(L["Rezept kaufen: %s"]:format(itemName(s.item)))
        GameTooltip:AddLine(L["Preis: %s"]:format(money(s.price)), 1, 1, 1)
        if s.market then
            GameTooltip:AddLine(L["Zuletzt so im Auktionshaus gesehen (%s). Der ganze Weg wird damit billiger, sonst stünde es nicht hier."]:format(ns.AhPrices.AgeText(s.age)), 1, 1, 1, true)
        end
        for _, npc in ipairs(s.vendors or {}) do
            local where = npc.point and ("%s %d, %d"):format(Pr.ZoneName(npc.point.map) or "?", math.floor(npc.point.x * 100 + 0.5),
                math.floor(npc.point.y * 100 + 0.5)) or (npc.zone and Pr.ZoneName(npc.zone)) or L["unbekannt"]
            GameTooltip:AddLine(("%s: %s"):format(npc.name or ("NPC " .. tostring(npc.id)), where), 1, 1, 1)
        end
    else
        GameTooltip:SetText(L["Keine Punkte"])
        GameTooltip:AddLine(s.why == "noreagents" and L["Die Rezepte für diese Ränge haben keine bekannten Reagenzien."]
            or s.why == "low" and L["Die erlaubten Rezepte sind hier fast grau: seltener als jedes vierte Mal ein Punkt. Mit \"auch Händler\" kommen Händlerrezepte dazu."]
            or L["Kein erlaubtes Rezept gibt hier noch Punkte. Mit \"auch Händler\" kommen Händlerrezepte dazu."], 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function clickStep(s, row)
    if not s or s.done then return end
    if s.kind == "skipped" then
        local function back(list)
            for _, rc in ipairs(list) do Pr.SetRouteSkip(rc.spell, false) end
            ns.Refresh()
        end
        if #s.list == 1 then return back(s.list) end
        -- SKIP_ROWS recipes at a time, the last line opens the next ones (after the last again the first)
        local function open(first)
            local out = { { L["Alle zurück"], function() back(s.list) end } }
            for i = first, math.min(#s.list, first + P.SKIP_ROWS - 1) do
                out[#out + 1] = { s.names[i], function() back({ s.list[i] }) end }
            end
            if #s.list > P.SKIP_ROWS then
                local nextOne = first + P.SKIP_ROWS
                if nextOne > #s.list then nextOne = 1 end
                out[#out + 1] = { L["Weitere zeigen (%d insgesamt)"]:format(#s.list), function() open(nextOne) end }
            end
            W.Menu(row, out)
        end
        open(1)
    elseif s.kind == "trainer" then
        local w = page and ns.LevelStep.TierWhere(page.routeSkill, s.tier)
        local npc = w and w.npc
        if not (npc and npc.point) then
            ns.msg(L["Kein Lehrer mit bekanntem Ort."])
            return
        end
        if ns.MapSetPoint then
            local ok, why = ns.MapSetPoint(npc.point, npc.name or L["Zum Lehrer"])
            if not ok and why then ns.msg(why) end
        else
            ns.msg(L["Zum Lehrer"] .. ": " .. npcPlace(npc))
        end
    elseif s.kind == "recipe" then
        state().mode = RECIPES
        if ns.ShowRecipe then ns.ShowRecipe(s.recipe.skill, s.recipe.spell) end
    elseif s.kind == "buy" and s.market then
        local at = Route.Service("A")
        if at and ns.MapSetPoint then
            local ok, why = ns.MapSetPoint(at.point, at.name, nil, s.item)
            if not ok and why then ns.msg(why) end
        end
    elseif s.kind == "buy" and not s.own then
        goToVendor(s.vendors, itemName(s.item))
    end
end

local SOURCE_TEXT = { vendor = L["Händler"], vendorx = L["Händler (Ort unbekannt)"], smelt = L["Bergbau: verhütten"],
    mine = L["sammeln: Bergbau"], drop = "Drop", world = L["Weltdrop"], quest = L["Questbelohnung"],
    disenchant = L["entzaubern"], farm = L["farmen oder Auktionshaus"] }
local function sourceText(e)
    if e.kind == "craft" then return L["herstellen: %s"]:format(Pr.Name(e.from)) end
    if e.kind == "gather" then return L["sammeln: %s"]:format(Pr.Name(e.from)) end
    return SOURCE_TEXT[e.kind] or SOURCE_TEXT.farm
end

local function fillShop(r, e)
    local c, e2 = "", ""
    if e.enough then c, e2 = GREEN, "|r" end
    r.name:SetText(W.ItemIcon(e.item) .. c .. itemName(e.item) .. e2)
    r.need:SetText(c .. e.need .. e2)
    r.have:SetText(c .. e.have .. e2)
    r.twinks:SetText(e.twinks > 0 and tostring(e.twinks) or (GREY .. "0|r"))
    r.miss:SetText(e.missing > 0 and (T.RED .. e.missing .. "|r") or (GREY .. "0|r"))
    -- "~": seen at the auction house, not a vendor's fixed price
    r.price:SetText(e.price and money(e.price) or e.market and ("~" .. money(e.market)) or (GREY .. "-|r"))
    -- F-242
    local B = ns.ProfBound
    local held = B and B.IsBound(e.item) and B.Text(e.item, 2, true)
    r.src:SetText(held and L["gebunden, in der Gilde: %s"]:format(held) or sourceText(e))
end

local function shopTooltip(owner, e)
    if not e or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(e.item) else GameTooltip:SetText(itemName(e.item)) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Bedarf %d, hast %d, bei Twinks %d, fehlt %d"]:format(e.need, e.have, e.twinks, e.missing), 1, 1, 1)
    if e.spare then GameTooltip:AddLine(L["davon Reserve: %d (Einstellungen, Berufe)"]:format(e.spare), 0.6, 0.6, 0.6) end
    GameTooltip:AddLine(sourceText(e), 1, 1, 1)
    addHolders(e.item)
    GameTooltip:AddLine(L["Klick: woher es kommt (Händler, Sammeln, Drop, Rezept)."], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function refreshRoute(f, v)
    local s = state()
    local vendor = s.routeVendor and true or false
    f.vendorT:SetOn(not vendor)
    f.vendorV:SetOn(vendor)
    f.routeTour:SetEnabled(Pr.Rank(v) ~= nil and not ns.ProfTour.Active())
    f.marketC:SetOn(Route.MarketOn())
    f.marketC:SetShown(ns.Get("prof.ahPrices") ~= false)
    local tab = s.routeTab == "shop" and "shop" or "steps"
    f.tabSteps:SetOn(tab == "steps")
    f.tabShop:SetOn(tab == "shop")
    nameMissing = false
    local route, stale = Route.Get(v, vendor)
    f.route = route
    local notes = {}
    if stale then notes[#notes + 1] = L["Im Kampf und in der Sperre rechnet Amisia die Route erst danach neu."] end
    -- the recipes taken out stand first, also when nothing is left of the route
    local items = {}
    local gone = Pr.RouteSkipped(v)
    if #gone > 0 then
        local names = {}
        for i, rc in ipairs(gone) do names[i] = Pr.RecipeName(rc) end
        items[1] = { kind = "skipped", list = gone, names = names }
    end
    local lead = #items
    if not route then
        f.routeHead:SetText(L["Der Weg ist noch nicht berechnet."])
        f.steps:SetItems(items)
        f.shop:SetItems({})
    else
        local open = 0
        for _, st in ipairs(route.steps) do if not st.done then open = open + 1 end end
        -- without a single price the cost is unknown, not 0
        local cost = route.total > 0 and L["etwa %s"]:format(money(route.total)) or L["Kosten unbekannt"]
        -- F-243
        if route.learned then
            f.routeHead:SetText(L["Rang %d bis %d · %s · %d Schritte"]:format(route.start, route.top, cost, open))
        else
            f.routeHead:SetText(L["Nicht erlernt, Vorschau bis Rang %d · %s · %d Schritte"]:format(route.top, cost, open))
        end
        local save, closes = Route.Saving(v)
        if closes then notes[#notes + 1] = GREEN .. L["Mit den neuen Preisen geht der Weg auch ab %d weiter: \"Neu rechnen\"."]:format(closes) .. "|r" end
        if save then notes[#notes + 1] = GREEN .. L["Mit den neuen Preisen etwa %s billiger: \"Neu rechnen\"."]:format(money(save)) .. "|r" end
        if route.overTop then
            notes[#notes + 1] = L["Rang %d liegt über dem bekannten Höchstrang: Berufsfenster öffnen, dann rechnet die Route weiter."]
                :format(route.start)
        elseif route.levelCap then
            notes[#notes + 1] = L["Höchstwert für deine Stufe: %d."]:format(route.levelCap)
        elseif route.learned and route.start >= route.top then
            notes[#notes + 1] = L["Höchstrang erreicht."]
        end
        if route.learned and not route.maxKnown then
            notes[#notes + 1] = L["Lehrer-Limit unbekannt, Berufsfenster öffnen."]
        elseif route.learned and not Pr.HasSnapshot(v) then
            notes[#notes + 1] = L["Berufsfenster einmal öffnen, dann stimmt der Rang."]
        end
        if route.unknown then
            notes[#notes + 1] = L["Materialien ohne bekannten Preis wählt die Route nach einem Schätzwert, zu den Kosten zählen sie nicht."]
        end
        if route.marketAge then
            notes[#notes + 1] = L["Mit Preisen des Auktionshauses, der älteste von: %s."]:format(ns.AhPrices.AgeText(route.marketAge))
        end
        local cur = Route.Current(route)
        if cur ~= f.routeCur or f.routeSkill ~= v then f.steps.offset = (cur or 1) <= 2 and 0 or cur + lead - 2 end
        f.routeCur, f.routeSkill, f.routeStep = cur, v, cur and route.steps[cur] or nil
        for _, st in ipairs(route.steps) do items[#items + 1] = st end
        f.steps:SetItems(items)
        f.shop:SetItems(tab == "shop" and Route.Shopping(route) or {})
    end
    f.routeNote:SetText(table.concat(notes, " "))
    f.stepsView:SetShown(tab == "steps")
    f.shopView:SetShown(tab == "shop")
end

local function statusText(v, n)
    if v == CAMP then return L["%d Lagerobjekte"]:format(n) end
    if v == FAVOR then
        local fav = Pr.Favor() or {}
        local parts = { L["%d Rezepte"]:format(n) }
        if fav.amount then parts[#parts + 1] = ("%s: %d"):format(fav.name or L["Händlergunst"], fav.amount) end
        local certs = 0
        for _ in pairs(fav.cert or {}) do certs = certs + 1 end
        if certs > 0 then parts[#parts + 1] = L["%d Zertifizierungen (1000 Gunst, Rang 300)"]:format(certs) end
        return table.concat(parts, " · ")
    end
    local set = memberKnown(v)
    if set then
        local all = 0
        for _, r in ipairs(Pr.Recipes(v)) do if set[r.spell] then all = all + 1 end end
        return L["%d von %d Rezepten"]:format(n, all)
    end
    return L["%d von %d Rezepten"]:format(n, #Pr.Recipes(v))
end

local function hintText(v)
    if v == FAVOR then
        local fav = Pr.Favor() or {}
        local names = {}
        for _, npc in ipairs(fav.vendors or {}) do
            local n = Pr.Npc(npc)
            if n and n.name then names[#names + 1] = n.name end
        end
        local writs = 0
        for _, c in pairs(fav.writs or {}) do writs = writs + c end
        return L["Händler: %s. Gunst gibt es für volle Kisten und Handwerksaufträge (%d Items haben einen)."]:format(
            #names > 0 and table.concat(names, ", ") or L["unbekannt"], writs)
    elseif v == CAMP then
        return L["Lagerobjekte brauchen ein Lagerfeuer in der Nähe und teilen eine Abklingzeit. Wirkung nach Sitzen am Feuer."]
    end
    if member and member.skill == v then return L["Die Rezepte, die %s mit der Gilde teilt."]:format(member.name) .. " " .. ROW_HINT end
    if Pr.Rank(v) and not Pr.HasSnapshot(v) then return L["Für \"Bekannt\" das Berufsfenster einmal öffnen."] .. " " .. ROW_HINT end
    return ROW_HINT
end

-- The overview (F-151, D-78): cards in sections
local function favorIcon()
    return { file = Pr.FavorIcon() or MARKS.favor.file, coords = P.ICON_COORDS }
end
local function profIcon(skill)
    return { file = Pr.ICONS[Pr.Key(skill) or ""] or Pr.ICON_UNKNOWN, coords = P.ICON_COORDS }
end

local function hasCamp() return #Pr.Camp() > 0 end
local function hasFavor()
    local d = ns.Data("PROFESSIONS")
    return type(d) == "table" and type(d.FAVOR) == "table"
end

-- Shows a view of the page: OVERVIEW, a skill line, CAMP or FAVOR; recipes: the recipe list, not the route.
local function openView(v, recipes)
    local s = state()
    s.view = v
    chosen()
    member = nil
    s.find = nil
    if recipes then s.mode = RECIPES end
    ns.Refresh()
end

local function hasOrders() return ns.GuildOrders ~= nil and inGuild() and ns.Get("orders.on") ~= false end
local function hasCooldowns() return ns.ProfCooldowns ~= nil end

-- The side bar: the overview, the own professions, what one does with the guild and besides (Aufträge, Abklingzeiten,
-- Händlergunst, Lager), then every other profession (D-284); a gold line before each block.
local function marks()
    if not Pr.Available() then return {} end
    local v = view()
    local out = { { key = OVERVIEW, label = L["Übersicht"], icon = MARKS.overview, on = v == OVERVIEW } }
    local block
    local function add(e, name)
        e.rule = block ~= name
        block = name
        out[#out + 1] = e
    end
    local mine, rest = {}, {}
    local own = {}
    for _, p in ipairs(Pr.Own()) do own[p.skill] = true end
    for _, skill in ipairs(Pr.Ordered()) do
        local list = own[skill] and mine or rest
        list[#list + 1] = { key = skill, label = Pr.Name(skill), icon = profIcon(skill),
            on = v == skill or (v == SPECS and tonumber(state().skill) == skill) }
    end
    for _, e in ipairs(mine) do add(e, "own") end
    if hasOrders() then
        local n = ns.GuildOrders.ForMeCount()
        add({ key = ORDERS, label = L["Aufträge"], icon = MARKS.orders, on = v == ORDERS, count = n > 0 and n or nil }, "more")
    end
    if hasCooldowns() then
        add({ key = COOLDOWNS, label = L["Abklingzeiten"], icon = MARKS.cooldowns, on = v == COOLDOWNS }, "more")
    end
    if hasFavor() then
        add({ key = FAVOR, label = L["Händlergunst"], icon = favorIcon(), on = v == FAVOR or v == CRATES or v == WRITS,
            count = Pr.FavorAmount() }, "more")
    end
    if hasCamp() then add({ key = CAMP, label = L["Lager"], icon = MARKS.camp, on = v == CAMP }, "more") end
    for _, e in ipairs(rest) do add(e, "rest") end
    return out
end

local function setArt(tex, art)
    if art.atlas and tex.SetAtlas then
        tex:SetAtlas(art.atlas)
    else
        tex:SetTexture(art.file)
        if art.coords then tex:SetTexCoord(unpack(art.coords)) else tex:SetTexCoord(0, 1, 0, 1) end
    end
end

-- The guild's lines of a card under "Alle Berufe" (F-233): each with a short form for a narrow card, the tooltip lines and the click ("Gilde: Kann niemand").
local function guildCard(skill, e, others)
    e = e or { members = 0, amisia = 0, note = 0, top = 0, best = 0 }
    local top = Pr.TopRank()
    local g = {}
    if e.members == 0 then
        g[1], g[2] = L["Gilde: niemand"], nil
    else
        local rank = e.top > 0 and L["%d auf %d"]:format(e.top, top or 0) or e.best > 0 and L["höchster Rang %d"]:format(e.best) or nil
        g[1] = L["Gilde: %d"]:format(e.members) .. (rank and (" · " .. rank) or "")
        g[2] = L["Gilde: %d"]:format(e.members)
    end
    local n, has = #Pr.Recipes(skill), guildCount(skill)
    if others then
        g[3] = L["Rezepte in der Gilde: %d von %d"]:format(has, n)
    else
        g[3] = L["Rezepte: nur deine eigenen"]
    end
    local from = {}
    if e.amisia > 0 then
        from[#from + 1] = e.amisia == 1 and L["Rezepte von 1 Mitglied mit Amisia"] or L["Rezepte von %d Mitgliedern mit Amisia"]:format(e.amisia)
    end
    if e.note > 0 then from[#from + 1] = L["%d weitere laut Gildennotiz (ohne Rezepte)"]:format(e.note) end
    g[5] = #from > 0 and table.concat(from, "; ") or ""
    local tip = { g[1], g[3], #from > 0 and g[5] or L["Niemand aus der Gilde nennt den Beruf."] }
    if e.oldest and e.oldest > 0 then tip[#tip + 1] = L["Älteste verwendete Liste: vor %d Tagen"]:format(e.oldest) end
    if not others then
        tip[#tip + 1] = L["Außer dir teilt noch niemand aus der Gilde Rezepte: \"Kann niemand\" heißt hier niemand mit Amisia."]
    end
    tip[#tip + 1] = L["Klick: die Rezepte, die niemand aus der Gilde kann."]
    return { lines = { { g[1], g[2] } }, tip = tip,
        open = function()
            state().guildFilter = "none"
            openView(skill, true)
        end }
end

-- The sections: { title, cards = { { icon, name, sub, open, tip, guild } }, wide, none, guild }.
-- The tooltip lines of an own profession's tile (F-367).
local function progressLines(p)
    local out = { L["Du kennst %d von %d Rezepten."]:format(p.known, p.all) }
    if p.ready > 0 then out[#out + 1] = GREEN .. L["%d jetzt lernbar"]:format(p.ready) .. "|r" end
    if p.find + p.source > 0 then out[#out + 1] = L["%d musst du erst finden"]:format(p.find + p.source) end
    if p.missing > 0 then out[#out + 1] = L["%d brauchen noch Rang, Ruf oder Spezialisierung"]:format(p.missing) end
    if p.unsure > 0 then out[#out + 1] = GREY .. L["%d sind unbestätigt (nicht mitgezählt)"]:format(p.unsure) .. "|r" end
    if p.later > 0 then out[#out + 1] = GREY .. L["%d gibt es noch nicht im Spiel (nicht mitgezählt)"]:format(p.later) .. "|r" end
    return out
end

-- What prepare worked out for the refresh right after it ([skill] = Status.Progress, false for none); empty after it: bags and reputation change it.
local progress = {}
local function progressOf(skill)
    local p = progress[skill]
    if p == nil then return Status.Progress(skill) end
    return p or nil
end

local function overviewSections()
    local own = {}
    for _, p in ipairs(Pr.Own()) do
        if Pr.Key(p.skill) then
            local skill, known = p.skill, Pr.KnownCount(p.skill)
            local prog = progressOf(skill)
            own[#own + 1] = { icon = profIcon(skill), name = Pr.Name(skill),
                sub = known and L["Rang %d/%d · %d bekannt"]:format(p.rank, p.max, known) or L["Rang %d/%d"]:format(p.rank, p.max),
                short = known and L["%d/%d · %d bekannt"]:format(p.rank, p.max, known) or nil,
                open = function() openView(skill, true) end, part = prog and prog.all > 0 and prog.known / prog.all or nil,
                lines = prog and progressLines(prog) or nil,
                todo = prog and (prog.ready > 0 and GREEN .. L["%d jetzt lernbar"]:format(prog.ready) .. "|r"
                    or GREY .. L["nichts Neues lernbar"] .. "|r") or GREY .. L["Berufsfenster einmal öffnen"] .. "|r",
                level = Route.Has(skill) and p.rank < (Pr.TopRank() or 300) and function()
                    state().mode = ROUTE
                    openView(skill)
                end or nil,
                tip = known and L["Klick: die Rezepte des Berufs."]
                    or (L["Klick: die Rezepte des Berufs."] .. " " .. L["Für \"Bekannt\" das Berufsfenster einmal öffnen."]) }
        end
    end
    local all = {}
    local gp, others
    if inGuild() then gp, others = Cr.GuildProfs() end
    for _, skill in ipairs(Pr.Skills()) do
        local n, known = #Pr.Recipes(skill), Pr.KnownCount(skill)
        all[#all + 1] = { icon = profIcon(skill), name = Pr.Name(skill),
            sub = known and L["%s · %d bekannt"]:format(recipesText(n), known) or recipesText(n),
            short = known and L["%d/%d bekannt"]:format(known, n) or nil,
            open = function() openView(skill, true) end, tip = L["Klick: die Rezepte des Berufs."],
            guild = gp and guildCard(skill, gp[skill], others) or nil }
    end
    local more = {}
    if hasOrders() then
        local n = ns.GuildOrders.ForMeCount()
        more[#more + 1] = { icon = MARKS.orders, name = L["Gildenaufträge"],
            sub = n > 0 and L["%d offene für dich · bestellen und herstellen"]:format(n) or L["Bei der Gilde bestellen und für sie herstellen"],
            open = function() openView(ORDERS) end,
            tip = L["Klick: deine Aufträge, was du für andere herstellen kannst, und alle offenen der Gilde."] }
    end
    if hasCooldowns() then
        more[#more + 1] = { icon = MARKS.cooldowns, name = L["Abklingzeiten"],
            sub = L["Wann Transmutation und Co. wieder bereit sind"],
            open = function() openView(COOLDOWNS) end,
            tip = L["Klick: die Abklingzeiten deiner Charaktere und der Gilde."] }
    end
    if hasFavor() then
        local amount = Pr.FavorAmount()
        more[#more + 1] = { icon = favorIcon(), name = L["Händlergunst"],
            sub = amount and L["Du hast %d Gunst · wie du sie bekommst"]:format(amount) or L["Rezepte für Gunst und wie du sie bekommst"],
            open = function() openView(FAVOR) end,
            tip = L["Klick: die Rezepte für Händlergunst, ihre Händler und wie du Gunst bekommst."] }
    end
    if hasCamp() then
        more[#more + 1] = { icon = MARKS.camp, name = L["Lager"], sub = L["Lagerobjekte aller Berufe"],
            open = function() openView(CAMP) end, tip = hintText(CAMP) }
    end
    -- the mages' scrolls card opens the page for everyone (it is in the side bar for mages only)
    if ns.MageScrolls and ns.MageScrolls.Available() and ns.ShowMageScrolls then
        more[#more + 1] = { icon = MARKS.scrolls, name = L["Schriftrollen"],
            sub = L["Schriftrollen der Magier und wo du sie findest"],
            open = function() ns.ShowMageScrolls() end,
            tip = L["Klick: die Schriftrollen der Magier, was sie geben und wo du sie findest."] }
    end
    local secs = { { title = L["Deine Berufe"], cards = own, own = true, none = L["Noch kein Beruf erlernt."] } }
    if #more > 0 then secs[#secs + 1] = { title = L["Gilde und mehr"], cards = more, wide = true } end
    secs[#secs + 1] = { title = L["Alle Berufe"], cards = all, guild = gp ~= nil }
    -- the nearest trainer of each profession the own faction may use; one without is left out
    local trainers = {}
    for _, skill in ipairs(Pr.Skills()) do
        -- of an own profession the one who teaches the tier to learn next (F-412): the nearest may not
        local tier
        if Pr.HasTrainerTiers(skill) then
            local rank, max = Pr.Rank(skill)
            tier = not rank and 1 or nil
            for _, c in ipairs(rank and Route.Caps(skill, max) or {}) do
                if c.cap > (max or 0) then
                    tier = c.tier
                    break
                end
            end
        end
        local t = tier and Pr.NearestTrainer(skill, tier) or Pr.NearestTrainer(skill)
        if t then trainers[#trainers + 1] = { skill = skill, npc = t } end
    end
    if #trainers > 0 then secs[#secs + 1] = { title = L["Nächste Lehrer"], cards = {}, trainers = trainers } end
    return secs
end

local trainerTable -- built below
local function cardTooltip(self)
    if not GameTooltip or not self.entry then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(self.entry.name, 1, 0.82, 0)
    if self.entry.short then GameTooltip:AddLine(self.entry.sub, 1, 1, 1) end
    for _, line in ipairs(self.entry.lines or {}) do GameTooltip:AddLine(line, 1, 1, 1) end
    if self.entry.tip then GameTooltip:AddLine(self.entry.tip, 0.85, 0.85, 0.85, true) end
    GameTooltip:Show()
end

local function newCard(ov)
    local c = CreateFrame("Button", nil, ov.child)
    c:SetHeight(P.CARD_H)
    local bg, e = P.CARD_BG, P.CARD_EDGE
    W.Flat(c, bg[1], bg[2], bg[3], bg[4])
    W.Border(c, e[1], e[2], e[3], e[4])
    c.hover = c:CreateTexture(nil, "HIGHLIGHT")
    c.hover:SetAllPoints()
    c.hover:SetColorTexture(1, 1, 1, P.CARD_HOVER)
    c.icon = c:CreateTexture(nil, "ARTWORK")
    c.icon:SetSize(P.CARD_ICON, P.CARD_ICON)
    c.icon:SetPoint("TOPLEFT", P.CARD_PAD, -math.floor((P.CARD_H - P.CARD_ICON) / 2))
    c.name = W.Text(c, P.CARD_NAME_FONT, 10)
    c.name:SetPoint("TOPLEFT", P.CARD_TEXT_X, P.CARD_NAME_Y)
    c.sub = W.Text(c, P.CARD_SUB_FONT, 10)
    c.sub:SetPoint("TOPLEFT", P.CARD_TEXT_X, P.CARD_SUB_Y)
    -- how much of the profession one knows (F-367)
    local b = P.CARD_BAR
    c.barBg = c:CreateTexture(nil, "ARTWORK", nil, 1)
    c.barBg:SetColorTexture(b.BG[1], b.BG[2], b.BG[3], b.BG[4])
    c.barBg:SetHeight(b.H)
    c.barBg:SetPoint("BOTTOMLEFT", 1, 1)
    c.barBg:SetPoint("BOTTOMRIGHT", -1, 1)
    c.bar = c:CreateTexture(nil, "ARTWORK", nil, 2)
    c.bar:SetColorTexture(b.COLOR[1], b.COLOR[2], b.COLOR[3], b.COLOR[4])
    c.bar:SetHeight(b.H)
    c.bar:SetPoint("BOTTOMLEFT", 1, 1)
    c.gbtn = CreateFrame("Button", nil, c)
    c.gbtn:SetPoint("TOPLEFT", 1, P.CARD_GUILD_Y)
    c.gbtn:SetPoint("BOTTOMRIGHT", -1, 1)
    c.gbtn.hover = c.gbtn:CreateTexture(nil, "HIGHLIGHT")
    c.gbtn.hover:SetAllPoints()
    c.gbtn.hover:SetColorTexture(1, 1, 1, P.CARD_HOVER)
    c.gbtn:RegisterForClicks("LeftButtonUp")
    c.gbtn:SetScript("OnClick", function(self)
        local g = self:GetParent().entry and self:GetParent().entry.guild
        if g then g.open() end
    end)
    c.gbtn:SetScript("OnEnter", function(self)
        local entry = self:GetParent().entry
        if not (GameTooltip and entry and entry.guild) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L["%s in der Gilde"]:format(entry.name), 1, 0.82, 0)
        for i, line in ipairs(entry.guild.tip) do
            if i == #entry.guild.tip then
                GameTooltip:AddLine(line, 0.6, 0.6, 0.6, true)
            else
                GameTooltip:AddLine(line, 1, 1, 1, true)
            end
        end
        GameTooltip:Show()
    end)
    c.gbtn:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    c.glines = {}
    c.glines[1] = W.Text(c.gbtn, P.CARD_SUB_FONT, 10)
    c.glines[1]:SetPoint("TOPLEFT", c, "TOPLEFT", P.CARD_TEXT_X, P.CARD_GUILD_LINE_Y)
    c.gbtn:Hide()
    -- an own profession: what one can learn now, and the way to the next rank (D-284)
    c.todo = W.Text(c, P.CARD_SUB_FONT, 10)
    c.todo:SetPoint("TOPLEFT", P.CARD_TEXT_X, P.CARD_TODO_Y)
    c.todo:Hide()
    c.level = W.Link(c, L["Leveln"], function(self)
        local entry = self:GetParent().entry
        if entry and entry.level then entry.level() end
    end)
    W.FitChip(c.level)
    c.level:SetPoint("RIGHT", -P.CARD_PAD, 0)
    W.Tooltip(c.level, L["Leveln"], L["Zeigt Schritt für Schritt den günstigsten Weg zum nächsten Rang, mit Lehrern und Einkaufsliste."])
    c.level:Hide()
    c:RegisterForClicks("LeftButtonUp")
    c:SetScript("OnClick", function(self) if self.entry and self.entry.open then self.entry.open() end end)
    c:SetScript("OnEnter", cardTooltip)
    c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    ov.cards[#ov.cards + 1] = c
    return c
end

local function newHead(ov)
    local h = CreateFrame("Frame", nil, ov.child)
    h:SetHeight(P.SEC_H)
    h.text = W.Text(h, T.FONT.title)
    h.text:SetPoint("LEFT", T.LAYOUT.TEXT_X, 0)
    local t = h:CreateTexture(nil, "ARTWORK")
    t:SetHeight(1)
    t:SetColorTexture(1, 1, 1, 1)
    local g, a = W.GOLD, P.SEC_LINE_A
    local ok = t.SetGradient and CreateColor and pcall(t.SetGradient, t, "HORIZONTAL",
        CreateColor(g[1], g[2], g[3], a), CreateColor(g[1], g[2], g[3], 0))
    if not ok then t:SetColorTexture(g[1], g[2], g[3], a / 2) end
    t:SetPoint("LEFT", h.text, "RIGHT", P.SEC_LINE_GAP, 0)
    t:SetPoint("RIGHT", h, "RIGHT", 0, 0)
    h.line = t
    ov.heads[#ov.heads + 1] = h
    return h
end

-- Places the sections at the page's width (D-71): cards in as many columns of at least CARD_MIN_W as fit (CARD_COLS_MIN..CARD_COLS_MAX), the wide ones WIDE_COLS.
local function layoutOverview(ov)
    local width = (T.PAGE_W_NOW or T.PAGE_W) - T.SCROLL_ROOM
    ov.child:SetWidth(width)
    local y, nCards, nHeads = 0, 0, 0
    local shownTrainers = false
    ov.none:Hide()
    ov.guildY = nil
    for si, sec in ipairs(ov.secs or {}) do
        if si > 1 then y = y - P.SEC_GAP end
        nHeads = nHeads + 1
        local h = ov.heads[nHeads] or newHead(ov)
        h.text:SetText(sec.title)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", ov.child, "TOPLEFT", 0, y)
        h:SetPoint("TOPRIGHT", ov.child, "TOPRIGHT", 0, y)
        h:Show()
        y = y - P.SEC_H
        if #sec.cards == 0 and sec.none then
            ov.none:SetText(sec.none)
            ov.none:ClearAllPoints()
            ov.none:SetPoint("TOPLEFT", ov.child, "TOPLEFT", T.LAYOUT.TEXT_X, y)
            ov.none:Show()
            y = y - T.LAYOUT.LINE_H
        end
        if sec.guild then ov.guildY = -(y + P.SEC_H) end
        -- cards with the guild's lines (F-233) are wider: fewer columns
        local minW = sec.guild and P.CARD_GUILD_MIN_W or P.CARD_MIN_W
        local cols = (sec.wide or sec.own) and P.WIDE_COLS or math.max(sec.guild and P.CARD_GUILD_COLS_MIN or P.CARD_COLS_MIN,
            math.min(P.CARD_COLS_MAX, math.floor((width + P.CARD_GAP) / (minW + P.CARD_GAP))))
        local cw = math.floor((width - (cols - 1) * P.CARD_GAP) / cols)
        local items = {}
        for _, e in ipairs(sec.cards) do
            nCards = nCards + 1
            local c = ov.cards[nCards] or newCard(ov)
            c.entry = e
            c:SetWidth(cw)
            setArt(c.icon, e.icon)
            c.level:SetShown(e.level ~= nil)
            local tw = cw - P.CARD_TEXT_X - P.CARD_PAD - (e.level and (c.level:GetWidth() + P.CARD_PAD) or 0)
            c.name:SetWidth(tw)
            c.sub:SetWidth(tw)
            c.name:SetText(e.name)
            c.sub:SetText(e.sub)
            -- a narrow card: the short form, the whole line in the tooltip
            if e.short and (c.sub:GetStringWidth() or 0) > tw then c.sub:SetText(e.short) end
            c:SetHeight(e.guild and P.CARD_GUILD_H or e.todo and P.CARD_OWN_H or P.CARD_H)
            c.todo:SetShown(e.todo ~= nil)
            c.todo:SetWidth(tw)
            c.todo:SetText(e.todo or "")
            c.barBg:SetShown(e.part ~= nil)
            c.bar:SetShown((e.part or 0) > 0)
            c.bar:SetWidth(math.max(1, math.floor((cw - 2) * (e.part or 0) + 0.5)))
            c.gbtn:SetShown(e.guild ~= nil)
            for i, fs in ipairs(c.glines) do
                local pair = e.guild and e.guild.lines[i]
                fs:SetWidth(tw)
                fs:SetText(pair and pair[1] or "")
                if pair and pair[2] and (fs:GetStringWidth() or 0) > tw then fs:SetText(pair[2]) end
            end
            c:Show()
            items[#items + 1] = c
        end
        if #items > 0 then y = W.Grid(ov.child, items, cols, P.CARD_GAP, P.CARD_GAP, 0, y) end
        if sec.trainers then
            local tl, nCols = ov.trainers, P.TRAINER_COLS
            local rows = {}
            for i, e in ipairs(sec.trainers) do
                local r = math.floor((i - 1) / nCols) + 1
                rows[r] = rows[r] or {}
                rows[r][#rows[r] + 1] = e
            end
            ov.trainerW = math.floor(width / nCols)
            tl:ClearAllPoints()
            tl:SetPoint("TOPLEFT", ov.child, "TOPLEFT", 0, y)
            tl:SetWidth(width)
            tl:Fit(#rows)
            tl:SetItems(rows)
            tl:Show()
            shownTrainers = true
            y = y - #rows * P.TRAINER_H
        end
    end
    if not shownTrainers then ov.trainers:Hide() end
    for i = nCards + 1, #ov.cards do ov.cards[i]:Hide() end
    for i = nHeads + 1, #ov.heads do ov.heads[i]:Hide() end
    ov.child:SetHeight(math.max(1, -y))
end

-- "Nächste Lehrer": a framed table of TRAINER_COLS cells a row (no list bar, so cells may end in the client's ellipsis) with a map button (ns.MapSetPoint, D-62).
local function hasFile(path) return not (GetFileIDFromPath and GetFileIDFromPath(path) == nil) end

local trainerWhere = npcPlace

local function fillTrainers(r, cells)
    local cw = r.ov.trainerW or 190
    local tw = cw - P.TRAINER_TEXT_X - P.TRAINER_BTN - 2 * P.TRAINER_PAD
    for k, c in ipairs(r.cells) do
        local e = cells[k]
        c.entry = e
        if e then
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", r, "TOPLEFT", (k - 1) * cw, 0)
            c:SetSize(cw, P.TRAINER_H - 1)
            setArt(c.icon, profIcon(e.skill))
            c.name:SetWidth(tw)
            c.who:SetWidth(tw)
            c.name:SetText(Pr.Name(e.skill))
            c.who:SetText(trainerWhere(e.npc))
            c:Show()
        else
            c:Hide()
        end
    end
end

trainerTable = function(ov)
    local tl = W.List(ov.child, 1, P.TRAINER_H, function(r)
        r.ov = ov
        r.cells = {}
        for k = 1, P.TRAINER_COLS do
            local c = CreateFrame("Frame", nil, r)
            c.icon = c:CreateTexture(nil, "ARTWORK")
            c.icon:SetSize(P.TRAINER_ICON, P.TRAINER_ICON)
            c.icon:SetPoint("LEFT", P.TRAINER_PAD, 0)
            c.name = W.Text(c, T.FONT.head, 10)
            c.name:SetPoint("TOPLEFT", P.TRAINER_TEXT_X, P.TRAINER_NAME_Y)
            c.who = W.Text(c, T.FONT.hint, 10)
            c.who:SetPoint("TOPLEFT", P.TRAINER_TEXT_X, P.TRAINER_LINE_Y)
            c.go = W.IconButton(c, P.TRAINER_BTN, hasFile(P.MAP_ART) and { file = P.MAP_ART } or {}, function(self)
                local e = self:GetParent().entry
                if not e or not ns.MapSetPoint then return end
                local ok, why = ns.MapSetPoint(e.npc.point, e.npc.name or Pr.Name(e.skill))
                if not ok and why then ns.msg(why) end
            end, "»")
            c.go:SetPoint("RIGHT", -P.TRAINER_PAD, 0)
            W.Tooltip(c.go, L["Wegpunkt"], function(self)
                local e = self:GetParent().entry
                if not e then return "" end
                local p = e.npc.point
                local cap = Route.DEFAULT_CAPS[e.npc.tier or 0]
                return L["Setzt den Wegpunkt zu %s (%d, %d)."]:format(trainerWhere(e.npc), math.floor(p.x * 100 + 0.5),
                    math.floor(p.y * 100 + 0.5)) .. (cap and " " .. L["Er lehrt bis Rang %d."]:format(cap) or "")
            end)
            r.cells[k] = c
        end
    end, fillTrainers, { bar = false })
    tl:EnableMouseWheel(false)
    local e = P.TRAINER_EDGE
    W.Border(tl, e[1], e[2], e[3], e[4])
    tl:Hide()
    return tl
end

-- F-262: "Gilde abfragen" in the overview's head row, in a guild only; the page follows its wait while shown.
local followScan = W.RefreshWhileShown(function()
    return page ~= nil and page:IsShown() and page.ovView ~= nil and page.ovView:IsShown()
end, 20)
local function fillScan(ov)
    local g = inGuild()
    ov.scan:SetShown(g)
    if g then
        local left, queued = Cr.ScanWait()
        if queued then
            ov.scan:SetText(L["Frage wartet"])
        elseif left > 0 then
            ov.scan:SetText(L["Gilde abfragen (%d Min.)"]:format(math.ceil(left / 60)))
        else
            ov.scan:SetText(L["Gilde abfragen"])
        end
        W.FitChip(ov.scan)
        ov.scan:SetEnabled(ns.Get("crafters.share") and not queued and left == 0 and true or false)
        if queued or left > 0 then followScan() end
    end
    ov:Place(1, { { ov.intro, fill = true } }, { ov.scan }, { shown = true })
end

local function buildOverview(f)
    local ov = W.Page(f, { view = true, top = 0 })
    ov:Bands({ "row" })
    ov.intro = W.Text(ov, T.FONT.hint)
    ov.intro:SetText(L["Wähle einen Beruf: seine Rezepte, wo du sie lernst, Reagenzien und wer in der Gilde sie kann."])
    -- F-262: at most every 30 minutes (Crafters.lua)
    ov.scan = W.Button(ov, L["Gilde abfragen"], nil, function() Cr.AskGuild() end)
    W.FitChip(ov.scan)
    W.Tooltip(ov.scan, L["Gilde abfragen"], function()
        local text = L["Fragt alle Gildenmitglieder mit Amisia nach ihren Rezepten; die Antworten kommen in der nächsten Minute. Höchstens alle 30 Minuten. Wer Amisia nicht hat, bleibt unsichtbar: kein Addon kann fremde Berufe lesen."]
        local left, queued = Cr.ScanWait()
        if not ns.Get("crafters.share") then
            text = text .. "\n\n" .. L["Geht nur, wenn du deine Rezepte teilst (Einstellungen, Hersteller der Gilde)."]
        elseif queued then
            text = text .. "\n\n" .. L["Die Frage geht, sobald Amisia wieder senden darf (nicht in Instanzen)."]
        elseif left > 0 then
            text = text .. "\n\n" .. L["Wieder möglich in %d Min."]:format(math.ceil(left / 60))
        end
        return text
    end)
    ov:Place(1, { { ov.intro, fill = true } }, { ov.scan })
    ov.scroll = CreateFrame("ScrollFrame", nil, ov)
    ov.scroll:SetPoint("TOPLEFT", 0, ov.top)
    ov.scroll:SetPoint("BOTTOMRIGHT", -T.SCROLL_ROOM, 0)
    ov.child = CreateFrame("Frame", nil, ov.scroll)
    ov.child:SetSize(T.PAGE_W - T.SCROLL_ROOM, 10)
    ov.scroll:SetScrollChild(ov.child)
    W.Scroll(ov.scroll, ov)
    ov.cards, ov.heads = {}, {}
    ov.trainers = trainerTable(ov)
    ov.none = W.Text(ov.child, T.FONT.hint)
    ov.none:Hide()
    W.FollowWidth(ov, function() if ov:IsShown() then layoutOverview(ov) end end)
    ov:Hide()
    return ov
end

local function dataLine(f)
    local d = ns.Data("PROFESSIONS")
    f.data:SetText(L["Berufsdaten vom %s (Client %s) · Namen aus dem Client."]:format(d and d.built or "?", d and d.client or "?"))
end

local function choose(e)
    if not e or e.head or not page then return end
    local k = e.camp and e.camp.item or e.recipe.spell
    state().sel[page.shownKey or tostring(page.shownView)] = k
    page.selected = e
    page.list:Redraw()
    showRecipe(page, e)
end

local function linkOf(e)
    if e.camp then
        local _, _, link = Pr.ItemInfo(e.camp.item)
        return link
    end
    local r = e.recipe
    if r.item > 0 then
        local _, _, link = Pr.ItemInfo(r.item)
        if link then return link end
    end
    return C_Spell and C_Spell.GetSpellLink and ns.Plain(C_Spell.GetSpellLink(r.spell)) or nil
end

local function entryTooltip(owner, e)
    if not e or e.head or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local item = e.camp and e.camp.item or (e.recipe.item > 0 and e.recipe.item) or nil
    if item and GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(item)
    elseif item then
        GameTooltip:SetHyperlink("item:" .. item)
    elseif GameTooltip.SetSpellByID then
        GameTooltip:SetSpellByID(e.recipe.spell)
    else
        GameTooltip:SetText(e.name or "")
    end
    if e.mats then
        GameTooltip:AddLine(" ")
        for _, m in ipairs(e.mats) do
            GameTooltip:AddLine(L["Je Herstellung: %dx %s"]:format(m[2], itemName(m[1])), 1, 0.82, 0)
        end
        local makers = Cr.ForSpell(e.recipe.spell)
        GameTooltip:AddLine(#makers > 0 and L["Hergestellt von: %s"]:format(Cr.Text(makers, 8))
            or L["Hergestellt von: niemand aus der Gilde bekannt"], 0.85, 0.85, 0.85, true)
    end
    GameTooltip:Show()
end

local function insertLink(link)
    if not link then return end
    if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
        ChatFrameUtil.InsertLink(link)
    elseif type(ChatEdit_InsertLink) == "function" then
        ChatEdit_InsertLink(link)
    end
end

-- A filter as a dropdown (W.Picker) whose field reads "<filter>: <entry>", as wide as its widest entry needs.
local function filterPicker(parent, fmt, values, onPick)
    local p = W.Picker(parent, nil, onPick)
    local set = p.SetValue
    function p:SetValue(v)
        set(self, v)
        self.label:SetText(fmt:format(SHORT[v] or entryText(self.values, v)))
    end
    function p:Fit(list)
        self:SetValues(list)
        local widest = 0
        for _, e in ipairs(list) do
            self.label:SetText(fmt:format(SHORT[e.value] or e.text))
            widest = math.max(widest, self.label:GetStringWidth() or 0)
        end
        self:SetWidth(math.ceil(widest) + T.TEXT_INSET + T.PICKER.ARROW_ROOM)
        self:SetValue(self.current or list[1].value)
    end
    p:Fit(values)
    p:SetValue(values[1].value)
    return p
end

local function guildValues(has, none)
    return { { value = "all", text = L["Alle"] }, { value = "has", text = L["Kann jemand (%d)"]:format(has) },
        { value = "none", text = L["Kann niemand (%d)"]:format(none) } }
end

-- The filter menu's flyout: Bekannt and Quelle in the first row, Gilde and Lernbar in the second (F-233).
local function layoutFilters(f)
    local w1 = W.Row(f.filters, { f.known, f.source }, T.LAYOUT.ITEM_GAP, P.FLY_PAD, -P.FLY_PAD)
    local w2 = W.Row(f.filters, { f.guild, f.learn }, T.LAYOUT.ITEM_GAP, P.FLY_PAD, -(P.FLY_PAD + T.LAYOUT.ROW_H + T.LAYOUT.GAP))
    f.filters:SetSize(math.max(w1, w2) + P.FLY_PAD, 2 * T.LAYOUT.ROW_H + T.LAYOUT.GAP + 2 * P.FLY_PAD)
end

local function fillQueue(r, e)
    r.iconFrame.icon:SetTexture(entryIcon(e.recipe.item, e.recipe.spell))
    ringColor(r.iconFrame, e.recipe.item)
    local name = e.recipe.item > 0 and itemText(e.recipe.item, Pr.RecipeName(e.recipe)) or Pr.RecipeName(e.recipe)
    local now = Pr.Known(e.recipe.spell, e.recipe.skill) == true and Route.Craftable(e.recipe.spell) or nil
    if now then name = name .. " " .. (now >= e.n and GREEN or GREY) .. ("(%d)"):format(now) .. "|r" end
    r.name:SetText(name)
    r.n:SetText(("%dx"):format(e.n))
end

local function fillNeed(r, e)
    r.icon:SetTexture(entryIcon(e.item))
    r.name:SetText(itemText(e.item))
    r.have:SetText(haveText(e.have, e.twinks, e.need))
    local where = sourceText(e)
    if e.kind == "vendor" then
        local npc = nearestVendor(e.vendors)
        if npc and npc.name then where = L["Händler: %s"]:format(npc.name) end
        if e.price then where = where .. " · " .. money(e.price) end
    elseif e.market then
        where = where .. " · ~" .. money(e.market)
    end
    if e.twinks > 0 then where = where .. " · " .. L["Twinks: %d"]:format(e.twinks) end
    r.src:SetText(GREY .. where .. "|r")
end

local function refreshQueue(f)
    local q = Pr.Queue()
    f.qlist:SetItems(q)
    local need, unknown = Pr.QueueNeeds()
    local shop = Route.ShoppingFor(need, nil)
    f.qneed:SetItems(shop)
    local crafts = 0
    for _, e in ipairs(q) do crafts = crafts + e.n end
    f.counts:SetText(L["%d Rezepte, %d Herstellungen"]:format(#q, crafts)
        .. (unknown and (" · " .. L["Reagenzien teils unbekannt"]) or ""))
    f.qempty:SetShown(#q == 0)
    f.clearQueue:SetShown(#q > 0)
    f.orderQueue:SetShown(hasOrders() and #q > 0 and #ns.GuildOrders.Wanted() > 0)
end

local function buildQueue(f, top)
    local qv = W.Page(f, { view = true, top = top })
    f.queueView = qv
    f.qlist = qv:List(P.ROWS, P.ROW_H, function(r)
        local e = P.ROW_EDGE
        W.Border(r, e[1], e[2], e[3], e[4])
        r.iconFrame = roundFrame(r, P.ROW_ICON, P.ROW_ICON_X)
        r.del = W.Link(r, L["Entfernen"], function(self)
            if Pr.queueMoved and GetTime() - Pr.queueMoved < P.OUT_WAIT then return end
            local it = self:GetParent().item
            if it then
                Pr.QueueRemove(it.recipe.spell)
                ns.Refresh()
            end
        end)
        W.FitChip(r.del)
        r.del:SetPoint("RIGHT", -T.LAYOUT.TEXT_X + T.TAB_PAD, 0)
        r.n = W.Text(r, T.FONT.text, P.QUEUE_N_W)
        r.n:SetJustifyH("RIGHT")
        r.n:SetPoint("RIGHT", r.del, "LEFT", -T.LAYOUT.ITEM_GAP, 0)
        r.name = W.Text(r, T.FONT.text)
        r.name:SetPoint("LEFT", P.ROW_TEXT_X, 0)
        r.name:SetPoint("RIGHT", r.n, "LEFT", -T.LAYOUT.ITEM_GAP, 0)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self)
            local it = self.item
            if it and ns.ShowRecipe then ns.ShowRecipe(it.recipe.skill, it.recipe.spell) end
        end)
        r:SetScript("OnEnter", function(self) if self.item then entryTooltip(self, self.item) end end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillQueue, { fill = true, width = P.LIST_W })
    f.qempty = qv:Empty(P.LIST_W - 10, f.qlist)
    f.qempty:Set(L["Die Herstellliste ist leer"], L["Im Rezept die Anzahl wählen, dann \"+ Liste\"."])
    f.qneed = qv:List(P.ROWS, P.NEED_H, function(r)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(P.RD_REAG_ICON, P.RD_REAG_ICON)
        r.icon:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X, P.LINE1_Y)
        r.have = W.Text(r, T.FONT.text, P.NEED_HAVE_W)
        r.have:SetJustifyH("RIGHT")
        r.have:SetPoint("TOPRIGHT", -T.LAYOUT.TEXT_X, P.LINE1_Y)
        r.name = W.Text(r, T.FONT.text)
        r.name:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X + P.RD_REAG_ICON + 4, P.LINE1_Y)
        r.name:SetPoint("RIGHT", r.have, "LEFT", -4, 0)
        r.src = W.Text(r, T.FONT.hint)
        r.src:SetPoint("TOPLEFT", T.LAYOUT.TEXT_X + P.RD_REAG_ICON + 4, P.LINE2_Y)
        r.src:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self) if self.item then whereMenu(self, self.item.item) end end)
        r:SetScript("OnEnter", function(self) shopTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillNeed, { fill = true, x = P.DETAIL_X })
    qv:Hide()
    return qv
end

local function favList()
    local ranks = {}
    for _, p in ipairs(Pr.Own()) do ranks[p.skill] = p.rank end
    local out = {}
    local function entry(r)
        local known = Pr.Known(r.spell, r.skill)
        return { recipe = r, name = Pr.RecipeName(r), known = known, color = Pr.Difficulty(r, ranks[r.skill], known) }
    end
    for _, r in ipairs(Pr.Favs()) do out[#out + 1] = entry(r) end
    local favs = #out
    local wishes = Pr.Watches()
    if #wishes > 0 then
        out[#out + 1] = { head = L["Gesucht"] }
        for _, w in ipairs(wishes) do
            local e = entry(w.recipe)
            e.wish = w
            out[#out + 1] = e
        end
    end
    return out, favs, #wishes
end

local MEMBER_WHY = {
    foreign = L["Die Rezeptliste von %s passt nicht zu deinen Berufsdaten; sie wird beim nächsten Austausch neu geholt."],
    nodata = L["Amisias Berufsdaten fehlen die Rezepte dieses Berufs; die Liste von %s lässt sich nicht lesen."],
    none = L["%s teilt für diesen Beruf keine Rezepte."],
    unknown = L["Von %s kennt Amisia keine geteilten Rezepte."],
}
local function memberWhy(v)
    local _, _, why = memberKnown(v)
    return why and MEMBER_WHY[why] and MEMBER_WHY[why]:format(member.name) or nil
end

local function memberHead(v, name)
    local line = ""
    local profs = Cr and Cr.Professions and Cr.Professions()[member.name:lower()]
    for _, p in ipairs(profs or {}) do
        if p.skill == v and ns.MembersProfParts then
            local skill, recipes, age = ns.MembersProfParts(p)
            line = table.concat({ L["Skill: %s"]:format(skill), recipes, age }, " · ")
            local via = Cr.ViaText and Cr.ViaText(p)
            if via then line = line .. " · " .. via end
        end
    end
    return L["%s - Rezepte von %s"]:format(name, member.name), line,
        memberWhy(v) or L["Farben, \"(bekannt)\" und \"Kann ich\" zeigen deinen eigenen Stand."]
end

local function matEmpty(text, mats)
    if not text then
        return L["Tippe den Namen eines Materials oder füge es mit Shift-Klick ein: hier stehen dann alle Rezepte aller Berufe, die es brauchen."]
    end
    local id = ns.ItemID(text)
    local what = id and itemName(id) or ("\"" .. text .. "\"")
    if not id and #mats == 0 and #(text:gsub("%s", "")) < 2 then return L["Mindestens zwei Buchstaben."] end
    return L["Kein Rezept braucht %s."]:format(what)
end

local function fillHead(f, v, m, n, mats)
    local icon, title, line, note, legend = nil, "", "", "", false
    if type(v) == "number" then
        local name = Pr.Name(v)
        local rank, max = Pr.Rank(v)
        local all = #Pr.Recipes(v)
        local known = Pr.KnownCount(v)
        local skill = rank and L["Dein Skill: %d/%d"]:format(rank, max or 0) or L["Nicht erlernt"]
        local recipes = known and L["%d Rezepte, %d bekannt"]:format(all, known) or recipesText(all)
        local prog = rank and m == RECIPES and progressOf(v)
        if prog and prog.ready > 0 then recipes = recipes .. ", " .. L["%d jetzt lernbar"]:format(prog.ready) end
        if prog and prog.find + prog.source > 0 then recipes = recipes .. ", " .. L["%d zu finden"]:format(prog.find + prog.source) end
        if m == MAT then
            icon, title = { file = mats and mats[1] and entryIcon(mats[1]) or Pr.ICON_UNKNOWN }, L["Nach Material"]
            if mats and #mats == 1 then
                line = L["Alle Rezepte aller Berufe, die %s brauchen"]:format(itemText(mats[1]))
            elseif mats and #mats > 1 then
                line = L["Alle Rezepte aller Berufe zu %d Materialien, deren Name passt"]:format(#mats)
            else
                line = L["Alle Rezepte aller Berufe, die ein Material brauchen"]
            end
            note = L["Je Zeile: Beruf, Menge je Herstellung und wer in der Gilde es kann; der gelbe Punkt: du kannst es."]
        elseif m == FAV then
            icon, title = { file = P.STAR_ICON }, L["Favoriten"]
            line = L["%d Favoriten aus allen Berufen · der Stern im Rezept merkt eins vor"]:format(n)
        elseif m == QUEUE then
            icon, title = T.NAV_ICONS.professions, L["Herstellliste"]
            line = L["Was du herstellen willst und alle Reagenzien dafür"]
        elseif member and member.skill == v then
            icon = profIcon(v)
            title, line, note = memberHead(v, name)
        else
            icon, title = profIcon(v), name
            line = skill .. " · " .. recipes
            if rank and not Pr.HasSnapshot(v) then
                note = L["Öffne einmal dein %s-Fenster, um bekannte Rezepte zu markieren."]:format(name)
            else
                -- the estimated learn ranks (F-155): a trainer of the profession tells the real ones
                local guessed = false
                for _, r in ipairs(Pr.Recipes(v)) do if not Pr.LearnExact(r) then guessed = true break end end
                if guessed then note = GREY .. L["Ränge mit \"?\" sind geschätzt. Sprich einmal einen Lehrer an, dann stimmen sie."] .. "|r" end
            end
        end
        legend = m ~= QUEUE
    elseif v == CAMP then
        icon, title, line = MARKS.camp, L["Lager"], L["Lagerobjekte aller Berufe"]
    elseif v == FAVOR then
        icon, title, line = favorIcon(), L["Händlergunst"], L["Rezepte für Gunst und wie du sie bekommst"]
    end
    if icon then setArt(f.headIcon.icon, icon) end
    local spec = type(v) == "number" and m == RECIPES and not (member and member.skill == v) and ns.ProfFavor
        and ns.ProfFavor.HasSpecs(v) or false
    f.specLink:SetShown(spec)
    -- the line stops before the link (only its right end moves)
    f.rank:SetPoint("RIGHT", -T.LAYOUT.TEXT_X - (spec and (f.specLink:GetWidth() + T.LAYOUT.ITEM_GAP) or 0), 0)
    f.title:SetText(title)
    f.rank:SetText(line)
    f.note:SetText(note)
    f.legend:SetShown(legend)
end

local function ownClass(name)
    local a = AmisiaDB and type(AmisiaDB.account) == "table" and type(AmisiaDB.account.chars) == "table" and AmisiaDB.account.chars[name]
    return type(a) == "table" and a.class or nil
end

local function cooldownEntries()
    local PCd = ns.ProfCooldowns
    local out = {}
    if not PCd then return out, 0, 0 end
    -- F-241
    local nxt = PCd.NextText and PCd.NextText()
    if nxt then out[#out + 1] = { next = nxt, icon = PCd.LineIcon(PCd.Next().spell) } end
    out[#out + 1] = { head = L["Deine Charaktere"] }
    local own = PCd.Own()
    for _, c in ipairs(own) do
        for _, l in ipairs(c.lines) do
            out[#out + 1] = { name = c.name, class = ownClass(c.name), own = true, current = c.current, label = l.label,
                spell = l.spell, at = l.at, group = l.group }
        end
    end
    if #own == 0 then out[#out + 1] = { note = L["Noch keine. Öffne einmal das Berufsfenster eines Charakters mit Transmutation oder Mondstoff."] } end
    local guild, n = PCd.Guild(), 0
    for _, line in ipairs(guild) do
        out[#out + 1] = { head = L["Gilde: %s"]:format(line.label), icon = PCd.LineIcon(line.spell) }
        for _, r in ipairs(line.rows) do
            out[#out + 1] = { name = r.name, class = r.class, online = r.online, label = line.label, spell = r.spell, at = r.at }
            n = n + 1
        end
    end
    if #guild == 0 then
        out[#out + 1] = { head = L["Gilde"] }
        out[#out + 1] = { note = ns.InGuild() and L["Noch hat niemand aus der Gilde mit Amisia eine Abklingzeit geteilt."]
            or L["Du bist in keiner Gilde."] }
    end
    return out, #own, n
end

local function fillCooldown(r, e)
    local PCd = ns.ProfCooldowns
    r.bell:SetShown(e.own == true)
    if e.head or e.note or e.next then
        r.name:SetText(e.head and ((e.icon or "") .. T.LABEL .. e.head .. "|r") or e.next and ((e.icon or "") .. e.next) or (GREY .. e.note .. "|r"))
        r.name:SetWidth((e.note or e.next) and (P.CD_COLS[#P.CD_COLS][2] + P.CD_COLS[#P.CD_COLS][3]) or P.CD_COLS[1][3])
        r.what:SetText("")
        r.state:SetText("")
        r.recipe:SetText("")
        return
    end
    -- F-241: the bell of an own line, dim while its alert is off
    if e.own then r.bell.icon:SetAlpha(PCd and PCd.Muted(e.name, e.group) and P.STAR_OFF or 1) end
    r.name:SetWidth(P.CD_COLS[1][3] - (e.own and (P.STAR + P.BELL_GAP) or 0))
    local name = ns.ClassColored(e.name, e.class)
    if e.current then name = name .. " " .. GREY .. L["(du)"] .. "|r" end
    if not e.own and not e.online then name = name .. " " .. GREY .. L["(offline)"] .. "|r" end
    r.name:SetText(name)
    r.what:SetText((PCd and PCd.LineIcon(e.spell) or "") .. e.label)
    r.state:SetText(PCd and PCd.TimeText(e.at) or "")
    -- F-258: an own line whose recipe lacks something says what
    local miss = e.own and PCd and PCd.MissingText(e.name, e.spell, true)
    r.recipe:SetText(miss and (T.RED .. miss .. "|r") or PCd and (PCd.RecipeIcon(e.spell) .. GREY .. PCd.SpellName(e.spell) .. "|r") or "")
end

local function cooldownTooltip(owner, e)
    if not e or e.head or e.note or e.next or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(e.name)
    GameTooltip:AddLine(("%s: %s"):format(e.label, ns.ProfCooldowns.TimeText(e.at)), 1, 1, 1)
    GameTooltip:AddLine(L["Zuletzt: %s"]:format(ns.ProfCooldowns.RecipeIcon(e.spell) .. ns.ProfCooldowns.SpellName(e.spell)), 1, 1, 1)
    for _, m in ipairs(e.own and ns.ProfCooldowns.Missing(e.name, e.spell) or {}) do
        GameTooltip:AddLine(("%s: %s%d / %d|r"):format(W.ItemIcon(m.item) .. ns.ProfCooldowns.ItemName(m.item), T.RED, m.have, m.need), 1, 1, 1)
    end
    if not e.own then GameTooltip:AddLine(L["Klick: Flüstern oder Einladen"], 0.6, 0.6, 0.6, true) end
    if e.own then
        GameTooltip:AddLine(ns.ProfCooldowns.Muted(e.name, e.group) and L["Hinweis aus. Glocke: wieder melden, wenn es bereit wird."]
            or L["Glocke: nicht mehr melden, wenn es bereit wird."], 0.6, 0.6, 0.6, true)
    end
    GameTooltip:Show()
end

-- F-241: the bell switches its alert (and the login line) off and on
local function cooldownBell(row)
    local e = row and row.item
    if not e or not e.own or not ns.ProfCooldowns then return end
    local PCd = ns.ProfCooldowns
    PCd.SetMuted(e.name, e.group, not PCd.Muted(e.name, e.group))
    ns.Refresh()
end

local function cooldownClick(row)
    local e = row and row.item
    if e and e.own then return cooldownBell(row) end
    if not e or e.head or e.note or e.next or e.own or not ns.MembersMenuEntries then return end
    local entries = ns.MembersMenuEntries({ name = e.name, online = e.online })
    if #entries > 0 then W.Menu(row, entries) end
end

local function refreshCooldowns(f)
    local list, own, guild = cooldownEntries()
    f.cdList:SetItems(list)
    f.cdCounts:SetText((own == 1 and L["1 eigener Charakter"] or L["%d eigene Charaktere"]:format(own)) .. " · "
        .. (guild == 1 and L["1 Eintrag aus der Gilde"] or L["%d Einträge aus der Gilde"]:format(guild)))
end

local function buildCooldowns(f)
    local cv = W.Page(f, { view = true, top = -(T.LAYOUT.ROW_H + T.LAYOUT.GAP) })
    f.cdView = cv
    cv:Bands({ "line" })
    f.cdCounts = cv:Line(1)
    local _, h = cv:Columns(P.CD_COLS)
    h.name:SetText(L["Charakter"])
    h.what:SetText(L["Abklingzeit"])
    h.state:SetText(L["Wieder bereit"])
    h.recipe:SetText(L["Zuletzt hergestellt"])
    f.cdList = cv:List(P.CD_ROWS, P.CD_H, function(r)
        W.Cells(r, P.CD_COLS)
        r.bell = W.IconButton(r, P.STAR, { file = P.BELL_ICON }, function() cooldownBell(r) end, "!")
        r.bell:SetPoint("LEFT", r, "LEFT", P.CD_COLS[1][2] + P.CD_COLS[1][3] - P.STAR, 0)
        W.Tooltip(r.bell, L["Melden, wenn es bereit wird"], function()
            local e = r.item
            return e and ns.ProfCooldowns and ns.ProfCooldowns.Muted(e.name, e.group)
                and L["Aus: kein Hinweis und keine Login-Zeile für diese Abklingzeit. Klick: wieder an."]
                or L["An: Chat, Banner und Ton, sobald es bereit wird. Klick: aus."]
        end)
        r.bell:Hide()
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnClick", function(self) cooldownClick(self) end)
        r:SetScript("OnEnter", function(self) cooldownTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillCooldown, { fill = true })
    cv:Hide()
    return cv
end

local function orderEntries()
    local GO = ns.GuildOrders
    local out = {}
    if not GO then return out, 0, 0, 0 end
    if ns.Get("orders.on") == false then
        out[1] = { note = L["Gildenaufträge sind aus (Einstellungen, Berufe)."] }
        return out, 0, 0, 0
    end
    GO.Check()
    local mine = GO.Mine()
    out[#out + 1] = { head = L["Meine Aufträge"] }
    for _, o in ipairs(mine) do out[#out + 1] = { order = o, mine = true } end
    if #mine == 0 then out[#out + 1] = { note = L["Keine. In den Details eines Rezepts: \"Auftrag stellen\"."] } end
    local forMe, rest = GO.Others()
    out[#out + 1] = { head = L["Für mich herstellbar"] }
    for _, o in ipairs(forMe) do out[#out + 1] = { order = o } end
    if #forMe == 0 then out[#out + 1] = { note = L["Keine Aufträge, die deine Charaktere herstellen können."] } end
    out[#out + 1] = { head = L["Alle offenen"] }
    for _, o in ipairs(rest) do out[#out + 1] = { order = o } end
    if #rest == 0 then
        out[#out + 1] = { note = inGuild() and L["Keine weiteren Aufträge der Gilde."] or L["Du bist in keiner Gilde."] }
    end
    return out, #mine, #forMe, #rest
end

-- The buttons of an order's row: { { label, fn, tip, off } }, the rightmost last.
local function orderActions(e)
    local GO, o = ns.GuildOrders, e.order
    local acts = {}
    if e.mine then
        if o.state == "D" then
            acts[#acts + 1] = { L["Erhalten"], function() return GO.Received(o.id) end,
                L["Du hast es bekommen: der Auftrag ist bei allen weg."] }
        end
        acts[#acts + 1] = { L["Zurückziehen"], function() return GO.Withdraw(o.id) end,
            L["Nimmt den Auftrag zurück; er ist bei allen weg."] }
        return acts
    end
    if GO.IsMine(o.by) then
        if o.state == "T" then
            acts[#acts + 1] = { L["Fertig"], function() return GO.Done(o.sender, o.id) end,
                L["Sagt %s, dass es fertig ist. Übergeben (Handel oder Post) wird im Spiel."]:format(o.sender), not o.online }
        end
        acts[#acts + 1] = { L["Abgeben"], function() return GO.GiveBack(o.sender, o.id) end,
            L["Gibt den Auftrag frei; ein anderer Hersteller kann ihn annehmen."], not o.online }
    elseif o.state == "O" and o.crafter then
        local pending = GO.Asked(o.sender, o.id) == "T"
        acts[#acts + 1] = { pending and L["Angefragt"] or L["Annehmen"], function() return GO.Accept(o.sender, o.id) end,
            pending and L["Wartet auf die Antwort von %s."]:format(o.sender)
            or L["Sagt %s, dass du es herstellst (der erste gewinnt)."]:format(o.sender)
                .. (not ns.SameName(o.crafter, ns.UnitFullName("player") or "")
                    and (" " .. L["Das Rezept kann %s: nimm den Auftrag mit diesem Charakter an, nur er kann ihn fertig melden."]:format(o.crafter)) or ""),
            pending or not o.online }
    end
    for _, a in ipairs(acts) do
        if a[4] and not o.online then a[3] = L["%s ist offline."]:format(o.sender) end
    end
    if GO.MayDelete() then
        table.insert(acts, 1, { L["Löschen"], function()
            local text = L["%s von %s löschen? Der Auftrag verschwindet bei allen in der Gilde, und %s liest, dass du es warst."]:format(
                GO.What(o), o.sender, o.sender)
            if o.by then text = text .. " " .. L["Angenommen hat ihn %s."]:format(o.by) end
            W.Confirm(L["Auftrag löschen"], text, L["Löschen"], function()
                local ok, why = GO.Delete(o.sender, o.id)
                if not ok and why then ns.msg(why) end
                ns.Refresh()
            end)
            return true
        end, L["Offiziere: löscht den Auftrag bei allen in der Gilde, nach einer Rückfrage."] })
    end
    return acts
end

local function orderLine(e)
    local GO, o = ns.GuildOrders, e.order
    local parts = {}
    if e.mine then
        parts[#parts + 1] = GO.StateText(o)
    else
        local who = L["von %s"]:format(ns.ClassColored(o.sender, o.class) .. GREY)
        if not o.online then who = who .. " " .. L["(offline, zuletzt gehört %s)"]:format(GO.AgeText(o.seen)) end
        if o.via then who = who .. " " .. L["laut %s##Auftrag"]:format(o.via) end
        parts[#parts + 1] = who
        if o.gain and GAIN_WORDS[o.gain] then parts[#parts + 1] = color(Pr.COLORS[o.gain], GAIN_WORDS[o.gain]) .. GREY end
        if o.state ~= "O" then
            local taken = GO.Asked(o.sender, o.id) == "T" and not GO.IsMine(o.by)
            parts[#parts + 1] = taken and L["schon angenommen von %s"]:format(o.by or "?") or GO.StateText(o)
        end
    end
    parts[#parts + 1] = GO.AgeText(o.at)
    parts[#parts + 1] = GO.MatText(o, e.mine)
    if o.note then parts[#parts + 1] = L["Notiz: \"%s\""]:format(o.note) end
    if not e.mine and o.crafter and not ns.SameName(o.crafter, ns.UnitFullName("player") or "") then
        parts[#parts + 1] = L["kann: %s"]:format(o.crafter)
    end
    return GREY .. table.concat(parts, " · ") .. "|r"
end

local function orderClick(row, i)
    local acts = row.acts
    local a = acts and acts[i]
    if not a or a[4] then return end
    local ok, why = a[2]()
    if not ok and why then ns.msg(why) end
    ns.Refresh()
end

local function isFocus(e)
    local o = orderFocus and e.order
    return o ~= nil and not e.mine and o.id == orderFocus.id and ns.SameName(o.sender, orderFocus.sender)
end

local function fillOrder(r, e)
    r.acts = nil
    r.sel:SetShown(isFocus(e))
    r.can:SetShown(e.order ~= nil and not e.mine and e.order.crafter ~= nil and e.order.state == "O")
    local plain = e.head or e.note
    r.head:SetShown(plain ~= nil)
    r.iconFrame:SetShown(not plain)
    r.what:SetShown(not plain)
    r.line:SetShown(not plain)
    for _, b in ipairs(r.links) do b:Hide() end
    if plain then
        r.head:SetText(e.head and (T.LABEL .. e.head .. "|r") or (GREY .. e.note .. "|r"))
        return
    end
    local GO, o = ns.GuildOrders, e.order
    local item = GO.ItemOf(o)
    r.iconFrame.icon:SetTexture(entryIcon(item, o.spell))
    ringColor(r.iconFrame, item)
    r.what:SetText(("%dx %s"):format(o.n, item > 0 and itemText(item, Pr.SpellName(o.spell)) or (Pr.SpellName(o.spell) or ("#" .. o.spell))))
    r.line:SetText(orderLine(e))
    local acts = orderActions(e)
    r.acts = acts
    for i, a in ipairs(acts) do
        local b = r.links[#r.links - #acts + i]   -- the last one at the right edge
        b.index = i
        b:SetText(a[1])
        W.FitChip(b)
        if a[4] then b:Disable() else b:Enable() end
        b:Show()
    end
end

local function orderTooltip(owner, e)
    if not e or not e.order or not GameTooltip then return end
    local GO, o = ns.GuildOrders, e.order
    GameTooltip:SetOwner(owner, "ANCHOR_CURSOR_RIGHT", P.ORDER_TIP_X, 0)   -- at the mouse: the row is as wide as the page
    GameTooltip:SetText(GO.What(o))
    GameTooltip:AddLine(orderLine(e), 1, 1, 1, true)
    -- F-381: whether one can make it (this character, else another own one), then who else of the guild, online first and green
    local own = GO.Crafter(o.spell)
    local me = own and ns.SameName(own, ns.UnitFullName("player") or "")
    GameTooltip:AddLine(me and (T.GREEN .. L["Du kannst es herstellen."] .. "|r")
        or own and (T.GREEN .. L["Dein Charakter %s kann es herstellen."]:format(own) .. "|r")
        or (T.RED .. L["Du kannst es nicht herstellen."] .. "|r"), 1, 1, 1, true)
    local makers = {}
    for _, c in ipairs(Cr.ForSpell(o.spell)) do
        if not c.own then makers[#makers + 1] = c end
    end
    GameTooltip:AddLine(#makers > 0 and L["In der Gilde kann es: %s"]:format(Cr.Text(makers, P.ORDER_MAKERS, true))
        or own and L["Sonst kann es niemand aus der Gilde, soweit bekannt."]
        or L["Niemand aus der Gilde kann es, soweit bekannt."], 0.85, 0.85, 0.85, true)
    GameTooltip:AddLine(L["Klick: das Rezept mit seinen Reagenzien."], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function refreshOrders(f)
    local list, mine, forMe, rest = orderEntries()
    if orderJump then
        orderJump = false
        for i, e in ipairs(list) do
            if isFocus(e) then f.orList.offset = i - 1 end   -- SetItems keeps it within the list
        end
    end
    f.orList:SetItems(list)
    f.orCounts:SetText(L["%d eigene · %d für dich · %d weitere"]:format(mine, forMe, rest))
end

local function buildOrders(f)
    local ov = W.Page(f, { view = true, top = -(T.LAYOUT.ROW_H + T.LAYOUT.GAP) })
    f.orView = ov
    ov:Bands({ "line" })
    f.orCounts = ov:Line(1)
    f.orList = ov:List(P.ORDER_ROWS, P.ORDER_H, function(r)
        r.can = W.Flat(r, P.ORDER_CAN[1], P.ORDER_CAN[2], P.ORDER_CAN[3], P.ORDER_CAN[4], "BORDER")   -- one can make it (F-382)
        r.sel = W.SelectBar(r)
        r.iconFrame = roundFrame(r, P.ROW_ICON, P.ROW_ICON_X)
        r.a2 = W.Link(r, "", function(self) orderClick(self:GetParent(), self.index) end)
        r.a2:SetPoint("RIGHT", -T.LAYOUT.TEXT_X + T.TAB_PAD, 0)
        r.a1 = W.Link(r, "", function(self) orderClick(self:GetParent(), self.index) end)
        r.a1:SetPoint("RIGHT", r.a2, "LEFT", -P.ORDER_ACT_GAP, 0)
        r.a0 = W.Link(r, "", function(self) orderClick(self:GetParent(), self.index) end)
        r.a0:SetPoint("RIGHT", r.a1, "LEFT", -P.ORDER_ACT_GAP, 0)
        r.links = { r.a0, r.a1, r.a2 }
        for _, b in ipairs(r.links) do
            W.Tooltip(b, L["Gildenauftrag"], function()
                local a = r.acts and r.acts[b.index]
                return a and a[3] or ""
            end)
            b:Hide()
        end
        r.what = W.Text(r, T.FONT.text)
        r.what:SetPoint("TOPLEFT", P.ROW_TEXT_X, P.ROW_LINE1_Y)
        r.what:SetPoint("RIGHT", -P.ORDER_ACT_W, 0)
        r.line = W.Text(r, T.FONT.hint)
        r.line:SetPoint("TOPLEFT", P.ROW_TEXT_X, P.ROW_LINE2_Y)
        r.line:SetPoint("RIGHT", -P.ORDER_ACT_W, 0)
        r.head = W.Text(r, T.FONT.text)
        r.head:SetPoint("LEFT", T.LAYOUT.TEXT_X, 0)
        r.head:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self)
            local o = self.item and self.item.order
            local rec = o and Pr.Recipe(o.spell)
            if rec and ns.ShowRecipe then ns.ShowRecipe(rec.skill, rec.spell) end
        end)
        r:SetScript("OnEnter", function(self) orderTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillOrder, { fill = true })
    ov:Hide()
    return ov
end

-- Kisten, Handwerksaufträge, specialisations (F-345, Gear/ProfFavor.lua): one list of heads and rows; a click sets the waypoint; a writ's "Rezept" opens the recipe
local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local DONE_ICON = "Interface\\GossipFrame\\ActiveQuestIcon"

local function needText(item, n, have)
    return ("%dx %s %s(%d)|r"):format(n, itemName(item), have >= n and GREEN or T.RED, have)
end

local function npcWhere(npc, pt)
    local PF = ns.ProfFavor
    local text = PF and PF.NpcText(npc)
    if text then return text end
    return pt and Pr.ZoneName(pt.map) or L["Ort unbekannt"]
end

local function crateEntries()
    local PF = ns.ProfFavor
    local out = {}
    local intro = PF.Intro()
    local open = 0
    for _, q in ipairs(intro) do if not q.done then open = open + 1 end end
    if open > 0 then
        out[#out + 1] = { head = L["Einmalige Quests am Handelsposten"] }
        for _, q in ipairs(intro) do out[#out + 1] = { intro = q } end
    end
    -- the sealed crates once each (several crates of a tier seal into the same one)
    local sealed = PF.Sealed()
    if #sealed > 0 then
        out[#out + 1] = { head = L["Versiegelt: zum Abgeben"] }
        for _, x in ipairs(sealed) do out[#out + 1] = { sealed = x } end
    end
    local tier
    local crates = PF.Crates()
    local mine = 0
    for _, c in ipairs(crates) do
        local carried = c.have > 0
        if carried then mine = mine + 1 end
        local head = carried and L["In deinen Taschen"] or (PF.TIER[c.tier] or "?")
        if head ~= tier then
            out[#out + 1] = { head = head }
            tier = head
        end
        out[#out + 1] = { crate = c }
    end
    return out, #crates, mine
end

local function writEntries()
    local PF = ns.ProfFavor
    local out, head = {}, nil
    local list = PF.Writs()
    local mine = 0
    for _, w in ipairs(list) do
        local carried = w.have > 0 or w.active
        if carried then mine = mine + 1 end
        local h = carried and L["In deinen Taschen oder angenommen"] or (PF.TIER[w.rank] or "?")
        if h ~= head then
            out[#out + 1] = { head = h }
            head = h
        end
        out[#out + 1] = { writ = w }
    end
    return out, #list, mine
end

local function specEntries(skill)
    local PF = ns.ProfFavor
    local out = {}
    for _, p in ipairs(PF.Specs(skill)) do
        out[#out + 1] = { path = p }
        for _, q in ipairs(p.quests) do out[#out + 1] = { quest = q, path = p } end
        if #p.unlocks > 0 then out[#out + 1] = { unlocks = p } end
    end
    if #out == 0 then out[1] = { note = L["Dieser Beruf hat keine Spezialisierung."] } end
    return out
end

local function pathState(p)
    local parts = {}
    if p.level > 0 then parts[#parts + 1] = L["ab Stufe %d"]:format(p.level) end
    if p.rank > 0 then parts[#parts + 1] = L["Rang %d"]:format(p.rank) end
    if p.known then
        parts[#parts + 1] = GREEN .. L["gelernt"] .. "|r"
    elseif p.locked then
        parts[#parts + 1] = L["schließt sich mit %s aus"]:format(p.locked.name)
    elseif p.missing then
        parts[#parts + 1] = L["braucht %s"]:format(Pr.SpellName(p.missing) or ("#" .. p.missing))
    end
    return table.concat(parts, " · ")
end

local function favorLines(e)
    local PF = ns.ProfFavor
    if e.sealed then
        local x = e.sealed
        return ("%dx %s · %s"):format(x.n, itemName(x.item), L["%d Gunst"]:format(x.favor * x.n)),
            GREY .. L["abgeben bei %s"]:format(npcWhere(x.npc)) .. "|r", entryIcon(x.item), x.item
    elseif e.intro then
        local q = e.intro
        local name = Pr.QuestName(q.quest)
        if name == L["Quest %d"]:format(q.quest) and q.name ~= "" then name = q.name end
        local l1 = ("%s · %s"):format(name, L["%d Gunst"]:format(q.favor))
        local l2 = q.done and (GREEN .. L["erledigt"] .. "|r") or L["bei %s"]:format(npcWhere(q.npc))
        return l1, GREY .. l2 .. "|r", q.done and DONE_ICON or QUEST_ICON
    elseif e.crate then
        local c = e.crate
        local l1 = itemName(c.item) .. " · " .. L["%d Gunst"]:format(c.favor)
        if c.have > 0 then l1 = l1 .. " · " .. L["%d in den Taschen"]:format(c.have) end
        local parts = {}
        for _, b in ipairs(c.bundles) do parts[#parts + 1] = needText(b.item, b.n, b.have) end
        local l2 = #parts > 0 and table.concat(parts, GREY .. " · |r") or (GREY .. L["Inhalt unbekannt"] .. "|r")
        return l1, l2, entryIcon(c.item), c.item
    elseif e.writ then
        local w = e.writ
        local l1 = needText(w.item, w.n, w.itemHave) .. " · " .. Pr.Name(w.skill)
        if w.have > 0 then l1 = l1 .. " · " .. GREEN .. L["Auftrag in der Tasche"] .. "|r" end
        local parts = { L["Kunde: %s"]:format(npcWhere(w.npc, w.point)) }
        local rep, approx = PF.Rep(w)
        if rep then parts[#parts + 1] = (approx and L["Ruf etwa +%d"] or L["Ruf +%d"]):format(rep) end
        if w.known then
            parts[#parts + 1] = L["du kannst es"]
        else
            local list = PF.Crafters(w)
            if #list > 0 and Cr.Text then parts[#parts + 1] = L["Gilde: %s"]:format(Cr.Text(list, 3)) end
        end
        return l1, GREY .. table.concat(parts, " · ") .. "|r", entryIcon(w.item), w.item
    elseif e.quest then
        local q = e.quest
        local l1 = q.name .. (q.done and (" · " .. GREEN .. L["erledigt"] .. "|r") or q.active and (" · " .. L["angenommen"]) or "")
        local parts = { npcWhere(q.npc, q.point) }
        local bring = {}
        for _, c in ipairs(q.cost) do bring[#bring + 1] = needText(c.item, c.n, c.have) end
        if #bring > 0 then parts[#parts + 1] = L["bring: %s"]:format(table.concat(bring, GREY .. ", |r")) end
        return l1, GREY .. table.concat(parts, " · ") .. "|r", q.done and DONE_ICON or QUEST_ICON
    elseif e.unlocks then
        local names = {}
        for _, sp in ipairs(e.unlocks.unlocks) do names[#names + 1] = Pr.SpellName(sp) or ("#" .. sp) end
        return L["Schaltet %d Rezepte frei"]:format(#names), GREY .. table.concat(names, ", ") .. "|r",
            entryIcon(nil, e.unlocks.spell)
    end
    return "", ""
end

local function favorPoint(e)
    if e.sealed then return e.sealed.npc and e.sealed.npc.point, e.sealed.npc and e.sealed.npc.name end
    if e.intro then return e.intro.npc and e.intro.npc.point, e.intro.npc and e.intro.npc.name end
    if e.crate then return e.crate.npc and e.crate.npc.point, e.crate.npc and e.crate.npc.name end
    if e.writ then return e.writ.point, e.writ.npc and e.writ.npc.name or itemName(e.writ.item) end
    if e.quest then
        local pt = e.quest.npc and e.quest.npc.point or e.quest.point
        return pt, e.quest.npc and e.quest.npc.name or e.quest.name
    end
end

local function favorClick(row)
    local e = row and row.item
    if not e or e.head or e.note or e.path then return end
    if e.unlocks then
        local first = e.unlocks.unlocks[1]
        local rec = first and Pr.Recipe(first)
        if rec and ns.ShowRecipe then ns.ShowRecipe(rec.skill, rec.spell) end
        return
    end
    local pt, label = favorPoint(e)
    if not pt then
        ns.msg(L["Kein bekannter Ort."])
        return
    end
    if ns.MapSetPoint then
        local ok, why = ns.MapSetPoint(pt, label)
        if not ok and why then ns.msg(why) end
    end
end

local function fillFavor(r, e)
    local plain = e.head or e.note or e.path
    r.head:SetShown(plain ~= nil)
    r.iconFrame:SetShown(not plain)
    r.what:SetShown(not plain)
    r.line:SetShown(not plain)
    r.a2:Hide()
    if plain then
        if e.path then
            local p = e.path
            local name = p.locked and (GREY .. p.name .. "|r") or (T.LABEL .. p.name .. "|r")
            r.head:SetText(name .. GREY .. " · " .. pathState(p) .. "|r")
        else
            r.head:SetText(e.head and (T.LABEL .. e.head .. "|r") or (GREY .. e.note .. "|r"))
        end
        return
    end
    local l1, l2, icon, item = favorLines(e)
    r.iconFrame.icon:SetTexture(icon or Pr.ICON_UNKNOWN)
    ringColor(r.iconFrame, item)
    r.what:SetText(l1)
    r.line:SetText(l2)
    if e.writ and e.writ.recipe then
        r.a2:SetText(L["Rezept"])
        W.FitChip(r.a2)
        r.a2:Show()
    end
end

local function favorTooltip(owner, e)
    if not e or e.head or e.note or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if e.path then
        GameTooltip:SetText(e.path.name)
        GameTooltip:AddLine(pathState(e.path), 1, 1, 1, true)
        GameTooltip:Show()
        return
    end
    local l1, l2 = favorLines(e)
    GameTooltip:SetText(l1, 1, 1, 1, 1, true)
    GameTooltip:AddLine(l2, 1, 1, 1, true)
    if e.crate then
        GameTooltip:AddLine(L["Füllen mit einem der Bündel, versiegelt abgeben bei %s."]:format(npcWhere(e.crate.npc)), 0.6, 0.6, 0.6, true)
    end
    GameTooltip:AddLine(e.unlocks and L["Klick: das erste Rezept."] or L["Klick: Wegpunkt."], 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function refreshFavorList(f, v)
    local PF = ns.ProfFavor
    local list
    if v == CRATES then
        local n, mine
        list, n, mine = crateEntries()
        local amount = Pr.FavorAmount()
        f.fvCounts:SetText(L["%d Kisten · %d bei dir"]:format(n, mine) .. (amount and (" · " .. L["Du hast %d Gunst"]:format(amount)) or ""))
    elseif v == WRITS then
        local n, mine
        list, n, mine = writEntries()
        local st = PF.Standing()
        local text = L["%d Handwerksaufträge · %d bei dir"]:format(n, mine)
        if st then
            text = text .. " · " .. ("%s: %s %d/%d"):format(st.name, Pr.STANDING[st.standing] or "?", st.value, st.max)
        end
        f.fvCounts:SetText(text)
    else
        local skill = tonumber(state().skill)
        list = specEntries(skill)
        local rank, max = Pr.Rank(skill)
        f.fvCounts:SetText(L["%s: Spezialisierung"]:format(Pr.Name(skill)) .. (rank and (" · " .. L["Dein Skill: %d/%d"]:format(rank, max or 0)) or ""))
    end
    local key = v == SPECS and (v .. tostring(state().skill)) or v
    if f.fvShown ~= key then f.fvList.offset = 0 end
    f.fvShown = key
    f.fvList:SetItems(list)
end

local function buildFavorList(f)
    local fv = W.Page(f, { view = true, top = -(T.LAYOUT.ROW_H + T.LAYOUT.GAP) })
    f.fvView = fv
    fv:Bands({ "row", "line" })
    f.fvCounts = fv:Line(2)
    local function sw(label, tip, key)
        local t = W.Tab(fv, label, function()
            local s = state()
            chosen()
            s.view = key
            ns.Refresh()
        end)
        W.FitChip(t)
        W.Tooltip(t, label, tip)
        return t
    end
    f.fvRec = sw(L["Rezepte"], L["Die Rezepte für Händlergunst und ihre Händler."], FAVOR)
    f.fvCrates = sw(L["Kisten"], L["Kisten für Händlergunst: womit du sie füllst und wo du sie abgibst."], CRATES)
    f.fvWrits = sw(L["Handwerksaufträge"], L["Handwerksaufträge: was der Kunde will, wo er steht und wer es herstellen kann."], WRITS)
    fv:Place(1, { f.fvRec, f.fvCrates, f.fvWrits }, nil, { shown = true })
    f.fvList = fv:List(P.ORDER_ROWS, P.ORDER_H, function(r)
        r.iconFrame = roundFrame(r, P.ROW_ICON, P.ROW_ICON_X)
        r.a2 = W.Link(r, "", function(self)
            local e = self:GetParent().item
            local rec = e and e.writ and e.writ.recipe
            if rec and ns.ShowRecipe then ns.ShowRecipe(rec.skill, rec.spell) end
        end)
        r.a2:SetPoint("RIGHT", -T.LAYOUT.TEXT_X + T.TAB_PAD, 0)
        W.Tooltip(r.a2, L["Rezept"], L["Öffnet das Rezept mit seinen Reagenzien."])
        r.a2:Hide()
        r.what = W.Text(r, T.FONT.text)
        r.what:SetPoint("TOPLEFT", P.ROW_TEXT_X, P.ROW_LINE1_Y)
        r.what:SetPoint("RIGHT", -P.FAVOR_ACT_W, 0)
        r.line = W.Text(r, T.FONT.hint)
        r.line:SetPoint("TOPLEFT", P.ROW_TEXT_X, P.ROW_LINE2_Y)
        r.line:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
        r.head = W.Text(r, T.FONT.text)
        r.head:SetPoint("LEFT", T.LAYOUT.TEXT_X, 0)
        r.head:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self) favorClick(self) end)
        r:SetScript("OnEnter", function(self) favorTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillFavor, { fill = true })
    fv:Hide()
    return fv
end

-- The head row's tabs: a profession's own (Rezepte, Leveln, Herstellliste, Favoriten) or, in a view that belongs to no profession,
-- those views (Aufträge, Abklingzeiten, Händlergunst, Lager); never both (D-284). right: what hangs at the row's right end.
local function fillTabs(f, v, m, onRoute, right)
    local prof = type(v) == "number" or v == SPECS
    for _, t in ipairs(f.tabs) do t:SetShown(prof) end
    f.tabOrders:SetShown(not prof and hasOrders())
    f.tabCd:SetShown(not prof and hasCooldowns())
    f.tabFavor:SetShown(not prof and hasFavor())
    f.tabCamp:SetShown(not prof and hasCamp())
    f.tabAll:SetOn(type(v) == "number" and m == RECIPES and not member)
    f.tabFav:SetOn(type(v) == "number" and m == FAV)
    f.tabQueue:SetOn(type(v) == "number" and m == QUEUE)
    f.tabRoute:SetOn(onRoute)
    if (type(v) == "number" and Route.Has(v)) or onRoute then f.tabRoute:Enable() else f.tabRoute:Disable() end
    f.tabCd:SetOn(v == COOLDOWNS)
    f.tabOrders:SetOn(v == ORDERS)
    f.tabFavor:SetOn(v == FAVOR or v == CRATES or v == WRITS)
    f.tabCamp:SetOn(v == CAMP)
    f:Place(1, prof and (member and f.backTabs or f.tabRow) or f.moreRow, right, { shown = true })
end

-- The member mode's parts: the chip "Von: Name" and the link "< Gildenmitglieder"; ends the mode when the page shows another view.
local function placeMember(f, v)
    if member and (v ~= member.skill or mode() ~= RECIPES) then member = nil end
    f.memberChip:SetShown(member ~= nil)
    f.back:SetShown(member ~= nil)
    if member then
        f.memberChip.label:SetText(L["Von: %s"]:format(member.name))
        W.FitChip(f.memberChip, nil, P.MEMBER_CHIP_W)
        f.memberChip:SetOn(true)
    end
end

-- Recipes of every profession and who knows them, parsed in slices before the overview counts them (D-247); the plan of a route alike.
local function prepare()
    local v = view()
    progress = {}
    if routeShown(v) then Route.Get(v, state().routeVendor and true or false) end
    if type(v) == "number" and Pr.Rank(v) then progress[v] = Status.Progress(v) or false end
    if v ~= OVERVIEW then return end
    for _, p in ipairs(Pr.Own()) do progress[p.skill] = Status.Progress(p.skill) or false end
    for _, skill in ipairs(Pr.Skills()) do
        Pr.Recipes(skill)
        ns.Pause()
    end
    Cr.Has(0)
    ns.Pause()
    if inGuild() then Cr.GuildProfs() end
end

local function refresh(f)
    local s = state()
    local v = view()
    placeMember(f, v)
    local over = v == OVERVIEW
    f.ovView:SetShown(over)
    f.cdView:SetShown(v == COOLDOWNS)
    f.orView:SetShown(v == ORDERS)
    if v ~= ORDERS then orderFocus = nil end
    f.fvView:SetShown(v == CRATES or v == WRITS or v == SPECS)
    if over then
        for _, w in ipairs(f.chrome) do w:Hide() end
        f.filters:Hide()
        f.shownView = v
        f.ovView.secs = overviewSections()
        layoutOverview(f.ovView)
        local ov = f.ovView
        fillScan(ov)
        if toGuild then
            toGuild = false
            local room = math.max(0, (ov.child:GetHeight() or 0) - (ov.scroll:GetHeight() or 0))
            ov.scroll:SetVerticalScroll(math.min(ov.guildY or 0, room))
        end
        f.hint:SetText(L["Klick auf eine Kachel: die Rezepte des Berufs; \"Leveln\" den Weg zum nächsten Rang. Links in der Leiste stehen deine Berufe oben."])
        dataLine(f)
        return
    end
    if v == COOLDOWNS then
        for _, w in ipairs(f.chrome) do w:Hide() end
        f.filters:Hide()
        fillTabs(f, v, nil, false)
        f.shownView = v
        refreshCooldowns(f)
        f.hint:SetText(L["Abklingzeiten ab einer Stunde, die der Gilde ab 20 Stunden. Amisia liest sie beim Einloggen, beim Öffnen des Berufsfensters und nach dem Herstellen. Klick auf ein Gildenmitglied: Flüstern oder Einladen."])
        dataLine(f)
        return
    end
    if v == ORDERS then
        for _, w in ipairs(f.chrome) do w:Hide() end
        f.filters:Hide()
        fillTabs(f, v, nil, false)
        f.shownView = v
        refreshOrders(f)
        f.hint:SetText(L["Bestellen: im Rezept \"Auftrag stellen\" oder auf der Herstellliste \"Bei der Gilde bestellen\". Übergeben wird im Spiel. Aufträge, die dir Skillpunkte geben, stehen oben."])
        dataLine(f)
        return
    end
    if v == CRATES or v == WRITS or v == SPECS then
        for _, w in ipairs(f.chrome) do w:Hide() end
        f.filters:Hide()
        fillTabs(f, v, nil, false)
        f.shownView = v
        for _, t in ipairs({ f.fvRec, f.fvCrates, f.fvWrits }) do t:SetShown(v ~= SPECS) end
        f.fvCrates:SetOn(v == CRATES)
        f.fvWrits:SetOn(v == WRITS)
        f.fvRec:SetOn(false)
        refreshFavorList(f, v)
        f.hint:SetText(v == SPECS and L["Klick auf eine Quest: Wegpunkt zum Questgeber. Eine Spezialisierung schließt die andere ihrer Wahl aus."]
            or v == CRATES and L["Kisten droppen ab Stufe 10. Füll eine mit einem Bündel und gib sie versiegelt ab. Klick: Wegpunkt zur Abgabe."]
            or L["Handwerksaufträge droppen überall; du brauchst den Beruf nicht. Klick: Wegpunkt zum Kunden, \"Rezept\": das Rezept."])
        dataLine(f)
        return
    end
    if type(v) == "number" then s.skill = v end
    local m = type(v) == "number" and mode() or nil
    local onRoute = routeShown(v)
    -- the mode "route" kept for a profession without a route (gathering, fishing): its recipes
    if m == ROUTE and not onRoute then m = RECIPES end
    fillTabs(f, v, m, onRoute)
    f.routeView:SetShown(onRoute)
    f.queueView:SetShown(m == QUEUE and not onRoute)
    local listed = not onRoute and m ~= QUEUE
    f.list:SetShown(listed)
    f.headBlock:SetShown(not onRoute)
    if onRoute then
        for _, w in ipairs({ f.search, f.filterBtn, f.findRec, f.findMat, f.counts, f.empty, f.reset, f.rd, f.clearQueue, f.orderQueue, f.swRec, f.swCrates, f.swWrits }) do w:Hide() end
        f.filters:Hide()
        local rank, max = Pr.Rank(v)
        f.routeRank:SetText(rank and L["Dein Rang: %d / %d"]:format(rank, max or 0) or (GREY .. L["Beruf nicht erlernt"] .. "|r"))
        f.routeRank:Show()
        fillTabs(f, v, m, onRoute, { f.routeRank })
        f.shownView = v
        refreshRoute(f, v)
        local sell = f.route and f.route.sell or 0
        f.hint:SetText(L["Klick auf einen Schritt: das Rezept oder der Wegpunkt zum Lehrer oder Händler."]
            .. (sell > 0 and (" " .. L["Beim Händler bringt das Hergestellte etwa %s zurück."]:format(money(sell))) or ""))
        dataLine(f)
        return
    end
    f.routeRank:Hide()
    f.counts:Show()
    if m == QUEUE then
        for _, w in ipairs({ f.search, f.filterBtn, f.findRec, f.findMat, f.empty, f.reset, f.rd, f.swRec, f.swCrates, f.swWrits }) do w:Hide() end
        f.filters:Hide()
        fillHead(f, v, m, 0)
        refreshQueue(f)
        f:Place(3, { { f.counts, fill = true } }, { f.orderQueue, f.clearQueue }, { shown = true })
        f.shownView = v
        f.hint:SetText(L["Klick auf ein Rezept: seine Details. Klick auf ein Material vom Händler: der Wegpunkt zum nächsten."])
        dataLine(f)
        return
    end
    f.clearQueue:Hide()
    f.orderQueue:Hide()
    local isRecipes = type(v) == "number" and m == RECIPES
    local isFav = type(v) == "number" and m == FAV
    f.known:SetValue(s.known or "all")
    f.source:SetValue(s.source or "all")
    f.learn:SetOn(s.learnable and true or false)
    local guildN = isRecipes and guildCount(v) or 0
    f.guildCount = guildN
    f.guildOthers = select(2, Cr.GuildProfs())
    f.guild:Fit(guildValues(guildN, isRecipes and (#Pr.Recipes(v) - guildN) or 0))
    f.guild:SetValue(s.guildFilter or "all")
    layoutFilters(f)
    -- "Aus Material" (F-233): the search names materials, the list holds recipes of every profession that need them; filters and member mode rest meanwhile
    local isMat = isRecipes and s.find == MAT
    if isMat then member = nil end
    f.findRec:SetOn(isRecipes and not isMat)
    f.findMat:SetOn(isMat)
    f.filterBtn.dot:SetShown(#activeFilters() > (member and 1 or 0))
    local text = (isMat and s.matSearch or s.search) or ""
    if not f.search:HasFocus() and f.search:GetText() ~= text then f.search:SetText(text) end
    if f.search.Instructions then f.search.Instructions:SetText(isMat and L["Material suchen"] or L["Rezept suchen"]) end
    for _, w in ipairs({ f.known, f.source, f.learn, f.guild, f.search, f.findRec, f.findMat }) do
        if isRecipes then w:Show() else w:Hide() end
    end
    f.filterBtn:SetShown(isRecipes and not isMat)
    f.memberChip:SetShown(member ~= nil and not isMat)
    if not isRecipes or isMat then f.filters:Hide() end
    local favorSw = v == FAVOR and ns.ProfFavor and ns.ProfFavor.Available()
    for _, t in ipairs({ f.swRec, f.swCrates, f.swWrits }) do t:SetShown(favorSw and true or false) end
    f.swRec:SetOn(true)
    f.swCrates:SetOn(false)
    f.swWrits:SetOn(false)
    f:Place(3, { f.swRec, f.swCrates, f.swWrits, f.findRec, f.findMat, f.search, f.filterBtn, f.memberChip, { f.counts, fill = true } }, nil, { shown = true })
    local key = isFav and FAV or isMat and MAT or tostring(v)
    if f.shownView ~= v or f.shownKey ~= key or f.shownMember ~= member then f.list.offset = 0 end
    f.shownView, f.shownKey, f.shownMember = v, key, member
    nameMissing = false
    local list, favs, wishes, mats
    if isFav then
        list, favs, wishes = favList()
    elseif isMat then
        local missing
        mats, missing = Pr.Materials(s.matSearch)
        if missing then nameMissing = true end
        list = Pr.MaterialList(mats)
    else
        list = listOf(v)
    end
    fillHead(f, v, isMat and MAT or m, isFav and favs or #list, mats)
    -- the chosen entry: kept by its spell (or camp item) per view
    local chosenKey = s.sel[key]
    f.selected = nil
    local first
    for _, e in ipairs(list) do
        local k = e.camp and e.camp.item or (e.recipe and e.recipe.spell)
        if k and k == chosenKey and not f.selected then f.selected = e end
        if k and not first then first = e end
    end
    f.selected = f.selected or first
    f.list:SetItems(list)
    local canReset = false
    if #list == 0 then
        if isFav then
            f.empty:Set(L["Noch keine Favoriten"], L["Der Stern oben rechts im Rezept merkt es hier vor."])
        elseif isMat then
            f.empty:Set(L["Nach Material"], matEmpty(s.matSearch, mats))
        else
            local help = L["Für diesen Client gibt es keine Berufsdaten."]
            if Pr.Available() then help, canReset = emptyHelp(v) end
            local why = isRecipes and memberWhy(v)
            if why then help, canReset = why, true end
            f.empty:Set(L["Keine Rezepte"], help)
        end
        f.empty:Show()
    else
        f.empty:Hide()
    end
    f.reset:SetShown(canReset and isRecipes)
    f.rd:Show()
    showRecipe(f, f.selected)
    if isFav then
        f.counts:SetText(L["%d Favoriten"]:format(favs) .. (wishes > 0 and (" · " .. L["%d gesucht"]:format(wishes)) or ""))
    elseif isMat then
        f.counts:SetText(recipesText(#list) .. (#mats > 1 and (" · " .. L["%d Materialien"]:format(#mats)) or ""))
    else
        f.counts:SetText(statusText(v, #list))
    end
    f.hint:SetText(isMat and L["Klick: Details. Shift-Klick auf ein Item in der Tasche, während die Suche den Cursor hat, sucht genau dieses Material."]
        or hintText(v))
    dataLine(f)
    -- the data is built here (D-28)
    Pr.WatchCheck()
end

local function create(parent)
    local f = W.Page(parent)
    page = f
    local top = f:Bands({ "row", { "line", lines = P.HEAD_LINES }, "row" })
    local function newTab(label, tip, tabKey)
        local t = W.Tab(f, label, function()
            local s = state()
            local v = view()
            local skill = type(v) == "number" and v or (tonumber(s.skill) and Pr.Key(tonumber(s.skill)) and tonumber(s.skill))
                or Pr.Ordered()[1]
            chosen()
            member = nil
            if tabKey == FAVOR or tabKey == CAMP or tabKey == COOLDOWNS or tabKey == ORDERS then
                s.skill, s.view = skill, tabKey
            else
                s.view, s.mode = skill, tabKey
            end
            ns.Refresh()
        end)
        W.FitChip(t)
        W.Tooltip(t, label, tip)
        return t
    end
    f.tabAll = newTab(L["Rezepte"], L["Die Rezepte des Berufs mit Suche, Filtern und Details."], RECIPES)
    f.tabRoute = newTab(L["Leveln"], L["Der günstigste Weg von deinem Rang bis zum Höchstrang: Schritte, Lehrer und Einkaufsliste. Nicht für Sammelberufe und Angeln."], ROUTE)
    f.tabQueue = newTab(L["Herstellliste"], L["Was du herstellen willst, mit allen Reagenzien zusammen: was du hast und wo du den Rest kaufst."], QUEUE)
    f.tabFav = newTab(L["Favoriten"], L["Die Rezepte, die du mit dem Stern gemerkt hast, aus allen Berufen."], FAV)
    f.tabs = { f.tabAll, f.tabRoute, f.tabQueue, f.tabFav }
    f.tabOrders = newTab(L["Aufträge"], L["Gildenaufträge: was du bei der Gilde bestellt hast, was deine Charaktere für andere herstellen können, und alle offenen."], ORDERS)
    f.tabCd = newTab(L["Abklingzeiten"], L["Transmutation, Mondstoff und andere Rezepte mit langer Abklingzeit: wann deine Charaktere und die Gilde sie wieder nutzen können."], COOLDOWNS)
    f.tabFavor = newTab(L["Händlergunst"], L["Die Rezepte für Händlergunst, ihre Händler und wie du Gunst bekommst."], FAVOR)
    f.tabCamp = newTab(L["Lager"], L["Lagerobjekte aller Berufe"], CAMP)
    f.moreRow = { f.tabOrders, f.tabCd, f.tabFavor, f.tabCamp }
    f.modeRecipes, f.modeRoute = f.tabAll, f.tabRoute
    f.tabRow = f.tabs
    f.routeRank = W.Text(f, T.FONT.head, P.RANK_W)
    f.routeRank:SetJustifyH("RIGHT")
    f.routeRank:Hide()
    f:Place(1, f.tabRow)
    for _, t in ipairs(f.moreRow) do t:Hide() end

    local hb = CreateFrame("Frame", nil, f)
    hb:SetHeight(P.HEAD_LINES * T.LAYOUT.LINE_H)
    f.headBlock = hb
    f.headIcon = roundFrame(hb, P.HEAD_ICON, 0)
    if f.headIcon.ring then f.headIcon.ringColor = { W.GOLD[1], W.GOLD[2], W.GOLD[3], 1 } f.headIcon.ring:SetVertexColor(W.GOLD[1], W.GOLD[2], W.GOLD[3], 1) end
    f.legend = CreateFrame("Frame", nil, hb)
    f.legend:SetSize(P.LEGEND_W, T.LAYOUT.LINE_H)
    f.legend:SetPoint("TOPRIGHT", -T.LAYOUT.TEXT_X, 0)
    local function legendItem(tex, label, anchor)
        local d = f.legend:CreateTexture(nil, "ARTWORK")
        d:SetSize(P.DOT, P.DOT)
        d:SetTexture(tex)
        local fs = W.Text(f.legend, T.FONT.text)
        fs:SetText(label)
        if anchor then d:SetPoint("LEFT", anchor, "RIGHT", P.LEGEND_GAP, 0) else d:SetPoint("LEFT", 0, 0) end
        fs:SetPoint("LEFT", d, "RIGHT", P.DOT_GAP, 0)
        return fs
    end
    local me = legendItem(P.DOT_ME, L["Kann ich"])
    legendItem(P.DOT_GUILD, L["Gilde"], me)
    f.title = W.Text(hb, T.FONT.big)
    f.title:SetPoint("TOPLEFT", P.HEAD_TEXT_X, 0)
    f.title:SetPoint("RIGHT", f.legend, "LEFT", -T.LAYOUT.ITEM_GAP, 0)
    f.rank = W.Text(hb, T.FONT.text)
    f.rank:SetPoint("TOPLEFT", P.HEAD_TEXT_X, -T.LAYOUT.LINE_H - 2)
    f.rank:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
    f.specLink = W.Link(hb, L["Spezialisierung"], function()
        local s = state()
        chosen()
        member = nil
        s.skill = tonumber(view()) or s.skill
        s.view = SPECS
        ns.Refresh()
    end)
    W.FitChip(f.specLink)
    f.specLink:SetPoint("RIGHT", hb, "TOPRIGHT", -T.LAYOUT.TEXT_X + T.TAB_PAD, -T.LAYOUT.LINE_H - 2 - T.LAYOUT.LINE_H / 2)
    W.Tooltip(f.specLink, L["Spezialisierung"], L["Die Wege dieses Berufs (etwa Rüstungs- oder Waffenschmied): Quests, was du mitbringst, welche Rezepte sie freischalten."])
    f.specLink:Hide()
    f.note = W.Text(hb, T.FONT.head)
    f.note:SetPoint("TOPLEFT", P.HEAD_TEXT_X, -2 * T.LAYOUT.LINE_H - 2)
    f.note:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
    f:Place(2, { { hb, fill = true } })

    f.search = W.SearchBox(f, P.SEARCH_W, function(text)
        local s = state()
        if s.find == MAT then
            s.matSearch = text ~= "" and text or nil
            ns.Refresh()
            return
        end
        s.search = text ~= "" and text or nil
        ns.Refresh()
        askSoon()
    end, L["Rezept suchen"])
    local function favorSw(label, tip, key)
        local t = W.Tab(f, label, function()
            chosen()
            state().view = key
            ns.Refresh()
        end)
        W.FitChip(t)
        W.Tooltip(t, label, tip)
        t:Hide()
        return t
    end
    f.swRec = favorSw(L["Rezepte"], L["Die Rezepte für Händlergunst und ihre Händler."], FAVOR)
    f.swCrates = favorSw(L["Kisten"], L["Kisten für Händlergunst: womit du sie füllst und wo du sie abgibst."], CRATES)
    f.swWrits = favorSw(L["Handwerksaufträge"], L["Handwerksaufträge: was der Kunde will, wo er steht und wer es herstellen kann."], WRITS)
    f.findRec = W.Tab(f, L["Nach Name"], function()
        state().find = nil
        ns.Refresh()
    end)
    W.FitChip(f.findRec)
    W.Tooltip(f.findRec, L["Nach Name"], L["Die Suche findet Rezepte des Berufs nach ihrem Namen."])
    f.findMat = W.Tab(f, L["Nach Material"], function()
        state().find = MAT
        member = nil
        ns.Refresh()
    end)
    W.FitChip(f.findMat)
    W.Tooltip(f.findMat, L["Nach Material"], L["Die Suche findet Materialien: alle Rezepte aller Berufe, die sie brauchen, mit Menge und wer in der Gilde sie kann. Shift-Klick auf ein Item fügt es ein."])
    f.filterBtn = W.IconButton(f, P.FILTER_BTN, { file = P.FILTER_ICON }, function()
        f.filters:SetShown(not f.filters:IsShown())
    end, "F")
    W.Tooltip(f.filterBtn, L["Filter"], L["Bekannt, Quelle, Lernbar und Gilde. Der Punkt zeigt, dass ein Filter an ist."])
    f.filterBtn.dot = f.filterBtn:CreateTexture(nil, "OVERLAY")
    f.filterBtn.dot:SetSize(P.DOT, P.DOT)
    f.filterBtn.dot:SetTexture(P.DOT_ME)
    f.filterBtn.dot:SetPoint("TOPRIGHT", 2, 2)
    f.filterBtn.dot:Hide()
    f.filters = W.Inset(f)
    f.filters.fill(0.05, 0.04, 0.03, 0.97)
    f.filters:SetPoint("TOPLEFT", f.search, "BOTTOMLEFT", 0, -P.FLY_GAP)
    if f.filters.SetFrameLevel and f.GetFrameLevel then f.filters:SetFrameLevel((f:GetFrameLevel() or 0) + 30) end
    f.filters:Hide()
    f:HookScript("OnHide", function() f.filters:Hide() end)
    -- the two dropdowns name their filter in the field, so they don't read as on/off chips
    f.known = filterPicker(f.filters, L["Bekannt: %s"], KNOWN, function(v)
        state().known = v
        ns.Refresh()
    end)
    W.Tooltip(f.known, L["Bekannt"], L["Alle, nur bekannte oder nur unbekannte Rezepte. Was du kennst, liest Amisia aus dem offenen Berufsfenster."])
    f.source = filterPicker(f.filters, L["Quelle: %s"], SOURCES, function(v)
        state().source = v
        ns.Refresh()
    end)
    W.Tooltip(f.source, L["Quelle"], L["Woher das Rezept kommt: Lehrer, Händler, Händlergunst, Drop oder Quest."])
    f.learn = W.TabCheck(f.filters, L["Lernbar"], function()
        local s = state()
        s.learnable = not s.learnable or nil
        ns.Refresh()
    end)
    W.Tooltip(f.learn, L["Lernbar"], L["Nur unbekannte Rezepte, die dein Rang schon erlaubt."])
    f.guild = filterPicker(f.filters, L["Gilde: %s"], guildValues(0, 0), function(v)
        state().guildFilter = (v == "has" or v == "none") and v or nil
        ns.Refresh()
        askSoon()
    end)
    W.Tooltip(f.guild, L["Gilde"], function()
        local text = L["Alle Rezepte, nur die, die jemand aus der Gilde kann, oder nur die, die niemand kann. Es zählen alle mit Amisia, die ihre Rezepte teilen, und deine Charaktere."]
        if (f.guildCount or 0) == 0 then
            text = text .. " " .. L["Noch teilt niemand aus der Gilde Rezepte. Die Liste füllt sich, sobald Gildenmitglieder mit Amisia ihr Berufsfenster öffnen."]
        elseif not f.guildOthers then
            text = text .. " " .. L["Außer dir teilt noch niemand aus der Gilde Rezepte: \"Kann niemand\" heißt hier niemand mit Amisia."]
        end
        return text
    end)
    layoutFilters(f)
    f.memberChip = W.TabCheck(f, L["Von: %s"]:format(""), function()
        member = nil
        ns.Refresh()
    end)
    W.Tooltip(f.memberChip, L["Rezepte eines Mitglieds"], function()
        return member and L["Nur die Rezepte, die %s mit der Gilde teilt. Klick: wieder alle Rezepte."]:format(member.name) or ""
    end)
    f.memberChip:Hide()
    f.back = W.Link(f, L["< Gildenmitglieder"], function()
        if ns.ShowPage then ns.ShowPage("members") end
    end)
    W.FitChip(f.back)
    W.Tooltip(f.back, L["Gildenmitglieder"], L["Zurück zur Liste der Gildenmitglieder (Gilde > Mitglieder)."])
    f.back:Hide()
    f.backTabs = { f.back, { f.tabs[1], gap = P.BACK_GAP } }
    for i = 2, #f.tabs do f.backTabs[#f.backTabs + 1] = f.tabRow[i] end
    f.counts = W.Text(f, T.FONT.hint)
    f.clearQueue = W.Link(f, L["Liste leeren"], function()
        Pr.QueueRemove(nil)
        ns.Refresh()
    end)
    W.FitChip(f.clearQueue)
    W.Tooltip(f.clearQueue, L["Liste leeren"], L["Nimmt alle Rezepte von der Herstellliste."])
    f.clearQueue:Hide()
    f.orderQueue = W.Link(f, L["Bei der Gilde bestellen"], function() ns.ShowOrderListDialog() end)
    W.FitChip(f.orderQueue)
    W.Tooltip(f.orderQueue, L["Bei der Gilde bestellen"], L["Stellt für alles auf der Liste, was keiner deiner Charaktere herstellen kann, einen Gildenauftrag: die Rezepte selbst und fehlende Materialien, die jemand herstellen muss. Vorher siehst du die Liste."])
    f.orderQueue:Hide()
    f:Place(3, { f.findRec, f.findMat, f.search, f.filterBtn, { f.counts, fill = true } })
    f:Footer({ { "hint", lines = 2, help = true }, { "data", help = true } })

    f.list = f:List(P.ROWS, P.ROW_H, function(r)
        buildRow(r)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self)
            local e = self.item
            if not e or e.head then return end
            if IsShiftKeyDown and IsShiftKeyDown() then
                insertLink(linkOf(e))
                return
            end
            choose(e)
        end)
        r:SetScript("OnEnter", function(self) entryTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillRow, { fill = true, top = top, width = P.LIST_W })
    f.empty = f:Empty(P.LIST_W - 10)
    -- a child of the list it stands over (the list holds it)
    f.reset = W.Link(f.list, L["Filter zurücksetzen"], resetFilters)
    W.FitChip(f.reset)
    f.reset:SetPoint("TOP", f.empty.text, "BOTTOM", 0, -T.EMPTY.BUTTON_GAP)
    f.reset:Hide()
    W.Tooltip(f.reset, L["Filter zurücksetzen"], function()
        local text = L["Stellt Bekannt, Quelle und Gilde auf Alle, schaltet Lernbar aus und leert die Suche."]
        if member then text = text .. " " .. L["Zeigt wieder alle Rezepte, nicht nur die von %s."]:format(member.name) end
        return text
    end)

    f.rd = buildRecipeDetail(f, top)
    f.rd.head:SetScript("OnEnter", function(self) entryTooltip(self, f.rd.entry) end)
    f.rd.head:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    buildQueue(f, top)

    local rv = W.Page(f, { view = true, top = -(T.LAYOUT.ROW_H + T.LAYOUT.GAP) })
    f.routeView = rv
    rv:Bands({ "row", "row", "line" })
    rv.vendorLabel = W.Text(rv, T.FONT.text)
    rv.vendorLabel:SetText(L["Rezepte:"])
    local function setVendor(on)
        state().routeVendor = on or nil
        ns.Refresh()
    end
    f.vendorT = W.Tab(rv, L["nur Lehrer"], function() setVendor(false) end)
    W.FitChip(f.vendorT)
    W.Tooltip(f.vendorT, L["nur Lehrer"], L["Die Route nimmt bekannte Rezepte und was der Lehrer bis zum nächsten Limit lehrt."])
    f.vendorV = W.Tab(rv, L["auch Händler"], function() setVendor(true) end)
    W.FitChip(f.vendorV)
    W.Tooltip(f.vendorV, L["auch Händler"], L["Dazu Rezepte, die ein Händler deiner Fraktion verkauft, mit dem Kaufpreis in den Kosten und einem Schritt \"Rezept kaufen\". Drop-Rezepte nie."])
    f.marketC = W.TabCheck(rv, L["Auktionshaus"], function()
        local s = state()
        if s.routeMarket == false then s.routeMarket = nil else s.routeMarket = false end
        ns.Refresh()
    end)
    W.Tooltip(f.marketC, L["Auktionshaus"], L["Dazu Rezepte, die zuletzt im Auktionshaus standen, wenn der ganze Weg damit billiger wird. Die Preise holst du dort mit \"Preise für ... holen\". Das Fenster dafür schaltest du unter Einstellungen > Berufe ein: \"Fenster am Auktionshaus\"."])
    local function setTab(tab)
        state().routeTab = tab
        ns.Refresh()
    end
    f.tabSteps = W.Tab(rv, L["Schritte"], function() setTab("steps") end)
    W.FitChip(f.tabSteps)
    W.Tooltip(f.tabSteps, L["Schritte"], L["Die Route Schritt für Schritt; der aktuelle Schritt ist markiert, erledigte sind abgehakt."])
    f.tabShop = W.Tab(rv, L["Einkaufsliste"], function() setTab("shop") end)
    W.FitChip(f.tabShop)
    W.Tooltip(f.tabShop, L["Einkaufsliste"], L["Die Materialien der offenen Schritte: Bedarf, was du hast (Taschen und Bank), was deine Twinks haben, was fehlt."])
    rv:Place(1, { rv.vendorLabel, f.vendorT, f.vendorV, f.marketC }, { f.tabSteps, f.tabShop })
    f.routeHead = W.Text(rv, T.FONT.body)
    f.routeAnew = W.Link(rv, L["Neu rechnen"], function()
        if f.routeSkill then Route.Renew(f.routeSkill) end
        ns.Refresh()
    end)
    W.FitChip(f.routeAnew)
    W.Tooltip(f.routeAnew, L["Neu rechnen"], L["Der geplante Weg bleibt, damit du nichts umsonst kaufst. Hast du viel neues Material, such hier den billigsten Weg noch einmal."])
    f.routeTour = W.Link(rv, L["Einkaufen gehen"], function()
        if f.routeSkill then ns.ProfTour.Start(f.routeSkill) end
        ns.Refresh()
    end)
    W.FitChip(f.routeTour)
    W.Tooltip(f.routeTour, L["Einkaufen gehen"], L["Führt dich mit dem Pfeil von Halt zu Halt: Bank, Auktionshaus, Briefkasten, Händler, Lehrer. An jedem steht, was und wie viel du brauchst."])
    rv:Place(2, { { f.routeHead, fill = true } }, { f.routeTour, f.routeAnew })
    f.routeAnew:Show()
    f.routeNote = rv:Line(3)

    f.stepsView = W.Page(rv, { view = true, top = rv.top })
    f.steps = f.stepsView:List(P.STEP_ROWS, P.STEP_H, function(r)
        r.sel = W.SelectBar(r)
        r.tick = r:CreateTexture(nil, "ARTWORK")
        r.tick:SetSize(P.TICK, P.TICK)
        r.tick:SetPoint("TOPLEFT", P.MARK_X, P.LINE1_Y)
        r.tick:SetTexture(P.TICK_TEX)
        local w = T.PAGE_W - T.SCROLL_ROOM - P.TEXT_X - T.LAYOUT.TEXT_X
        r.line1 = W.Text(r, T.FONT.text, w - P.COST_W)
        r.line1:SetPoint("TOPLEFT", P.TEXT_X, P.LINE1_Y)
        r.cost = W.Text(r, T.FONT.text, P.COST_W)
        r.cost:SetJustifyH("RIGHT")
        r.cost:SetPoint("TOPRIGHT", -T.LAYOUT.TEXT_X, P.LINE1_Y)
        r.line2 = W.Text(r, T.FONT.hint, w - T.RESET - T.LAYOUT.TEXT_X)
        r.line2:SetPoint("TOPLEFT", P.TEXT_X, P.LINE2_Y)
        -- F-366: the recipe out of the route; shown while the mouse is on the row (D-67)
        r.out = W.ResetButton(r, T.RESET, function(self)
            local step = self:GetParent().item
            -- the rows move up under the mouse: a double click takes one recipe out, not two
            local now = GetTime()
            if not (step and step.recipe) or (f.outAt and now - f.outAt < P.OUT_WAIT) then return end
            f.outAt = now
            Pr.SetRouteSkip(step.recipe.spell, true)
            ns.Refresh()
        end)
        r.out:SetPoint("BOTTOMRIGHT", -T.LAYOUT.TEXT_X, P.OUT_Y)
        W.Tooltip(r.out, L["Nicht einplanen"], L["Nimmt dieses Rezept aus der Route, sie rechnet neu. Oben in der Liste holst du es zurück."])
        W.RowAction(r, r.out)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self) clickStep(self.item, self) end)
        r:SetScript("OnEnter", function(self) stepTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillStep, { fill = true })

    f.shopView = W.Page(rv, { view = true, top = rv.top })
    local _, sh = f.shopView:Columns(P.SHOP_COLS)
    sh.name:SetText(L["Material"])
    sh.need:SetText(L["Bedarf"])
    sh.have:SetText(L["hast"])
    sh.twinks:SetText(L["Twinks##Einkauf"])
    sh.miss:SetText(L["fehlt"])
    sh.price:SetText(L["Preis"])
    sh.src:SetText(L["Quelle"])
    f.shop = f.shopView:List(P.SHOP_ROWS, P.SHOP_H, function(r)
        W.Cells(r, P.SHOP_COLS)
        r:RegisterForClicks("LeftButtonUp")
        r:SetScript("OnClick", function(self) if self.item then whereMenu(self, self.item.item) end end)
        r:SetScript("OnEnter", function(self) shopTooltip(self, self.item) end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end, fillShop, { fill = true })
    rv:Hide()
    f.ovView = buildOverview(f)
    buildCooldowns(f)
    buildOrders(f)
    buildFavorList(f)
    f.chrome = { f.tabAll, f.tabFav, f.tabFavor, f.tabQueue, f.tabOrders, f.tabRoute, f.tabCd, f.tabCamp, f.routeRank, f.headBlock, f.search, f.filterBtn,
        f.counts, f.clearQueue, f.orderQueue, f.list, f.rd, f.empty, f.reset, f.routeView, f.queueView, f.memberChip, f.back, f.findRec, f.findMat,
        f.swRec, f.swCrates, f.swWrits }
    return f
end

-- A link shift-clicked into the chat lands in the search while "Aus Material" is on (F-233). The client calls ChatFrameUtil.InsertLink (ChatEdit_InsertLink is its deprecated alias with a hook of its own).
local function onInsertLink(link)
    if not (page and page.search and page.search:HasFocus() and ns.ItemID(link)) then return end
    local s = state()
    if s.find ~= MAT then return end
    page.search:SetText(link)
    s.matSearch = link
    ns.Refresh()
end
if type(ChatFrameUtil) == "table" and type(ChatFrameUtil.InsertLink) == "function" then
    hooksecurefunc(ChatFrameUtil, "InsertLink", ns.Perf.Wrap("Hook InsertLink Professions", onInsertLink))
end
if type(ChatEdit_InsertLink) == "function" then
    hooksecurefunc("ChatEdit_InsertLink", ns.Perf.Wrap("Hook ChatEdit_InsertLink Professions", onInsertLink))
end

ns.RegisterPanel{ key = "professions", label = L["Berufe"], sub = L["Rezepte, der Weg zum nächsten Skill und die Hersteller der Gilde."], icon = ICON, order = 57, group = "prof",
    available = function() return Pr.Available() end, create = create, prepare = prepare,
    refresh = function(f)
        refresh(f)
        progress = {}
    end,
    jumps = function() return marks() end, jump = function(_, key) openView(key) end }

-- Opens the page; what: a profession (German name or key, a prefix is enough), "übersicht", "lager" or "gunst"; order { sender, id }: the guild order to mark (F-381).
function ns.ShowProfessions(what, order)
    orderFocus, orderJump = order, order ~= nil
    if AmisiaDB and AmisiaDB.settings and type(what) == "string" and what ~= "" then
        local w = ns.Fold(what)
        chosen()
        member = nil
        if w == "route" then
            state().mode = ROUTE
        elseif w:find("^abklingzeit") or w:find("^cooldown") then   -- l10n-ok: command words
            state().view = COOLDOWNS
        elseif w:find("^auftr") or w:find("^order") then   -- l10n-ok: command words
            state().view = ORDERS
        elseif w:find("^übersicht") or w:find("^ubersicht") or w:find("^overview") then   -- l10n-ok: command words
            state().view = OVERVIEW
        elseif w:find("^gilde") or w:find("^guild") then   -- l10n-ok: command words
            state().view = OVERVIEW
            toGuild = true
        elseif w:find("^lager") or w:find("^camp") then
            state().view = CAMP
        elseif w:find("^kiste") or w:find("^crate") then   -- l10n-ok: command words
            state().view = CRATES
        elseif w:find("^handwerk") or w:find("^writ") then   -- l10n-ok: command words
            state().view = WRITS
        elseif w:find("^gunst") or w:find("^händler") or w:find("^favor") then   -- l10n-ok: German command words
            state().view = FAVOR
        else
            for _, skill in ipairs(Pr.Skills()) do
                local name, key = ns.Fold(Pr.Name(skill)), Pr.Key(skill)
                if name:sub(1, #w) == w or key:sub(1, #w) == w then
                    state().view = skill
                    break
                end
            end
        end
    end
    if ns.ShowPage then ns.ShowPage("professions") end
end

-- Opens the way of a profession (the tab "Leveln"), tab "steps" or "shop" (the window of F-376).
function ns.ShowProfRoute(skill, tab)
    skill = tonumber(skill)
    if AmisiaDB and AmisiaDB.settings and skill and Pr.Key(skill) then
        local s = state()
        chosen()
        member = nil
        s.view, s.mode, s.find, s.routeTab = skill, ROUTE, nil, tab == "shop" and "shop" or "steps"
    end
    if ns.ShowPage then ns.ShowPage("professions") end
end

-- Opens the page at one recipe (a hit of the main window's search): its profession, the filters off, the recipe chosen.
function ns.ShowRecipe(skill, spell, name)
    if AmisiaDB and AmisiaDB.settings and type(skill) == "number" then
        local s = state()
        s.view = skill
        chosen()
        member = nil
        s.search = type(name) == "string" and name ~= "" and name or nil
        s.known, s.learnable, s.source, s.guildFilter, s.mode, s.find = nil, nil, nil, nil, nil, nil
        if type(spell) == "number" then s.sel[tostring(skill)] = spell end
    end
    if ns.ShowPage then ns.ShowPage("professions") end
end

-- Opens the page at one guild member's shared recipes of a profession (F-182): the other filters off.
function ns.ShowMemberRecipes(name, skill)
    skill = tonumber(skill)
    if AmisiaDB and AmisiaDB.settings and type(name) == "string" and name ~= "" and skill and Pr.Key(skill) then
        local s = state()
        s.view, s.mode = skill, RECIPES
        chosen()
        s.search, s.known, s.learnable, s.source, s.guildFilter, s.find = nil, nil, nil, nil, nil, nil
        member = { name = name, skill = skill }
    end
    if ns.ShowPage then ns.ShowPage("professions") end
end

ns.RegisterSlash("berufe", { en = "professions", aliases = { "beruf", "profession" }, args = L["[Beruf|lager|gunst|kisten|handwerk|route|gilde|abklingzeiten|auftraege]"],
    desc = L["Rezepte, Lager und Händlergunst"], run = function(rest) ns.ShowProfessions(rest) end })

-- Changes: the page follows the profession window, the collector and item names
local function shown()
    return page ~= nil and page:IsShown() and ns.CurrentPage and ns.CurrentPage() == "professions"
end

local due = false
local function schedule()
    if due or not shown() then return end
    due = true
    C_Timer.After(0.3, function()
        due = false
        if shown() then ns.Refresh() end
    end)
end
ns.Listen("PROF_CHANGED", schedule)
ns.Listen("PROF_SPELL_LOADED", schedule)
ns.Listen("BIS_CHANGED", schedule)
ns.Listen("CRAFTERS_CHANGED", schedule)
ns.Listen("PROF_LISTS_CHANGED", schedule)
ns.Listen("PROF_COOLDOWNS", schedule)
ns.Listen("GUILD_ORDERS", schedule)
ns.Listen("AH_PRICES", schedule)
ns.OnEvent("BAG_UPDATE_DELAYED", schedule)
-- the route waits in combat and the lockdown (ProfRoute.lua): computed again after them
ns.OnEvent("PLAYER_REGEN_ENABLED", schedule)
ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", schedule)
-- success false: the server cannot describe it, its name never comes (a refresh would ask again, in a loop)
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function(_, success)
    if nameMissing and ns.Plain(success) ~= false then schedule() end
end)
end)
