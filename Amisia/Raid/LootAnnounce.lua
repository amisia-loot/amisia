-- Amisia loot lead: exactly one client per raid announces loot and answers !sr, without any sync: the master looter under master loot,
-- else the raid leader (officer view; loot.lead = "me" makes this client the lead when the leader has no Amisia). It names the items of
-- every corpse once in the raid chat with the reservers, then (need.ask) asks who needs them (Need.lua). Every client marks reserved
-- items on the roll frames with "SR".
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local LM = Enum and Enum.LootMethod or {}
local MASTER = LM.Masterlooter or 2
local FREE = LM.Freeforall or 0
local PERSONAL = LM.Personal or 5

local function lootMethod()
    local ok, method, partyID, raidID = ns.LootMethod()
    if not ok then return nil end
    -- as Need.lua and Sync.lua read it: a secret value counts as unknown
    local rolls = type(method) == "number" and method ~= MASTER and method ~= FREE and method ~= PERSONAL
    return method == MASTER, partyID, raidID, rolls
end

function ns.IsLootLead()
    if not IsInRaid() or not ns.IsOfficerView() then return false end
    if ns.Get("loot.lead") == "me" then return true end
    local over = ns.GroupLoot and ns.GroupLoot.Master()
    if over then return ns.SameName(over, ns.UnitFullName("player")) end
    local master, partyID, raidID = lootMethod()
    if master then
        if raidID then return UnitIsUnit("raid" .. raidID, "player") and true or false end
        if partyID then return partyID == 0 end
    end
    return UnitIsGroupLeader("player") and true or false
end

local KEEP = 12 * 3600       -- keys older than this fall out on the next write
local ITEM_KEY_FOR = 600     -- an item-list key (no usable source) holds this long
local MAX_LINES = 8          -- item lines of one announcement
local BATCH = 1.5            -- group loot rolls starting within this make one announcement
local TTL = 600

-- kept on ns, so a second load of this file (the tests' /reload) shares it
ns.lootAnnounced = ns.lootAnnounced or {}

local function store()
    local s = ns.Active and ns.Active()
    if s then
        s.announced = type(s.announced) == "table" and s.announced or {}
        return s.announced
    end
    return ns.lootAnnounced
end

local function seen(key)
    local t = store()[key]
    if not t then return false end
    local age = time() - t
    if age >= KEEP then return false end
    if key:sub(1, 2) == "i:" then return age < ITEM_KEY_FOR end
    return true
end

local function remember(keys)
    local into, t = store(), time()
    for k, at in pairs(into) do
        if t - (tonumber(at) or 0) >= KEEP then into[k] = nil end
    end
    for _, k in ipairs(keys) do into[k] = t end
end

local function reserversText(id, raid)
    local names, count = ns.ReservedBy(id)
    local shown, outside = {}, 0
    for _, name in ipairs(names) do
        local here = false
        for _, r in ipairs(raid) do
            if ns.SameName(r, name) then here = true break end
        end
        if here then
            local n = count[name] or 1
            shown[#shown + 1] = n > 1 and ("%s x%d"):format(name, n) or name
        else
            outside = outside + 1
        end
    end
    local text = #shown > 0 and ("SR: " .. table.concat(shown, ", ")) or L["frei##SR"]
    if outside > 0 then text = text .. L[" (+%d nicht im Raid)"]:format(outside) end
    return text, #shown > 0
end

local function items(n) return n == 1 and L["1 Item"] or L["%d Items"]:format(n) end

local function announce(head, links)
    local raid = ns.GroupRoster()
    local lines, reserved = { ("%s: %s"):format(head, items(#links)) }, 0
    for i, e in ipairs(links) do
        local text, here = reserversText(e.id, raid)
        if here then reserved = reserved + 1 end
        local prio = ns.Get("loot.prio") and ns.LootPrioShort and ns.LootPrioShort(e.id)
        if prio then text = text .. L[" · Prio: %s"]:format(prio) end
        if i <= MAX_LINES then lines[#lines + 1] = ("%d. %s %s"):format(i, e.link, text) end
    end
    if #links > MAX_LINES then lines[#lines + 1] = L["und %d weitere"]:format(#links - MAX_LINES) end
    for _, line in ipairs(lines) do ns.Say(line, "RAID", nil, { ttl = TTL }) end
    if ns.Get("loot.warning") and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then
        ns.Say(L["Loot: %s, %d reserviert. Liste im Schlachtzugschat."]:format(items(#links), reserved),
            "RAID_WARNING", nil, { ttl = TTL })
    end
    if ns.NeedAsk and ns.Get("need.ask") ~= false then
        local ids = {}
        for _, e in ipairs(links) do ids[#ids + 1] = e.id end
        ns.NeedAsk(ids)
    end
end

local function worth(link)
    link = ns.Plain(link)
    local id = ns.ItemID(link)
    if not id or ns.MATS[id] or ns.IGNORE[id] then return nil end
    local q = ns.LinkQuality(link)
    if not q or q < (tonumber(ns.Get("loot.quality")) or 4) then return nil end
    return id, link
end

local function plainString(v)
    v = ns.Plain(v)
    return (type(v) == "string" and v ~= "") and v or nil
end

local function sourceName(slot)
    if type(ns.LootSourceName) ~= "function" then return nil end
    local ok, name = pcall(ns.LootSourceName, slot)
    name = ok and plainString(name) or nil
    if name == "?" then return nil end
    return name
end

-- The items of the open loot window grouped by source, in slot order: { key, name, links }. Source: the slot's GUID, else the target's; without a usable
-- one (secret or missing) the sorted item ids are the key. Bag containers left out; with skipRules also items the loot rules hand out (D-37).
local function lootGroups(skipRules)
    local groups, byKey, loose = {}, {}, nil
    local sourceInfo = _G.GetLootSourceInfo
    for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        local id, link = worth(GetLootSlotLink(slot))
        if id and skipRules and ns.LootRuleTakes and ns.LootRuleTakes(id, ns.LinkQuality(link)) then id = nil end
        if id then
            local raw, hasApi = nil, type(sourceInfo) == "function"
            if hasApi then
                local ok, v = pcall(sourceInfo, slot)
                raw = ok and v or nil
            end
            local guid = plainString(raw)
            local secret = guid == nil and type(raw) ~= "nil"
            local key, name
            if guid then
                if not guid:find("^Item%-") then key, name = "g:" .. guid, sourceName(slot) end
            elseif not secret then
                local target = plainString(UnitGUID and UnitGUID("target"))
                if target then key, name = "g:" .. target, plainString(UnitName("target")) end
            end
            if not (guid and guid:find("^Item%-")) then
                local g
                if key then
                    g = byKey[key]
                    if not g then
                        g = { key = key, name = name, links = {} }
                        byKey[key] = g
                        groups[#groups + 1] = g
                    end
                else
                    if not loose then
                        loose = { links = {} }
                        groups[#groups + 1] = loose
                    end
                    g = loose
                end
                g.links[#g.links + 1] = { id = id, link = link }
            end
        end
    end
    if loose then
        local ids, set = {}, {}
        for _, e in ipairs(loose.links) do
            if not set[e.id] then set[e.id] = true; ids[#ids + 1] = e.id end
        end
        table.sort(ids)
        loose.key = "i:" .. table.concat(ids, ",")
    end
    return groups
end

local function lootHead(g)
    return g.name and ("Amisia Loot (%s)"):format(g.name) or "Amisia Loot"
end

local lootOpen = false

local function onLootOpened(_, isFromItem)
    lootOpen = true
    if isFromItem == true then return end
    if not ns.Get("loot.announce") or not ns.IsLootLead() then return end
    if ns.Get("loot.groupLoot") and select(4, lootMethod()) then return end
    for _, g in ipairs(lootGroups(true)) do
        if not seen(g.key) then
            announce(lootHead(g), g.links)
            remember({ g.key })
        end
    end
end
ns.OnEvent("LOOT_OPENED", function(...)
    onLootOpened(...)
    ns.Fire("LOOT_WINDOW")
end)
ns.OnEvent("LOOT_CLOSED", function()
    lootOpen = false
    ns.Fire("LOOT_WINDOW")
end)

function ns.LootAnnounceReady()
    if not (lootOpen and ns.IsOfficerView() and IsInRaid()) then return false end
    return #lootGroups() > 0
end

local function announceAgain()
    if not ns.IsOfficerView() then ns.msg(L["Ansagen nur in der Offiziersansicht."]) return end
    if not lootOpen then ns.msg(L["Kein Lootfenster offen."]) return end
    if not IsInRaid() then ns.msg(L["Ansagen nur im Raid."]) return end
    local groups = lootGroups()
    if #groups == 0 then ns.msg(L["Nichts anzusagen: kein Item ab der Qualitätsgrenze."]) return end
    for _, g in ipairs(groups) do
        announce(lootHead(g), g.links)
        remember({ g.key })
    end
end
ns.LootAnnounceAgain = announceAgain

local batch   -- { list = { { rollID, id, link, minute } } } while collecting

local function rollKey(rollID, minute) return ("r:%s:%d"):format(tostring(rollID), minute) end

-- A roll counts as announced when its id was announced within the last minutes (ids come back after a while).
local function rollSeen(rollID)
    local m = math.floor(time() / 60)
    for d = 0, 5 do
        if seen(rollKey(rollID, m - d)) then return true end
    end
    return false
end

local function flush()
    local b = batch
    batch = nil
    if not b or not IsInRaid() then return end
    local links, keys = {}, {}
    for _, e in ipairs(b.list) do
        if not rollSeen(e.rollID) then
            links[#links + 1] = e
            keys[#keys + 1] = rollKey(e.rollID, e.minute)
        end
    end
    if #links == 0 then return end
    announce(L["Amisia Würfeln"], links)
    remember(keys)
end

local function onStartRoll(rollID)
    rollID = ns.Plain(rollID)
    if type(rollID) ~= "number" then return end
    if not ns.Get("loot.announce") or not ns.Get("loot.groupLoot") or not ns.IsLootLead() then return end
    local fn = _G.GetLootRollItemLink
    if type(fn) ~= "function" then return end
    local ok, raw = pcall(fn, rollID)
    if not ok then return end
    local id, link = worth(raw)
    if not id or rollSeen(rollID) then return end
    if batch then
        for _, e in ipairs(batch.list) do
            if e.rollID == rollID then return end
        end
    else
        batch = { list = {} }
        C_Timer.After(BATCH, flush)
    end
    batch.list[#batch.list + 1] = { rollID = rollID, id = id, link = link, minute = math.floor(time() / 60) }
end
ns.OnEvent("START_LOOT_ROLL", onStartRoll)

-- Marks on the group loot roll frames (GroupLootFrame1-4 with .rollID and .IconFrame): the mark follows each OnShow, so a reused frame shows
-- its new roll's mark. textOf(frame) gives the text or nil; make(frame) the font string. Returns the function that tells the mark a frame shows.
function ns.RollFrameMark(textOf, point, y, color, make)
    local marks = setmetatable({}, { __mode = "k" })    -- roll frame -> font string
    local hooked = setmetatable({}, { __mode = "k" })

    local function markRoll(frame)
        local text = textOf(frame)
        local mark = marks[frame]
        if not text then
            if mark then mark:Hide() end
            return
        end
        if not mark and make then
            mark = make(frame)
            marks[frame] = mark
        elseif not mark then
            local parent = type(frame.IconFrame) == "table" and frame.IconFrame or frame
            mark = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            mark:SetPoint(point, parent, point, 1, y)
            mark:SetTextColor(color[1], color[2], color[3])
            marks[frame] = mark
        end
        mark:SetText(text)
        mark:Show()
    end

    local function onRollFrameShow(frame)
        local ok, err = pcall(markRoll, frame)
        if not ok then ns.ReportError(err) end
    end

    local function hookRollFrames()
        for i = 1, tonumber(_G.NUM_GROUP_LOOT_FRAMES) or 4 do
            local f = _G["GroupLootFrame" .. i]
            if type(f) == "table" and type(f.HookScript) == "function" and not hooked[f] then
                hooked[f] = true
                f:HookScript("OnShow", onRollFrameShow)
            end
        end
    end
    hookRollFrames()
    ns.OnEvent("PLAYER_ENTERING_WORLD", hookRollFrames)

    return function(frame)
        local m = marks[frame]
        return (m and m:IsShown()) and m:GetText() or nil
    end
end

local function rollItem(frame)
    local fn = _G.GetLootRollItemLink
    if type(fn) ~= "function" then return nil end
    local ok, link = pcall(fn, ns.Plain(frame.rollID))
    return ok and ns.ItemID(ns.Plain(link)) or nil
end

ns.RollNamesText = ns.RollFrameMark(function(frame)
    local id = ns.Get("softres.lootNames") and rollItem(frame)
    local names = id and ns.ReserversLine(id)
    return names and L["Reserviert: %s"]:format(names) or nil
end, nil, nil, nil, function(frame)
    local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 4, -7)
    fs:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -4, -7)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end)

ns.RollMarkText = ns.RollFrameMark(function(frame)
    local id = ns.Get("softres.lootMark") and rollItem(frame)
    local names = id and ns.ReservedBy(id) or {}
    if #names == 0 then return nil end
    local me, roster = ns.UnitFullName("player"), ns.GroupRoster()
    for _, n in ipairs(names) do
        if ns.SameNameIn(n, me, roster) then return L["SR (du)"] end
    end
    return "SR"
end, "TOPLEFT", -1, { 0.89, 0.72, 0.34 })

ns.RegisterSettings{ key = "loot", label = L["Loot-Ansage"], order = 23, group = "raid", pages = { "rolls" }, officer = true, items = {
    { key = "loot.announce", type = "toggle", label = L["Loot im Schlachtzugschat ansagen"], default = true,
      tip = L["Einmal pro Leiche, nur als Lootleitung. Gildenmaterialien nie."] },
    { key = "loot.quality", type = "choice", label = L["Ansagen ab Qualität"], default = 4,
      values = { { 3, L["Rar (blau)"] }, { 4, L["Episch (lila)"] }, { 5, L["Legendär (orange)"] } }, tip = L["Items ab dieser Qualität kommen in die Loot-Ansage."] },
    { key = "loot.groupLoot", type = "toggle", label = L["Auch bei Gruppenplündern ansagen"], default = true,
      tip = L["Aus den Würfelfenstern: Würfe, die zusammen beginnen, stehen in einer Ansage."] },
    { key = "loot.prio", type = "toggle", label = L["Loot-Prio hinter jedem Item ansagen"], default = false,
      tip = L["Die Reihenfolge der Offiziere aus der Prioliste, ohne Notiz."] },
    { key = "loot.warning", type = "toggle", label = L["Zusätzlich eine Schlachtzugswarnung"], default = false,
      tip = L["Nur als Leiter oder Assistent."] },
    { key = "loot.lead", type = "choice", label = L["Ansage und !sr-Antworten"], default = "auto",
      values = { { "auto", L["Plündermeister, sonst Leiter"] }, { "me", L["Immer ich"] } },
      tip = L["Antwortet nur ein Amisia im Raid, posten zwei Offiziere nicht doppelt. \"Immer ich\", wenn der Leiter Amisia nicht hat."] },
}}

ns.RegisterSlash("ansage", { en = "announce", officer = true, desc = L["offenes Lootfenster erneut ansagen"],

    run = function() announceAgain() end })
end)
