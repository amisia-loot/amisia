-- Amisia roll window for raiders (DECISIONS D-38, spec docs/specs/2026-10-08-loot-abend.md, Teil 3).
-- When the loot lead starts a round (Rolls.lua), its client sends WS into the raid; every raider
-- client with Amisia shows a small window in the look of the client's group loot frame: the item
-- with its icon and tooltip, the hints Amisia already has (reserved, plus-one, upgrade, wishlist),
-- a timer bar and the buttons. "Mainspec" and "Offspec" roll through the client (RandomRoll 1-100,
-- 1-99): the number only ever comes from the server's system line, which the loot lead reads as
-- before. "Passen", a bid and need or greed go as an addon whisper (WA) to the loot lead only, where
-- they count exactly like the whispered !pass, !bid and !need (ns.PointsChatWord, PointsRounds.lua).
-- At the end (WE) the window shows the winner for 5 seconds; without WE it closes 3 seconds after
-- its own clock. A round counts only from the verified loot lead in the own group (officer rank, the
-- rule of "Wer braucht das?", Need.lua); a tie-break shows only to those tied; a new round replaces
-- the running one (never two windows, never two running rounds). In the chat lockdown the buttons
-- wait (the lead could not read a roll). Nothing is saved but the settings (section rollwin) and
-- the window's place (settings.rollWindow).
-- Over the buttons stands who leads a rolling round (D-227): the best roll so far, its raider in class
-- colour, read from the server's lines like the own number (the lead's own round: from its ranking).
-- A round the loot lead started with Gargul (RollWatch.lua, spec 2026-10-11-softres-gargul, B1) opens
-- the window too (rollwin.foreign), marked "Runde von X (Gargul)": the same buttons (MS 1-100, OS 1-99,
-- Gargul's defaults); "Passen" only closes it (nothing is sent, as in Gargul); the starter's
-- "Stop your rolls!" ends it. An Amisia round goes first.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme

local WIDTH = 376                       -- three buttons of 108 with room for "Bedarf: 1500 GP"
local FOOT_Y = 8                       -- the link "Einstellungen" over the lower edge
local PAD = T.WINDOW_PAD                -- 8 lay under the frame's left border in the game, 12 touched it (2026-10-09)
local ICON = 36
local TEXT_X = PAD + ICON + 8            -- the item's name and the hints right of the icon
local TEXT_W = WIDTH - TEXT_X - PAD
local BAR_Y, BAR_H = -48, 12              -- the timer bar under icon and hints
local UNDER_BAR = -66                     -- under the bar: the leader of a rolling round, then the buttons
local LEAD_H = 20                         -- the leader's line
local PER_LINE, BUTTON_GAP = 3, 8         -- every button as wide as a third of the row; more than three: two lines
local BUTTON_W = math.floor((WIDTH - 2 * PAD - (PER_LINE - 1) * BUTTON_GAP) / PER_LINE)
local STATUS_GAP, STATUS_H = 4, 16        -- what was done, the lockdown: under the buttons
local DONE_Y = -50                        -- a finished round: the result where the bar was
local ROW_H, DONE_H = 108, 68             -- a running round (its least height), a finished one
local LEAD_NAMES = 2                      -- raiders with the same best roll named before "+n"
local RANK_EVERY = 0.5                    -- seconds between two looks at the ranking of the lead's own round
local TOP = T.TITLE_H + 6                 -- the first round under the title bar
local MAX_ROWS = 3                        -- the running round and the results of the ones before
local MAX_OPTIONS = 4                     -- answers of another loot addon's session (ForeignCouncil.lua)
local MAX_ITEM = 120                      -- characters of the item string in WS
local MAX_RESERVERS, MAX_TIE = 8, 10
local HINT_NAMES = 3                      -- reservers a row names
local MSG_BYTES = 250                     -- one addon message (Comm.lua)
local WINNER_FOR = 5                      -- seconds the result stays
local GRACE = 3                           -- the window closes this long after its clock without WE
local END_TTL = 10
local START_TTL = 5                       -- a held WS (lockdown, throttle) falls after this: its seconds would lie
local ANSWER_TTL = 15
local ANSWER_GAP = 2.2                    -- the lead takes one answer per round every 2 s (KEYED_GAP)
local FULL_TTL = 10                       -- a held WF (bags full) falls after this
local TICK = 0.1
local TEST_ITEM = 6948                    -- the hearthstone: every client knows it
local SINCE = "2.17.0"                    -- the first version with the window ("ohne Antwort")
local BAR_COLOR = { 0.89, 0.62, 0.18 }
local GREEN, ORANGE, GREY, GOLD = T.GREEN, T.ORANGE, T.GREY, T.GOLD_TEXT

-- Shown rounds, newest first: { rid, item, link, secs, art "R"|"B"|"N", sealed, tie = { names }|nil,
-- reservers = { names }, min, cost, costOS, lead, leadRaw, own, test, startAt, endsAt, choice
-- ("MS"/"OS"/"P"/"N"/"G"/"B"), amount, rolled, done, result, closeAt, hints = { text, mine },
-- foreign (a round of another loot addon), fnote (its note), rolls = { { name, class, value, kind,
-- rank } } (the rolls read here, the best on top: noteRoll) }
local rounds = {}
local F
local rows = {}
local ticker
local matcher
local nextAnswerAt = {}   -- round id -> GetTime() the next answer may go

local function now() return GetTime() end
local function me() return ns.UnitFullName("player") end

local report = ns.ReportError

-- The chat lockdown of a boss fight: rolls cannot be read, answers would wait.
local function locked()
    return (ns.CommHeld and ns.CommHeld()) or (ns.ChatLocked and ns.ChatLocked()) or false
end

local inPvP = ns.InPvPInstance

-- F-247: whether the general bags (backpack and bags 1 to NUM_BAG_SLOTS; a profession bag holds only its own
-- kind) have no free slot left: true when full, false with room, nil when the client says nothing.
-- ns.FreeBagSlots: their free slots, nil when the client says nothing.
function ns.FreeBagSlots()
    local api = rawget(_G, "C_Container")
    if type(api) ~= "table" or type(api.GetContainerNumSlots) ~= "function"
        or type(api.GetContainerNumFreeSlots) ~= "function" then return nil end
    local slots, free = 0, 0
    for bag = 0, tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4 do
        local ok, n = pcall(api.GetContainerNumSlots, bag)
        n = ok and tonumber(n) or 0
        if n > 0 then
            local ok2, f, family = pcall(api.GetContainerNumFreeSlots, bag)
            if ok2 and (tonumber(family) or 0) == 0 then
                slots, free = slots + n, free + (tonumber(f) or 0)
            end
        end
    end
    if slots == 0 then return nil end
    return free
end
local function bagsFull()
    local free = ns.FreeBagSlots()
    if not free then return nil end
    return free == 0
end

-- A name a field may carry: no digits, commas, colons or bars (Comm.lua checks the same).
local function okName(n)
    return type(n) == "string" and n ~= "" and #n <= 48 and not n:find("[%c,:|%d]")
end

local function splitNames(v)
    local out = {}
    if type(v) ~= "string" or v == "-" or v == "" then return out end
    for n in (v .. ","):gmatch("([^,]*),") do
        if okName(n) then out[#out + 1] = n end
    end
    return out
end

-- Whether name is one of list (ns.SameNameIn over the group: a first name alone only while one
-- raider carries it).
local function among(list, name)
    if not name then return false end
    local roster = ns.GroupRoster()
    for _, n in ipairs(list or {}) do
        if ns.SameNameIn(n, name, roster) then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- The item
---------------------------------------------------------------------------
-- "item:..." of a link, without colours and the trailing empty fields; "item:<id>" when it is longer
-- than a field may be. nil without an item id.
local function itemString(link)
    link = ns.Plain(link)
    if type(link) ~= "string" then return nil end
    local id = ns.ItemID(link)
    if not id then return nil end
    local s = link:match("|H(item:[^|]+)|h") or link:match("^(item:[%-%d:]+)$")
    if s then s = (s:gsub(":+$", "")) end
    if not s or #s > MAX_ITEM or not s:match("^item:%d+[%-%d:]*$") then s = "item:" .. id end
    return s
end

-- Name, link, quality and icon of an item string; name and link nil while the client has not
-- loaded the item (asked for once; GET_ITEM_INFO_RECEIVED refreshes).
local function itemInfo(item, ask)
    local name, link, quality, icon
    local api = _G.C_Item
    if type(api) == "table" and type(api.GetItemInfo) == "function" then
        local ok, n, l, q = pcall(api.GetItemInfo, item)
        if ok then name, link, quality = ns.Plain(n), ns.Plain(l), ns.Plain(q) end
    end
    if type(api) == "table" and type(api.GetItemInfoInstant) == "function" then
        local ok, _, _, _, _, ic = pcall(api.GetItemInfoInstant, item)
        if ok then icon = ns.Plain(ic) end
    end
    if not name and ask and type(api) == "table" and type(api.RequestLoadItemDataByID) == "function" then
        pcall(api.RequestLoadItemDataByID, ns.ItemID(item))
    end
    return name, link, quality, icon
end

---------------------------------------------------------------------------
-- The hints: what Amisia already knows about the item for this character
---------------------------------------------------------------------------
local function pctText(u)
    if u.total or u.pct then return ns.UpgradePctText(u) end
    return L["neu"]
end

-- { text, mine }: the hints as one line, and whether the item is reserved by, an upgrade for or a
-- wish of this character (rollwin.onlyMine).
local function hintsOf(r)
    local out, mine = {}, false
    local my = me()
    local id = ns.ItemID(r.item)
    if r.foreign then
        local mark = r.foreignAddon == "rclc" and L["Runde von %s (RCLootCouncil)"] or L["Runde von %s (Gargul)"]
        out[#out + 1] = GREY .. mark:format(r.lead or "?") .. "|r"
    end
    if r.fnote then out[#out + 1] = r.fnote end
    if r.tie then out[#out + 1] = ORANGE .. L["Stechen: %s"]:format(table.concat(r.tie, ", ")) .. "|r" end
    -- reservations as the loot lead sent them
    local others = {}
    local own = false
    for _, n in ipairs(r.reservers) do
        if my and among({ n }, my) then own = true else others[#others + 1] = n end
    end
    -- the others by name, the first HINT_NAMES of them (two lines hold the other hints too)
    local who = table.concat(others, ", ", 1, math.min(#others, HINT_NAMES))
        .. (#others > HINT_NAMES and (" +%d"):format(#others - HINT_NAMES) or "")
    if own then
        mine = true
        out[#out + 1] = GREEN .. (#others == 0 and L["Reserviert von dir"] or L["Reserviert von dir, %s"]:format(who)) .. "|r"
    elseif #others > 0 then
        out[#out + 1] = L["Reserviert von %s"]:format(who)
    end
    -- the plus-one (a rolling round only)
    if r.art == "R" and my and ns.PlusCount then
        local ok, n = pcall(ns.PlusCount, my)
        if ok and tonumber(n) and n > 0 then out[#out + 1] = L["Dein Plus-Eins: %d"]:format(n) end
    end
    -- the one comparison with the worn gear (Bis.lua)
    if ns.Gear and ns.Gear.Available() and ns.Get("bis.compare") ~= false and ns.UpgradeOf then   -- l10n-ok: setting key
        local ok, u = pcall(ns.UpgradeOf, r.link or r.item)
        if not ok then
            report(u)
        elseif type(u) == "table" and u.up then
            mine = true
            local slot = ns.BIS_SLOT_NAME and u.slotKey and ns.BIS_SLOT_NAME[u.slotKey]
            out[#out + 1] = GREEN .. (slot and L["Upgrade für dich: %s (%s)"]:format(pctText(u), slot)
                or L["Upgrade für dich: %s"]:format(pctText(u))) .. "|r"
        end
    end
    -- the own wishlist and the guild's (the site's) wish of this character
    local wished = false
    local c = id and ns.BisChar and ns.BisChar()
    if c and type(c.wish) == "table" and c.wish[id] then wished = true end
    if not wished and id and my and ns.WishersOf then
        local ok, list = pcall(ns.WishersOf, id)
        if ok then
            for _, e in ipairs(list) do
                if ns.SameName(e.name, my) then wished = true break end
            end
        end
    end
    if wished then
        mine = true
        out[#out + 1] = GREEN .. L["Auf deiner Wunschliste"] .. "|r"
    end
    -- a points round: the own standing
    if (r.art == "B" or r.art == "N") and my and ns.PointsOf and ns.PointsSystem then
        local sys = ns.PointsSystem()
        local ok, st = pcall(ns.PointsOf, my)
        if ok and type(st) == "table" and sys == "dkp" then
            out[#out + 1] = L["Dein Stand: %d DKP"]:format(tonumber(st.a) or 0)
        elseif ok and type(st) == "table" and sys == "epgp" and st.pr and ns.PointsPRText then
            out[#out + 1] = L["Dein PR: %s"]:format(ns.PointsPRText(st.pr))
        end
    end
    if r.art == "B" and r.min then out[#out + 1] = L["Mindestgebot: %d"]:format(r.min) end
    if r.sealed then out[#out + 1] = L["verdeckt"] end
    return { text = table.concat(out, " · "), mine = mine }
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local refresh

local function windowState()
    if not AmisiaDB then return nil end
    AmisiaDB.settings = AmisiaDB.settings or {}
    if type(AmisiaDB.settings.rollWindow) ~= "table" then AmisiaDB.settings.rollWindow = {} end
    return AmisiaDB.settings.rollWindow
end

local function place()
    if not F then return end
    F:ClearAllPoints()
    local st = windowState()
    if st and type(st.point) == "string" and tonumber(st.x) and tonumber(st.y) then
        F:SetPoint(st.point, UIParent, st.point, tonumber(st.x), tonumber(st.y))
    else
        F:SetPoint("TOP", UIParent, "TOP", 0, -160)
    end
end

local function savePlace(f)
    local st = windowState()
    if not st then return end
    local point, _, _, x, y = f:GetPoint(1)
    if type(point) == "string" and tonumber(x) and tonumber(y) then
        st.point, st.x, st.y = point, math.floor(x + 0.5), math.floor(y + 0.5)
    end
end

function ns.ResetRollWindowPosition()
    local st = windowState()
    if st then st.point, st.x, st.y = nil, nil, nil end
    place()
end

local function applyScale()
    if F then F:SetScale((tonumber(ns.Get("rollwin.scale")) or 100) / 100) end
end

-- Whether the buttons of round r work now: running, the clock not over, no lockdown.
local function canAct(r)
    return r and not r.done and now() < r.endsAt and not locked()
end

-- The lead's own round: ns.CurrentRoll with this id, still running.
local function ownRound(r)
    local cur = ns.CurrentRoll and ns.CurrentRoll()
    if cur and not cur.done and cur.wid == r.rid then return cur end
    return nil
end

local takeAnswer   -- (the loot lead's side, below)
local markFull     -- (the loot lead's side, below)

-- An answer of this client: to the loot lead as a whisper (WA), the lead's own round straight into
-- the round, a test round nowhere. The lead takes one answer per round every 2 s: a quicker second
-- answer waits and replaces a waiting first one, so the last one counts.
local function answer(r, what, amount)
    if not canAct(r) then return end
    r.choice, r.amount, r.note = what, amount, nil
    if r.test then
        r.note = L["Probe: nichts gesendet."]
    elseif r.foreign then
        -- a round of another loot addon: its own answer (ForeignCouncil.lua), else nothing (a pass there sends nothing)
        r.note = nil
        if r.answerFn then
            local ok, why = r.answerFn(r, what)
            if not ok then r.choice, r.note = nil, why end
        end
    elseif r.own then
        local cur = ownRound(r)
        local my = me()
        if cur and my then takeAnswer(cur, my, my, what, amount) end
    else
        local wait = nextAnswerAt[r.rid] or 0
        nextAnswerAt[r.rid] = math.max(now(), wait) + ANSWER_GAP
        local fields = { r.rid, what }
        if what == "B" then fields[3] = tostring(amount) end
        local ok, why = ns.CommSend("WA", fields, "WHISPER", r.leadRaw, { ttl = ANSWER_TTL, key = "WA:" .. r.rid,
            when = function() return GetTime() >= wait end })
        if not ok then r.choice, r.note = nil, why end
    end
    refresh()
end

local function roll(r, kind)
    if not canAct(r) then return end
    if r.practice then
        -- F-279: a practice round draws the number here; no /roll reaches the chat
        local value = math.random(1, kind == "MS" and 100 or 99)
        r.choice, r.rolled = kind, value
        local cur = ownRound(r)
        local my = me()
        if cur and my then ns.PracticeRoll(cur, my, value, kind, select(2, UnitClass("player"))) end
        refresh()
        return
    end
    if type(RandomRoll) ~= "function" then return end
    r.choice, r.rolled = kind, nil
    -- the own chat line goes to the row that asked for it first (several rows of a session can roll)
    r.awaitRoll = now()
    -- another loot addon's round rolls in its own ranges (D-209)
    local g = r.ranges and r.ranges[kind]
    if g then
        RandomRoll(g.min, g.max)
    elseif kind == "MS" then
        RandomRoll(1, 100)
    else
        RandomRoll(1, 99)
    end
    refresh()
end

local function bid(row)
    local r = row.r
    local n = tonumber(row.bidEdit:GetText())
    row.bidEdit:ClearFocus()
    if not r or not n or n < 1 or n ~= math.floor(n) then
        if r then r.note = L["Gebot: nur eine ganze Zahl."] end
        refresh()
        return
    end
    answer(r, "B", n)
end

local function rowTooltip(btn)
    local r = btn:GetParent().r
    if not r then return end
    GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(r.link or r.item)
    GameTooltip:Show()
end

local function button(row, label, onClick)
    local b = W.Button(row, label, BUTTON_W, function() if row.r then onClick(row.r) end end, { height = T.BUTTON_H })
    -- a long label of another loot addon ends in "..." inside the button
    local fs = b.Text or (b.GetFontString and b:GetFontString())
    if fs then
        fs:SetWidth(BUTTON_W - T.CHIP_PAD)
        fs:SetJustifyH("CENTER")
        fs:SetWordWrap(false)
    end
    return b
end

local function buildRow(i)
    local row = CreateFrame("Frame", nil, F)
    row:SetSize(WIDTH, ROW_H)
    row:SetPoint("TOPLEFT", 0, -TOP - (i - 1) * ROW_H)   -- refresh stacks the rows by their heights
    row.iconBtn = CreateFrame("Button", nil, row)
    row.iconBtn:SetSize(ICON, ICON)
    row.iconBtn:SetPoint("TOPLEFT", PAD, -4)
    row.icon = row.iconBtn:CreateTexture(nil, "ARTWORK")
    row.icon:SetAllPoints()
    row.iconBtn:SetScript("OnEnter", rowTooltip)
    row.iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.name = W.Text(row, T.FONT.body, TEXT_W)
    row.name:SetPoint("TOPLEFT", TEXT_X, -4)
    row.hint = W.Text(row, T.FONT.text, TEXT_W, true)
    row.hint:SetPoint("TOPLEFT", TEXT_X, -20)
    row.hint:SetHeight(26)
    row.hint:SetMaxLines(2)
    row.hint:SetJustifyV("TOP")
    -- the timer bar: the profession window's skill bar, filled in gold
    local barW = WIDTH - 2 * PAD
    row.bar = CreateFrame("Frame", nil, row)
    row.bar:SetSize(barW, BAR_H)
    row.bar:SetPoint("TOPLEFT", PAD, BAR_Y)
    if not W.SlicedAtlas(row.bar, "BACKGROUND", 0, "Professions-skillbar-bg", 6, BAR_H) then
        W.Flat(row.bar, 0, 0, 0, 0.5, "BACKGROUND")
    end
    row.fill = row.bar:CreateTexture(nil, "ARTWORK")
    row.fill:SetColorTexture(BAR_COLOR[1], BAR_COLOR[2], BAR_COLOR[3], 0.85)
    row.fill:SetPoint("TOPLEFT", 2, -2)
    row.fill:SetHeight(BAR_H - 4)
    row.fill:SetWidth(barW - 4)
    row.fillW = barW - 4
    W.SlicedAtlas(row.bar, "OVERLAY", 0, "Professions-skillbar-frame", 6, BAR_H)
    row.time = W.Text(row.bar, T.FONT.text, 60)
    row.time:SetPoint("RIGHT", -4, 0)
    row.time:SetJustifyH("RIGHT")
    -- the buttons of every kind of round; refresh shows the ones of the round
    row.ms = button(row, L["Mainspec"], function(r) roll(r, "MS") end)
    row.os = button(row, L["Offspec"], function(r) roll(r, "OS") end)
    row.need = button(row, L["Bedarf"], function(r) answer(r, "N") end)
    row.greed = button(row, L["Gier"], function(r) answer(r, "G") end)
    row.bidEdit = W.LineEdit(row, BUTTON_W)
    row.bidEdit:SetNumeric(true)
    row.bidEdit:SetMaxLetters(6)   -- a bid is at most 999999 (Points.lua MAX_AMOUNT)
    row.bidEdit:SetScript("OnEnterPressed", function() bid(row) end)
    row.bidBtn = button(row, L["Bieten##Knopf"], function() bid(row) end)
    -- the answers of another loot addon's session (ForeignCouncil.lua): up to MAX_OPTIONS, labelled by it
    row.opts = {}
    for k = 1, MAX_OPTIONS do row.opts[k] = button(row, "", function(r) answer(r, k) end) end
    row.pass = button(row, L["Passen"], function(r) answer(r, "P") end)
    row.status = W.Text(row, T.FONT.text, WIDTH - 2 * PAD)
    row.status:SetJustifyH("CENTER")
    row.leader = W.Text(row, T.FONT.body, WIDTH - 2 * PAD)
    row.leader:SetPoint("TOPLEFT", PAD, UNDER_BAR)
    row.leader:SetJustifyH("CENTER")
    row:Hide()
    return row
end

local function build()
    F = W.Window("AmisiaRollWindow", WIDTH, TOP + ROW_H + 4, { title = L["Würfeln"], strata = "DIALOG", escape = false,
        onDragStop = savePlace, resize = W.ScaleSetting("rollwin.scale") })
    F:SetScript("OnHide", function()
        -- the X closes it at any time: the rounds go, a new round opens it again
        rounds = {}
        if ticker then ticker:Cancel(); ticker = nil end
    end)
    for i = 1, MAX_ROWS do rows[i] = buildRow(i) end
    F.rows = rows
    -- the way to its switches (D-166): the section "Würfel-Fenster", under the rounds
    F.settings = W.SettingsLink(F, "rollwin")
    F.settings:SetPoint("BOTTOMRIGHT", -PAD, FOOT_Y)
    place()
    applyScale()
end

-- The status line of a round: the result, what this client did, the lockdown, the end of the clock.
-- The word of a roll: another loot addon's label, else Mainspec or Offspec.
local function rollWord(r)
    local g = r.ranges and r.ranges[r.choice]
    return g and g.label or (r.choice == "MS" and L["Mainspec"] or L["Offspec"])
end

local function statusOf(r)
    if r.done then
        -- the own number stays beside the result (user 2026-12-10: "anzeigen was man selbst gewürfelt")
        local mine = ""
        if (r.choice == "MS" or r.choice == "OS") and r.rolled then
            mine = GREY .. L[" · Du: %s %d"]:format(rollWord(r), r.rolled) .. "|r"
        end
        return GOLD .. (r.result or L["Runde vorbei."]) .. "|r" .. mine
    end
    local parts = {}
    if r.choice == "MS" or r.choice == "OS" then
        local word = rollWord(r)
        parts[#parts + 1] = r.rolled and L["Gewürfelt: %s %d"]:format(word, r.rolled) or L["Gewürfelt: %s"]:format(word)
    elseif r.choice == "P" then
        parts[#parts + 1] = L["Gepasst."]
    elseif r.choice == "N" then
        parts[#parts + 1] = L["Gesagt: Bedarf."]
    elseif r.choice == "G" then
        parts[#parts + 1] = L["Gesagt: Gier."]
    elseif r.choice == "B" then
        parts[#parts + 1] = L["Geboten: %d."]:format(r.amount or 0)
    elseif type(r.choice) == "number" and r.options and r.options[r.choice] then
        parts[#parts + 1] = L["Geantwortet: %s."]:format(r.options[r.choice])
    end
    if r.note then parts[#parts + 1] = r.note end
    local text = table.concat(parts, " ")
    if now() >= r.endsAt then return GREY .. (text ~= "" and (text .. " ") or "") .. L["Zeit abgelaufen."] .. "|r" end
    if locked() then return ORANGE .. L["Würfeln erst nach dem Kampf."] .. "|r" .. (text ~= "" and (" " .. text) or "") end
    return text
end

local function priceText(word, n)
    if n then return L["%s: %d GP"]:format(word, n) end
    return word
end

-- Who leads round r: the entries of the best roll (several at the same standing) from what was read
-- here, in the lead's own round from its ranking (hand rolls and practice rolls count there too).
local function leadersOf(r)
    if not r.own then
        local best = r.rolls and r.rolls[1]
        local out = {}
        for _, e in ipairs(best and r.rolls or {}) do
            if e.rank == best.rank and e.value == best.value then out[#out + 1] = e end
        end
        return out
    end
    local cur = ownRound(r)
    if not cur then return {} end
    if not r.ranked or r.rankedSeq ~= cur.seq or now() - r.rankedAt >= RANK_EVERY then
        local out = {}
        local list = ns.RollRanking(cur)
        for _, e in ipairs(list) do
            if e.rank ~= list[1].rank or e.value ~= list[1].value
                or ns.PlusLabel(cur, e.name) ~= ns.PlusLabel(cur, list[1].name) then break end
            out[#out + 1] = e
        end
        r.ranked, r.rankedSeq, r.rankedAt = out, cur.seq, now()
    end
    return r.ranked
end

-- "Vorn: Anna Stein 18 (Mainspec)", the name in its class colour.
local function leaderText(r)
    local list = leadersOf(r)
    local best = list[1]
    if not best then return GREY .. L["Noch kein Wurf."] .. "|r" end
    local names = {}
    for i = 1, math.min(#list, LEAD_NAMES) do names[i] = ns.ClassColored(list[i].name, list[i].class) end
    local who = table.concat(names, ", ") .. (#list > LEAD_NAMES and (" +%d"):format(#list - LEAD_NAMES) or "")
    local g = r.ranges and r.ranges[best.kind]
    local kind = best.rank == "SR" and L["Reserviert"] or (g and g.label) or (best.kind == "MS" and L["Mainspec"] or L["Offspec"])
    return L["Vorn: %s %d (%s)"]:format(who, best.value, kind)
end

-- The shown ones of items under each other from y: PER_LINE in a line, all of one width, every line in the
-- middle; four stand two by two. Returns the offset under the last line.
local function placeButtons(row, items, y)
    local shown = {}
    for _, b in ipairs(items) do if b:IsShown() then shown[#shown + 1] = b end end
    local lines = math.max(1, math.ceil(#shown / PER_LINE))
    local each = math.ceil(#shown / lines)
    for i = 1, lines do
        local line = {}
        for k = (i - 1) * each + 1, math.min(i * each, #shown) do line[#line + 1] = shown[k] end
        local w = #line * BUTTON_W + math.max(0, #line - 1) * BUTTON_GAP
        -- the bid's edit box is a little lower than a button: in the middle of the line
        for k, b in ipairs(line) do
            local low = math.floor((T.BUTTON_H - (b:GetHeight() or T.BUTTON_H)) / 2)
            if low > 0 then line[k] = { b, y = y - low } end
        end
        W.Row(row, line, BUTTON_GAP, math.floor((WIDTH - w) / 2), y)
        y = y - T.BUTTON_H - (i < lines and BUTTON_GAP or 0)
    end
    return y
end

local function fillRow(row, r)
    row.r = r
    -- a row taking another round starts with an empty bid field (no amount of the round before)
    if row.bidFor ~= r then
        row.bidFor = r
        row.bidEdit:SetText("")
    end
    if not r.name then
        -- read once the client has the item (asked for on the first try)
        local name, link, quality, icon = itemInfo(r.item, not r.asked)
        r.asked = true
        r.name, r.link, r.quality, r.icon = name, link or r.link, quality, icon or r.icon
    end
    local color = r.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[r.quality]
    local label = (r.name or ("Item " .. tostring(ns.ItemID(r.item) or "?"))) .. (r.copies and (" (%dx)"):format(r.copies) or "")
    row.name:SetText(color and color.hex and (color.hex .. label .. "|r") or label)
    row.icon:SetTexture(r.icon or 134400)
    row.hint:SetText(r.hints and r.hints.text or "")
    local left = math.max(0, r.endsAt - now())
    local frac = r.done and 0 or math.min(1, left / math.max(1, r.secs))
    row.fill:SetWidth(math.max(1, row.fillW * frac))
    row.fill:SetShown(frac > 0)
    row.time:SetText(r.done and "" or ("%d s"):format(math.ceil(left)))
    -- the buttons of the round's kind
    local rolling = r.art == "R" or r.tie ~= nil
    local act = canAct(r)
    local rolled = r.choice == "MS" or r.choice == "OS"
    local ranges = r.ranges
    row.ms:SetShown(rolling and not r.done and (not ranges or ranges.MS ~= nil))
    row.os:SetShown(rolling and not r.done and (not ranges or ranges.OS ~= nil))
    if row.ranged ~= r or row.rangedRev ~= r.rev then
        -- another loot addon's labels and ranges, else Mainspec and Offspec
        row.ranged, row.rangedRev = r, r.rev
        row.ms:SetText(ranges and ranges.MS and ranges.MS.label or L["Mainspec"])
        row.os:SetText(ranges and ranges.OS and ranges.OS.label or L["Offspec"])
        for i, b in ipairs(row.opts) do
            local text = r.options and r.options[i]
            if text then b:SetText(text) end
        end
    end
    for i, b in ipairs(row.opts) do
        b:SetShown(r.art == "C" and r.options ~= nil and r.options[i] ~= nil and not r.done)
        b:SetEnabled(act and r.choice ~= "P")
    end
    row.need:SetShown(r.art == "N" and not r.tie and not r.done)
    row.greed:SetShown(r.art == "N" and not r.tie and not r.done)
    row.bidEdit:SetShown(r.art == "B" and not r.tie and not r.done)
    row.bidBtn:SetShown(r.art == "B" and not r.tie and not r.done)
    row.pass:SetShown(not r.done)
    if r.art == "N" and row.priced ~= r then
        row.priced = r
        row.need:SetText(priceText(L["Bedarf"], r.cost))
        row.greed:SetText(priceText(L["Gier"], r.costOS))
    end
    -- a roll is final (a second one would not count); a pass can still be followed by a roll; a bid
    -- stands (a pass would not take it back at the loot lead, as !pass in a bid round)
    row.ms:SetEnabled(act and not rolled)
    row.os:SetEnabled(act and not rolled)
    row.pass:SetEnabled(act and not rolled and r.choice ~= "P" and r.choice ~= "B")
    row.need:SetEnabled(act)
    row.greed:SetEnabled(act)
    row.bidBtn:SetEnabled(act)
    row.leader:SetShown(rolling and not r.done)
    if rolling and not r.done then row.leader:SetText(leaderText(r)) end
    local under = placeButtons(row, { row.ms, row.os, row.need, row.greed, row.bidEdit, row.bidBtn,
        row.opts[1], row.opts[2], row.opts[3], row.opts[4], row.pass }, UNDER_BAR - (rolling and LEAD_H or 0))
    -- a finished round: the result in the bar's place, the row shorter
    local statusY = r.done and DONE_Y or under - STATUS_GAP
    row.bar:SetShown(not r.done)
    row.status:ClearAllPoints()
    row.status:SetPoint("TOPLEFT", PAD, statusY)
    row.status:SetText(statusOf(r))
    row:SetHeight(r.done and DONE_H or STATUS_H - statusY)
    row:Show()
end

refresh = function()
    if not F then return end
    -- rounds whose time is over leave
    local t = now()
    local keep = {}
    for _, r in ipairs(rounds) do
        if not r.done and t >= r.endsAt and not r.closeAt then r.closeAt = r.endsAt + GRACE end
        if not (r.closeAt and t >= r.closeAt) then keep[#keep + 1] = r end
    end
    rounds = keep
    if #rounds == 0 then
        if F:IsShown() then F:Hide() end
        return
    end
    local y = TOP
    for i = 1, MAX_ROWS do
        local row = rows[i]
        if rounds[i] then
            fillRow(row, rounds[i])
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -y)
            y = y + row:GetHeight()
        else
            row.r = nil
            row:Hide()
        end
    end
    F:SetHeight(y + T.CHIP_H + FOOT_Y)
end

local function show()
    if not F then build() end
    applyScale()
    if not F:IsShown() then F:Show() end
    -- a new round brings the window to the front, also when it was open already: over the main window
    -- (W.AboveMain), but in its own layer otherwise, so the game's questions (bind on pickup) stay on top
    W.AboveMain(F)
    F:Raise()
    if not ticker then ticker = C_Timer.NewTicker(TICK, ns.Perf.Wrap("Ticker RollWindow", refresh)) end
    refresh()
end

---------------------------------------------------------------------------
-- A round starts and ends (on every client with the window)
---------------------------------------------------------------------------
-- The running round leaves: a new round replaces it.
local function dropRunning()
    local keep = {}
    for _, r in ipairs(rounds) do
        if r.done then keep[#keep + 1] = r else r.dropped = true end
    end
    rounds = keep
end

-- A round from the fields of WS (checked by Comm.lua): lead is the trusted sender (its group
-- spelling), leadRaw the sender to whisper to; opts.own the lead's own round, opts.test a test round
-- (nothing sent). Returns the round when the window shows it.
local function startRound(f, lead, leadRaw, opts, arrived)
    opts = opts or {}
    local flags = f[5] or "-"
    local r = { rid = f[1], item = f[2], secs = tonumber(f[3]) or 20, art = f[4], reservers = splitNames(f[6]),
                min = tonumber(f[7]), cost = f[4] == "N" and tonumber(f[7]) or nil, costOS = tonumber(f[8]),
                sealed = flags:find("S", 1, true) and true or nil, lead = lead, leadRaw = leadRaw,
                own = opts.own, test = opts.test, foreign = opts.foreign, fnote = opts.note, practice = opts.practice }
    if r.art ~= "B" then r.min = nil end
    if flags:find("T", 1, true) then r.tie = splitNames(f[9]) end
    -- F-274: the copies of the item (field 10, 2-5)
    local copies = tonumber(f[10])
    if copies and copies >= 2 and copies <= 5 then r.copies = math.floor(copies) end
    r.startAt = arrived or now()
    r.endsAt = r.startAt + r.secs
    -- another loot addon's round (D-209): its name, ranges, answers and how an answer goes back
    r.foreignAddon, r.ranges, r.options, r.answerFn, r.onRolled = opts.addon, opts.ranges, opts.options, opts.answerFn, opts.onRolled
    r.key = opts.key
    -- the items of one session of another loot addon stand side by side; anything else replaces the running round
    if not opts.keep then dropRunning() end
    -- a tie-break shows only to those tied
    if r.tie and not among(r.tie, me()) then
        refresh()
        return nil
    end
    -- F-247: full bags are told to the loot lead at the start (a won item could not reach them), even when
    -- the window then stays shut (rollwin.onlyMine): a roll typed in the chat counts as well
    if not opts.test and not opts.foreign and not opts.practice and bagsFull() then
        if opts.own then
            local cur = ownRound(r)
            if cur and markFull then markFull(cur, me()) end
        else
            ns.CommSend("WF", { r.rid }, "WHISPER", leadRaw, { ttl = FULL_TTL, key = "WF:" .. r.rid })
        end
    end
    local ok, hints = pcall(hintsOf, r)
    if not ok then report(hints) hints = { text = "", mine = false } end
    r.hints = hints
    if not opts.own and not opts.test and not r.tie and ns.Get("rollwin.onlyMine") and not hints.mine then
        refresh()
        return nil
    end
    table.insert(rounds, 1, r)
    -- too many rows: a finished one goes first, else the oldest (marked, so its session sends no answer for it)
    while #rounds > MAX_ROWS do
        local drop
        for i = #rounds, 1, -1 do
            if rounds[i].done then drop = i break end
        end
        -- then one this client has answered already
        for i = #rounds, 1, -1 do
            if drop then break end
            if rounds[i].choice ~= nil then drop = i end
        end
        drop = drop or #rounds
        rounds[drop].dropped = true
        table.remove(rounds, drop)
    end
    if ns.Get("rollwin.sound") and type(PlaySound) == "function" and SOUNDKIT then
        local kit = SOUNDKIT.UI_BONUS_LOOT_ROLL_START or SOUNDKIT.RAID_WARNING
        if kit then pcall(PlaySound, kit) end
    end
    show()
    return r
end

-- "Gewinner: Anna (95, MS)", "Gewinner: Anna (60 DKP)", "Gewinner: Anna (Bedarf)", "Gleichstand.",
-- "Niemand hat gewürfelt."
local function resultText(winner, res, how, more)
    if how == "X" then return L["Runde abgebrochen."] end
    if res == "T" then return L["Gleichstand: es folgt ein Stechen."] end
    if not winner or winner == "-" then return L["Kein Gewinner."] end
    -- F-274: the further winners of a round with copies (WE field 5)
    local others = splitNames(more)
    local tail = #others > 0 and (", " .. table.concat(others, ", ")) or ""
    local value, kind = (res or ""):match("^(%d*):(%u+)$")
    local what
    if kind == "BID" then
        what = L["%d DKP"]:format(tonumber(value) or 0)
    elseif kind == "NEED" then
        what = L["Bedarf"]
    elseif kind == "GREED" then
        what = L["Gier"]
    elseif kind and tonumber(value) then
        what = ("%d, %s"):format(tonumber(value), kind)
    end
    if what then return L["Gewinner: %s (%s)"]:format(winner, what) .. tail end
    return L["Gewinner: %s"]:format(winner) .. tail
end

-- The end of round rid from lead (WE), or of the own round (own = true). The sender must be the
-- round's lead (ns.SameNameIn: "Fraktur Stein" never ends the round of "Fraktur").
local function endRound(rid, lead, winner, res, own, how, more)
    local roster = ns.GroupRoster()
    for _, r in ipairs(rounds) do
        if r.rid == rid and not r.done and not r.test
            and ((own and r.own) or (not own and not r.own and lead and r.lead and ns.SameNameIn(r.lead, lead, roster))) then
            r.done = true
            r.result = resultText(winner, res, how, more)
            r.closeAt = now() + WINNER_FOR
            refresh()
            return r
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- The loot lead's side
---------------------------------------------------------------------------
-- A comma list of the names that fit room bytes (at most max), or "-".
local function nameList(names, max, room)
    local out, used = {}, 0
    for _, n in ipairs(names or {}) do
        n = ns.FullName(n)
        if okName(n) and #out < max then
            local add = #n + (#out > 0 and 1 or 0)
            if used + add > room then break end
            out[#out + 1] = n
            used = used + add
        end
    end
    return #out > 0 and table.concat(out, ",") or "-"
end

local function amount(n)
    n = tonumber(n)
    if not n or n < 0 or n > 9999999 then return "-" end
    return tostring(math.floor(n + 0.5))
end

-- The fields of WS for round r, at most 250 bytes: the tie-break's names first, then as many
-- reservers as fit.
local function wsFields(r)
    local art = r.mode == "bid" and "B" or (r.mode == "pr" and "N") or "R"
    local flags = (r.only and "T" or "") .. (r.seal and "S" or "")
    local f7 = r.mode == "bid" and amount(r.min or 0) or (r.mode == "pr" and amount(r.cost)) or "-"
    local f8 = r.mode == "pr" and amount(r.costOS) or "-"
    local fields = { r.wid, itemString(r.link) or ("item:" .. tostring(r.item)), tostring(r.seconds), art,
                     flags ~= "" and flags or "-", "-", f7, f8, "-" }
    -- F-274: the copies (old clients read nine fields and leave it)
    if r.copies and r.copies > 1 then fields[10] = tostring(r.copies) end
    local function room() return MSG_BYTES - #("1WS\t" .. table.concat(fields, "\t")) + 1 end
    if r.onlyList then fields[9] = nameList(r.onlyList, MAX_TIE, room()) end
    fields[6] = nameList(r.reserved, MAX_RESERVERS, room())
    return fields
end

-- Whether name is among the tie-break's names of round r.
local function tiedIn(r, name)
    if not r.only then return true end
    local roster = r.roster or ns.GroupRoster()
    for n in pairs(r.only) do
        if ns.SameNameIn(n, name, roster) then return true end
    end
    return false
end

local function changed(r)
    if ns.OnRollChanged then ns.OnRollChanged(r) end
    if ns.CurrentPage and ns.CurrentPage() == "rolls" and ns.Refresh then ns.Refresh() end
end

-- An answer from a raider's window (or the lead's own) in round r: a pass is noted for the tally (and
-- in a need/greed round takes the entry out, as !pass); need, greed and a bid go through the very
-- functions of the whispered words, with their checks and replies (PointsRounds.lua). sender is the
-- raw sender (the reply goes there), name its group spelling (who the entry is: a realm ending on
-- the sender must not lose the answer).
takeAnswer = function(r, sender, name, what, value)
    if not tiedIn(r, name) then return end
    r.passed = r.passed or {}
    if what == "P" then
        r.passed[name] = true
        if r.mode == "pr" and ns.PointsChatWord then ns.PointsChatWord("pass", sender, "", "WHISPER", name) end
    elseif (what == "N" or what == "G") and r.mode == "pr" then
        r.passed[name] = nil
        if ns.PointsChatWord then ns.PointsChatWord(what == "N" and "need" or "greed", sender, "", "WHISPER", name) end
    elseif what == "B" and r.mode == "bid" then
        r.passed[name] = nil
        if ns.PointsChatWord then ns.PointsChatWord("bid", sender, tostring(value or ""), "WHISPER", name) end
    else
        return
    end
    changed(r)
end

-- F-247: name (its group spelling) said at the start of round r that its bags are full.
markFull = function(r, name)
    if not name or not tiedIn(r, name) then return end
    r.full = r.full or {}
    r.full[name] = true
    changed(r)
end

-- The names of round r with full bags whose spelling matches name (the winner), or nil.
local function fullOne(r, name)
    if not r.full or not name then return nil end
    if r.full[name] then return name end
    local roster = r.roster or ns.GroupRoster()
    for n in pairs(r.full) do
        if ns.SameNameIn(n, name, roster) then return n end
    end
    return nil
end

-- F-273: whether name (any spelling of the group) said at the start of round r that its bags are full
-- (the lead's roll frame marks the row and the question before the hand-out warns).
function ns.RollBagsFull(r, name)
    return r ~= nil and fullOne(r, name) ~= nil
end

-- The channel a round of this client goes out on, or nil: in a raid the verified loot lead (the checks of "Wer
-- braucht das?") sends to RAID, with an officer's rank, as the raiders trust only an officer; in a group of five (user
-- 2026-12-16, 2026-12-18) its leader, its master looter (ns.IsPartyLootName) or an officer sends to PARTY: whoever may
-- start a round there opens the window for the others too.
local function roundChannel()
    if not (ns.CommReady and ns.CommReady()) or not ns.IsOfficerView() then return nil end
    if ns.HomeRaid() then
        return ns.NeedCanAsk and ns.NeedCanAsk() and "RAID" or nil
    end
    if not ns.HomeGroup() then return nil end
    if ns.IsPartyLootName and ns.IsPartyLootName(me()) then return "PARTY" end
    return ns.SelfIsOfficer and ns.SelfIsOfficer() and "PARTY" or nil
end
ns.RollRoundChannel = roundChannel

-- Rolls.lua: a round started. It goes to the raid or the group (roundChannel); the lead's own small window shows it
-- too (rollwin.self). In a group of five his own window opens also when the round cannot go out (r.alone), and a line
-- says why the others get none.
local saidAlone, saidRaid = false, {}

-- Why a round in a raid cannot go out (F-338): the reason's code and a sentence for the loot lead.
local function raidWhy()
    if not (ns.CommReady and ns.CommReady()) then return "off", L["Addon-Nachrichten sind aus."] end
    if not ns.IsOfficerView() then return "view", L["Die Offiziersansicht ist aus."] end
    if not ns.NeedCanAsk then return nil end
    local can, _, code = ns.NeedCanAsk()
    if can then return nil end
    if code == "rank" then return code, L["Ohne Offiziersrang in der Gilde nehmen die Raider sie nicht an."] end
    if code == "lead" then return code, L["Du bist nicht die Lootleitung (Raidleitung, Plündermeister oder \"Immer ich\")."] end
    return code or "?", L["Nur in einer eigenen Raidgruppe."]
end

function ns.RollWindowStarted(r)
    if not r or r.done then return end
    r.wid = ("%04x"):format(math.random(0, 65535))
    r.passed = {}
    local channel = roundChannel()
    local fields = wsFields(r)
    local function own()
        if ns.Get("rollwin.enabled") and ns.Get("rollwin.self") then startRound(fields, me(), nil, { own = true }) end
    end
    if not channel then
        if ns.HomeRaid() and not inPvP() then
            -- the lead hears why once per reason (F-338: before, the raiders simply got no window)
            local code, why = raidWhy()
            if code and not saidRaid[code] then
                saidRaid[code] = true
                ns.msg(L["Würfel-Fenster: Die Raider bekommen keins. %s /roll zählt trotzdem."]:format(why))
            end
            return
        end
        if not ns.HomeGroup() or inPvP() then return end
        r.alone = true
        if not saidAlone then
            saidAlone = true
            ns.msg(L["Würfel-Fenster: Bei den anderen geht es nur auf, wenn du die Gruppe leitest, Plündermeister bist oder einen Offiziersrang hast. /roll zählt trotzdem."])
        end
        own()
        return
    end
    -- held by the lockdown (or the throttle), it falls after a few seconds: the raiders' clocks start
    -- when it arrives, so a late round would show more time than the lead's round has left
    -- it goes before every other waiting message, and a start that falls all the same is said (F-338: after a boss kill
    -- the queue was full and the start fell after 5 s without a word)
    local function lost()
        ns.msg(L["Würfel-Fenster: Die Runde für %s ging nicht rechtzeitig raus, die anderen sehen kein Fenster. /roll zählt trotzdem."]
            :format(r.link or r.name or "?"))
    end
    -- a lead by "Immer ich" tells the raid first (F-340: a raider who joined later refused his rounds)
    if channel == "RAID" and ns.RaidHelloForRound then ns.RaidHelloForRound() end
    if not ns.CommSend("WS", fields, channel, nil, { ttl = math.min(r.seconds, START_TTL), key = "WS", first = true, lost = lost }) then
        lost()
        return
    end
    r.wsSent, r.wsChan = true, channel
    own()
end

-- F-279: a practice round (Rolls.lua) opens only the lead's own window; nothing is sent.
function ns.RollWindowPractice(r)
    if not r or r.done then return end
    r.wid = ("%04x"):format(math.random(0, 65535))
    r.passed = r.passed or {}
    startRound(wsFields(r), me(), nil, { own = true, practice = true })
end

-- The result field of WE for finished round r.
local function resultField(r)
    if r.tie and not r.winner then return "T" end
    if not r.winner then return "-" end
    local top = ns.RollRanking(r)[1]
    if not top then return "-" end
    if r.mode == "bid" then return ("%d:BID"):format(tonumber(top.value) or 0) end
    if r.mode == "pr" then return top.kind == "OS" and ":GREED" or ":NEED" end
    local v = tonumber(top.value)
    if not v or v < 0 or v > 9999999 then return "-" end
    return ("%d:%s"):format(v, top.rank or top.kind or "MS")
end

-- RollWatch.lua: the trusted loot lead (lead, its raw sender leadRaw) started a round with Gargul,
-- s = { link, secs, note }. Shown unless the window or rollwin.foreign is off, or an Amisia round runs
-- (it goes first; the lead who started the item with both addons gives no second window). Returns
-- the round when the window shows it.
function ns.RollWindowForeign(s, lead, leadRaw, arrived)
    if not ns.Get("rollwin.enabled") or not ns.Get("rollwin.foreign") or inPvP() then return nil end
    if type(s) ~= "table" or not lead then return nil end
    local t = now()
    local item = itemString(s.link)
    if not item then return nil end
    local roster = ns.GroupRoster()
    for _, r in ipairs(rounds) do
        if not r.done and not r.foreign and t < r.endsAt then return nil end
        -- the same round from its chat line and its addon message (D-209): one row; a key (a session's
        -- item) is the same round too
        if not r.done and r.foreign and t < r.endsAt and r.lead and ns.SameNameIn(r.lead, lead, roster)
            and ((s.key and r.key == s.key) or (not s.key and ns.ItemID(r.item) == ns.ItemID(item))) then
            -- what the second sight brings (the addon message after the chat line, a reroll of a session's
            -- item): its ranges, answers and callbacks; the row redraws its buttons
            if s.ranges then r.ranges, r.art = s.ranges, "R" end
            if s.options then r.options, r.art = s.options, "C" end
            if s.answerFn then r.answerFn = s.answerFn end
            if s.onRolled then r.onRolled = s.onRolled end
            -- the lead asks anew: the old answer and its clock are gone
            if s.reroll then
                r.choice, r.amount, r.note, r.rolled, r.awaitRoll, r.councilAnswered, r.closeAt = nil, nil, nil, nil, nil, nil, nil
                r.rolls = nil
                r.secs = math.max(5, math.min(120, math.floor(tonumber(s.secs) or r.secs)))
                r.startAt = arrived or t
                r.endsAt = r.startAt + r.secs
            end
            r.rev = (r.rev or 0) + 1
            refresh()
            return r
        end
    end
    local secs = math.max(5, math.min(120, math.floor(tonumber(s.secs) or 20)))
    local reserved = ns.ReservedBy and ns.ReservedBy(ns.ItemID(item)) or {}
    local f = { ("%04x"):format(math.random(0, 65535)), item, tostring(secs), "R", "-",
                nameList(reserved, MAX_RESERVERS, 200), "-", "-", "-" }
    if s.art == "C" then f[4] = "C" end
    return startRound(f, lead, leadRaw, { foreign = true, note = s.note, addon = s.addon, ranges = s.ranges, options = s.options,
                                          answerFn = s.answerFn, onRolled = s.onRolled, key = s.key, keep = s.keep }, arrived)
end

-- ForeignRoll.lua, ForeignCouncil.lua: lead's award of item to winner: the row of that round says so
-- (also a finished one, until it closes). key: the round of a session's item instead of the item.
function ns.RollWindowForeignWinner(lead, item, winner, key)
    local roster = ns.GroupRoster()
    local hit
    for _, r in ipairs(rounds) do
        if r.foreign and r.lead and ns.SameNameIn(r.lead, lead, roster)
            and ((key and r.key == key) or (not key and ns.ItemID(r.item) == item)) then
            r.done = true
            r.result = L["Gewinner: %s"]:format(winner)
            r.closeAt = now() + WINNER_FOR
            hit = r
        end
    end
    if hit then refresh() end
    return hit
end

-- ForeignCouncil.lua: the session of lead ended: its rows end ("Runde vorbei.") unless a winner is shown.
function ns.RollWindowForeignSessionEnd(lead)
    local roster = ns.GroupRoster()
    local hit
    for _, r in ipairs(rounds) do
        if r.foreign and r.key and not r.done and r.lead and ns.SameNameIn(r.lead, lead, roster) then
            r.done = true
            r.result = L["Runde vorbei."]
            r.closeAt = now() + WINNER_FOR
            hit = r
        end
    end
    if hit then refresh() end
    return hit
end

-- RollWatch.lua: lead said "Stop your rolls!": its rounds end ("Runde vorbei.", the winner comes from
-- the other addon in the chat).
function ns.RollWindowForeignEnd(lead)
    local roster = ns.GroupRoster()
    local hit
    for _, r in ipairs(rounds) do
        if r.foreign and not r.done and r.lead and ns.SameNameIn(r.lead, lead, roster) then
            r.done = true
            r.result = L["Runde vorbei."]
            r.closeAt = now() + WINNER_FOR
            hit = r
        end
    end
    if hit then refresh() end
    return hit
end

-- Rolls.lua: round r ended (time or Stopp); the raiders' windows show the winner.
function ns.RollWindowEnded(r)
    if not r or r.weSent or not (r.wsSent or r.practice or r.alone) then return end
    r.weSent = true
    local winner = okName(r.winner) and r.winner or "-"
    local res = resultField(r)
    -- F-274: the further winners of a round with copies as field 5 (old clients read four)
    local rest = {}
    for i = 2, #(r.winners or {}) do rest[#rest + 1] = r.winners[i] end
    local more = #rest > 0 and nameList(rest, 4, MSG_BYTES - #("1WE\t" .. table.concat({ r.wid, "D", winner, res }, "\t")) - 1) or nil
    if more == "-" then more = nil end
    local fields = { r.wid, "D", winner, res }
    if more then fields[5] = more end
    -- a group that became a raid meanwhile hears the end in the raid (its members take PARTY no more there)
    local channel = ns.HomeRaid() and "RAID" or r.wsChan or "RAID"
    if r.wsSent then ns.CommSend("WE", fields, channel, nil, { ttl = END_TTL, key = "WE:" .. r.wid, first = true }) end
    endRound(r.wid, nil, winner, res, true, "D", more)
    for _, w in ipairs(r.winners or (winner ~= "-" and { winner }) or {}) do
        if fullOne(r, w) then
            ns.msg(L["%s hatte bei Rundenbeginn volle Taschen: erst Platz schaffen lassen, dann das Item geben."]:format(w))
        end
    end
end

-- "passt: 3 · ohne Antwort: 5" for the roll window of the loot lead while the raiders' windows have
-- round r; nil otherwise. Without an answer: raiders with Amisia (from this version on) in the
-- group, among the tied in a tie-break, that neither rolled, bid, said need or greed nor passed.
function ns.RollWindowTally(r)
    if not r or not (r.wsSent or r.practice) then return nil end
    local roster = r.roster or ns.GroupRoster()
    -- the keys of a set by their lower first name, once per call: ns.SameNameIn matches no key
    -- with another first name
    local byFirst = {}
    local function keysOf(set)
        local idx = byFirst[set]
        if not idx then
            idx = {}
            for k in pairs(set) do
                local n = ns.FullName(k)
                if n then
                    local f = n:match("^(%S+)"):lower()
                    idx[f] = idx[f] or {}
                    idx[f][#idx[f] + 1] = k
                end
            end
            byFirst[set] = idx
        end
        return idx
    end
    local function inSet(set, name)
        if not set then return false end
        local n = ns.FullName(name)
        if not n then return false end
        if set[name] ~= nil then return true end
        for _, k in ipairs(keysOf(set)[n:match("^(%S+)"):lower()] or {}) do
            if ns.SameNameIn(k, name, roster) then return true end
        end
        return false
    end
    local passed = 0
    for name in pairs(r.passed or {}) do
        if not inSet(r.rolls, name) then passed = passed + 1 end
    end
    local missing = 0
    -- a practice round (F-279): its practice raiders and the player are the group with Amisia
    for _, name in ipairs(r.practice and r.roster or (ns.AmisiaInGroup and ns.AmisiaInGroup(SINCE)) or {}) do
        if tiedIn(r, name) and not inSet(r.rolls, name) and not inSet(r.passed, name) then missing = missing + 1 end
    end
    local line = L["passt: %d · ohne Antwort: %d"]:format(passed, missing)
    if r.full then
        local names = {}
        for n in pairs(r.full) do names[#names + 1] = n end
        if #names > 0 then
            table.sort(names)
            line = line .. " · " .. L["Taschen voll: %s"]:format(table.concat(names, ", "))
        end
    end
    return line
end

---------------------------------------------------------------------------
-- Messages
---------------------------------------------------------------------------
-- a round comes from the raid, or in a group of five from the group (user 2026-12-16)
local function groupChan(chan)
    return chan == "RAID" or (chan == "PARTY" and not ns.HomeRaid())
end

-- An answer to round r from name: a guild member's; in a group of five anyone's of the group (the round went to all).
local function fromMember(r, name, fn)
    if r.wsChan == "PARTY" then return fn(true) end
    ns.TrustWait(name, "member", fn)
end

ns.CommOn("WS", function(sender, f, chan)
    if not groupChan(chan) or not ns.Get("rollwin.enabled") or inPvP() then return end
    local name = ns.TrustName(sender)
    if not name then return end
    local arrived = now()
    -- a group of five: from its leader or master looter without a look at the guild (only a window opens, as for another
    -- loot addon's round, D-209), from anybody else only with an officer's rank
    if chan == "PARTY" then
        if not ns.InMyGroup(name) then return end
        if ns.IsPartyLootName(name) then return startRound(f, name, sender, nil, arrived) end
        ns.TrustWait(name, "officer", function(ok)
            if ok and ns.Get("rollwin.enabled") and ns.InMyGroup(name) and not ns.HomeRaid() then
                startRound(f, name, sender, nil, arrived)
            end
        end)
        return
    end
    ns.TrustWait(name, "officer", function(ok)
        if not ok or not ns.Get("rollwin.enabled") or not ns.InMyGroup(name) then return end
        if not (ns.IsLootLeadName and ns.IsLootLeadName(name)) then return end
        startRound(f, name, sender, nil, arrived)
    end)
end)

ns.CommOn("WE", function(sender, f, chan)
    if not groupChan(chan) then return end
    local name = ns.TrustName(sender)
    if name then endRound(f[1], name, f[3], f[4], false, f[2], f[5]) end
end)

ns.CommOn("WA", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    local r = ns.CurrentRoll and ns.CurrentRoll()
    if not r or r.done or not r.wsSent or r.wid ~= f[1] then return end
    local name = ns.TrustName(sender)
    if not name then return end
    fromMember(r, name, function(ok)
        if not ok or not ns.InMyGroup(name) then return end
        local cur = ns.CurrentRoll and ns.CurrentRoll()
        if cur ~= r or r.done then return end
        takeAnswer(r, sender, name, f[2], f[3])
    end)
end)

-- F-247: a raider's bags were full at the start of the running round
ns.CommOn("WF", function(sender, f, chan)
    if chan ~= "WHISPER" then return end
    local r = ns.CurrentRoll and ns.CurrentRoll()
    if not r or r.done or not r.wsSent or r.wid ~= f[1] then return end
    local name = ns.TrustName(sender)
    if not name then return end
    fromMember(r, name, function(ok)
        if not ok or not ns.InMyGroup(name) then return end
        local cur = ns.CurrentRoll and ns.CurrentRoll()
        if cur ~= r or r.done then return end
        markFull(r, name)
    end)
end)

-- The kind of a roll low-high in round r: by the round's own ranges (another loot addon, D-209), else
-- 1-100 and 1-99; nil for any other range.
local function kindIn(r, low, high)
    if not r.ranges then return (low == 1 and high == 100 and "MS") or (low == 1 and high == 99 and "OS") or nil end
    for _, k in ipairs({ "MS", "OS" }) do
        local g = r.ranges[k]
        if g and low == g.min and high == g.max then return k end
    end
    return nil
end

local RANK = { SR = 3, MS = 2, OS = 1 }

-- A roll read in round r, as the loot lead counts it (Rolls.lua): the first one of a raider, in a tie-break
-- only of those tied, before the clock is over; reserved first, then mainspec, then the number.
local function noteRoll(r, name, class, value, kind)
    if r.own or now() >= r.endsAt or (r.tie and not among(r.tie, name)) then return end
    r.rolls = r.rolls or {}
    for _, e in ipairs(r.rolls) do
        if ns.SameNameInGroup(e.name, name) then return end
    end
    local e = { name = name, class = class, value = value, kind = kind, rank = among(r.reservers, name) and "SR" or kind }
    local at = #r.rolls + 1
    for i, o in ipairs(r.rolls) do
        if RANK[e.rank] > RANK[o.rank] or (e.rank == o.rank and value > o.value) then at = i break end
    end
    table.insert(r.rolls, at, e)
end

-- Another raider's roll: of the one running round it fits. With several (a session of another loot addon)
-- nobody can tell which item it was for, so none takes it.
local function othersRoll(name, value, low, high)
    local ok, class = ns.InGroup(name)
    if not ok then return end
    local hit, kind
    for _, r in ipairs(rounds) do
        local k = not r.done and (r.art == "R" or r.tie) and now() < r.endsAt and kindIn(r, low, high)
        if k then
            if hit then return end
            hit, kind = r, k
        end
    end
    if not hit then return end
    noteRoll(hit, ns.FullName(name), class, value, kind)
    refresh()
end

-- The own roll from the server's system line: the number for the status line; a /roll typed in
-- the chat counts as the click (a second roll would not count at the loot lead either).
ns.OnEvent("CHAT_MSG_SYSTEM", function(text)
    if #rounds == 0 then return end
    text = ns.Plain(text)
    if type(text) ~= "string" then return end
    if not matcher then matcher = ns.BuildMatcher(RANDOM_ROLL_RESULT) end
    local a = matcher(text)
    if not a then return end
    local value, low, high = tonumber(a[2]), tonumber(a[3]), tonumber(a[4])
    if not value then return end
    -- the own line: a first name alone counts while only one raider carries it (another raider's
    -- number never shows as the own, nor closes the own buttons)
    if not ns.SameNameInGroup(a[1], me()) then return othersRoll(a[1], value, low, high) end
    -- the rows that may take it: the one that asked first (its button), else the newest as before
    local cands = {}
    for i, r in ipairs(rounds) do
        if not r.done and (r.art == "R" or r.tie) and not r.rolled then cands[#cands + 1] = { r = r, i = i } end
    end
    table.sort(cands, function(p, q)
        local x, y = p.r.awaitRoll or math.huge, q.r.awaitRoll or math.huge
        if x ~= y then return x < y end
        return p.i < q.i
    end)
    for _, c in ipairs(cands) do
        local r = c.r
        do
            local kind = kindIn(r, low, high)
            if kind then
                noteRoll(r, me(), select(2, UnitClass("player")), value, kind)
                if r.choice ~= "MS" and r.choice ~= "OS" then r.choice = kind end
                if r.choice == kind then
                    r.rolled = value
                    if r.onRolled then
                        local ok, err = pcall(r.onRolled, r, value)
                        if not ok then report(err) end
                    end
                end
                refresh()
                return
            end
        end
    end
end)

ns.OnEvent("ADDON_RESTRICTION_STATE_CHANGED", function()
    refresh()
    -- the state is final only after the dispatch
    C_Timer.After(0, refresh)
end)
-- an item the client just loaded: its name, and the hints that need it (the upgrade)
ns.OnEvent("GET_ITEM_INFO_RECEIVED", function()
    if not (F and F:IsShown()) then return end
    for _, r in ipairs(rounds) do
        if not r.name and not r.done then
            local ok, hints = pcall(hintsOf, r)
            if ok then r.hints = hints end
        end
    end
    refresh()
end)

---------------------------------------------------------------------------
-- The test round, settings, command
---------------------------------------------------------------------------
local TEST_ART = { dkp = "B", gebot = "B", bid = "B", bedarf = "N", need = "N", epgp = "N" } -- l10n-ok: typed sub-words

-- A round only on this client, with an item (a link, else the hearthstone) and art "R", "B" or "N":
-- nothing is sent; Mainspec and Offspec roll for real (only the own chat shows it when alone).
function ns.RollWindowTest(link, art)
    art = art or "R"
    local my = me()
    local item = itemString(link) or ("item:" .. TEST_ITEM)
    local f = { "7e57", item, tostring(math.max(5, math.min(120, math.floor(tonumber(ns.Get("rolls.seconds")) or 20)))), art, "-", okName(my) and my or "-",
                art == "B" and "10" or (art == "N" and "50") or "-", art == "N" and "25" or "-", "-" }
    local r = startRound(f, nil, nil, { test = true })
    return r and F or nil
end

-- What tests and the snapshot scene reach: start and end a round as the messages do.
ns._rollWindow = { start = startRound, finish = endRound, rounds = function() return rounds end, refresh = function() refresh() end }

ns.RegisterSettings{ key = "rollwin", label = L["Würfel-Fenster"], order = 21, group = "raid", pages = { "rolls", "overview" }, items = {
    { key = "rollwin.enabled", type = "toggle", label = L["Würfel-Fenster zeigen, wenn die Lootleitung eine Runde startet"], default = true,
      tip = L["Ein kleines Fenster mit dem Item und den Knöpfen Mainspec (1-100), Offspec (1-99) und Passen. Gewürfelt wird über das Spiel, Passen geht nur an die Lootleitung."] },
    { key = "rollwin.onlyMine", type = "toggle", label = L["Nur zeigen, wenn reserviert, Upgrade oder Wunsch"], default = false, tip = L["Das Würfel-Fenster geht nur für Items auf, die du reserviert hast, die ein Upgrade für dich sind oder auf deiner Wunschliste stehen."] },
    { key = "rollwin.sound", type = "toggle", label = L["Ton, wenn das Fenster aufgeht"], default = true, tip = L["Spielt einen kurzen Ton, wenn eine Runde das Würfel-Fenster öffnet."] },
    { key = "rollwin.foreign", type = "toggle", label = L["Fenster auch bei Runden anderer Loot-Addons"], default = true,
      tip = L["Startet die Lootleitung eine Runde mit einem anderen Loot-Addon (seine Ansage im Raid), öffnet sich dein Fenster auch: Mainspec 1-100, Offspec 1-99."] },
    { key = "rollwin.self", type = "toggle", label = L["Auch bei eigenen Runden (Lootleitung)"], default = true, officer = true, tip = L["Die Lootleitung sieht das Würfel-Fenster auch bei ihren eigenen Runden und kann darin selbst würfeln."] },
    { key = "rollwin.scale", type = "slider", label = L["Größe des Würfel-Fensters (%)"], default = 100, min = 70, max = 150, step = 5,
      onChange = function() applyScale() end, tip = L["Größe des Würfel-Fensters in Prozent."] },
    { key = "rollwin.reset", type = "button", label = L["Position zurücksetzen##Würfel-Fenster"],
      run = function()
          ns.ResetRollWindowPosition()
          ns.msg(L["Würfel-Fenster: Position zurückgesetzt."])
      end, tip = L["Setzt das Würfel-Fenster an seinen Standardplatz zurück."] },
    { key = "rollwin.test", type = "button", label = L["Probe-Runde zeigen"],
      run = function()
          ns.RollWindowTest(nil, "R")
          ns.msg(L["Probe-Runde nur bei dir: nichts wird gesendet. Mainspec und Offspec würfeln wirklich (allein sieht das nur dein Chat)."])
      end, tip = L["Zeigt das Würfel-Fenster mit einem Item zur Probe, nur bei dir: nichts wird gesendet. Auch: /amisia wuerfeln test"] },
}}

ns.RegisterSlash("wuerfeln", { en = "rolltest", args = L["[test [Item-Link] [dkp|bedarf]|an|aus]"],   -- l10n-ok: the German command word
    desc = L["Würfel-Fenster: Probe nur bei dir, an- oder ausschalten"], run = function(rest, word)
        rest = ns.Plain(rest)
        rest = type(rest) == "string" and rest or ""
        local sub, tail = rest:match("^%s*(%S*)%s*(.-)%s*$")
        sub = (sub or ""):lower()
        if word == "rolltest" and sub ~= "on" and sub ~= "off" then sub, tail = "test", rest end
        if sub == "an" or sub == "on" then -- l10n-ok: typed sub-words
            ns.Set("rollwin.enabled", true)
            ns.msg(L["Würfel-Fenster an."])
        elseif sub == "aus" or sub == "off" then -- l10n-ok: typed sub-words
            ns.Set("rollwin.enabled", false)
            ns.msg(L["Würfel-Fenster aus. Runden der Lootleitung zeigen kein Fenster mehr; Einstellungen, Würfel-Fenster schaltet es wieder ein."])
        elseif sub == "test" then -- l10n-ok: typed sub-word
            local art = "R"
            for w in (tail or ""):gmatch("%S+") do
                if TEST_ART[w:lower()] then art = TEST_ART[w:lower()] end
            end
            if not ns.Get("rollwin.enabled") then ns.msg(L["Das Würfel-Fenster ist aus (Einstellungen, Würfel-Fenster); die Probe zeigt es trotzdem."]) end
            ns.RollWindowTest(tail, art)
            ns.msg(L["Probe-Runde nur bei dir: nichts wird gesendet. Mainspec und Offspec würfeln wirklich (allein sieht das nur dein Chat)."])
        elseif ns.ShowSettingsSection then
            ns.ShowSettingsSection("rollwin")
        end
    end })
end)
