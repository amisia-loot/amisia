-- The group loot master looter, stage 1 (F-302 of F-301, D-226, spec
-- docs/specs/2026-12-13-pluendermeister-gruppenbeute.md, question 5): a test that passes by itself on
-- the group loot rolls of this client only, to learn what the spec leaves open: may an addon pass
-- without a click, also in a boss fight, and can it stand in the own portrait's menu. Officers start it
-- from that menu or with /amisia beute test, after a question; it passes on uncommon, rare and epic
-- items, never on a legendary one and never on one it cannot read. It only ever passes. A button on
-- the screen says that it is on and ends it; so do leaving the group and a /reload. What became of each
-- pass is said in the own chat and kept in AmisiaDB.groupLoot.test. Nothing is sent to anyone.
--
-- entry = { t, item, q, r = "ok" | "blocked" | "open" | "error" | "secret", boss, lock, combat }
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W = ns.W

local GL = {}
ns.GroupLoot = GL

GL.MAX = 60                      -- entries kept
local PASS = 0                   -- RollOnLoot's number for passing
local MIN_Q, MAX_Q = 2, 4        -- uncommon to epic
local DELAY = 0.2                -- s after START_LOOT_ROLL: the client's own frame stands then and closes itself
local ANSWER = 3                 -- s the client has to confirm a pass

local on, sign                   -- the running test: { n = { [r] = count } }; its button
local waiting = {}               -- rollID -> the entry that waits for the client's answer

-- On ADDON_LOADED (and in tests): the entries checked, the newest MAX kept.
local RESULTS = { ok = true, blocked = true, open = true, error = true, secret = true }
function GL.Loaded(root)
    local src = type(root.groupLoot) == "table" and type(root.groupLoot.test) == "table" and root.groupLoot.test or {}
    local out = {}
    for _, e in ipairs(src) do
        if type(e) == "table" and tonumber(e.t) and RESULTS[e.r or "open"] then
            out[#out + 1] = { t = e.t, item = tonumber(e.item), q = tonumber(e.q), r = e.r or "open",
                              boss = e.boss and true or nil, lock = e.lock and true or nil, combat = e.combat and true or nil }
        end
    end
    while #out > GL.MAX do table.remove(out, 1) end
    root.groupLoot = #out > 0 and { test = out } or nil
end
ns.OnEvent("ADDON_LOADED", function(name)
    if name == ns.ADDON and AmisiaDB then GL.Loaded(AmisiaDB) end
end)

function GL.Running() return on ~= nil end

local function bossFight()
    local api = _G.C_InstanceEncounter
    local fn = type(api) == "table" and api.IsEncounterInProgress or _G.IsEncounterInProgress
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn)
    return ok and ns.Plain(v) == true or nil
end

local function keep(e)
    AmisiaDB.groupLoot = AmisiaDB.groupLoot or { test = {} }
    local list = AmisiaDB.groupLoot.test
    list[#list + 1] = e
    while #list > GL.MAX do table.remove(list, 1) end
end

local TEXT = {
    ok = L["Automatisch gepasst: %s."],
    blocked = L["Das Spiel hat das automatische Passen blockiert: %s. Bitte selbst klicken."],
    open = L["Gepasst, aber das Spiel hat es nicht bestätigt: %s. Steht das Würfelfenster noch da, bitte selbst klicken."],
    error = L["Passen ging nicht: %s. Bitte selbst klicken."],
    secret = L["Ein Item war nicht lesbar, Amisia hat nicht gepasst. Bitte selbst klicken."],
}

-- The end of one item: its result, kept, counted and said once.
local function settle(e, result)
    if e.r then return end
    e.r = result
    local link = e.link
    e.link = nil
    keep(e)
    if on then on.n[result] = (on.n[result] or 0) + 1 end
    local text = TEXT[result]
    ns.msg((result == "secret" and text or text:format(link)) .. (e.boss and " " .. L["(im Bosskampf)"] or ""))
end

local function pass(rollID)
    if not on then return end
    local ok, link = pcall(_G.GetLootRollItemLink, rollID)
    link = ok and ns.Plain(link) or nil
    local e = { t = time(), boss = bossFight(), lock = ns.ChatLocked() and true or nil, combat = InCombatLockdown() and true or nil }
    local id = ns.ItemID(link)
    local ok2, _, _, _, q = pcall(_G.GetLootRollItemInfo, rollID)
    q = ok2 and tonumber(ns.Plain(q)) or ns.LinkQuality(link)
    if not id or not q then
        settle(e, "secret")
        return
    end
    if q < MIN_Q or q > MAX_Q then return end
    e.item, e.q, e.link = id, q, link
    waiting[rollID] = e
    if not pcall(_G.RollOnLoot, rollID, PASS) then
        waiting[rollID] = nil
        settle(e, "error")
        return
    end
    C_Timer.After(ANSWER, function()
        if waiting[rollID] == e then
            waiting[rollID] = nil
            settle(e, "open")
        end
    end)
end

ns.OnEvent("START_LOOT_ROLL", function(rollID)
    rollID = on and ns.PlainNumber(rollID)
    if rollID then C_Timer.After(DELAY, function() pass(rollID) end) end
end)

-- The client closes the roll it took an answer for.
ns.OnEvent("CANCEL_LOOT_ROLL", function(rollID)
    if not next(waiting) then return end
    rollID = ns.PlainNumber(rollID)
    local e = rollID and waiting[rollID]
    if e then
        waiting[rollID] = nil
        settle(e, "ok")
    end
end)

local function blocked(addon)
    if not next(waiting) or ns.Plain(addon) ~= ADDON then return end
    for id, e in pairs(waiting) do
        waiting[id] = nil
        settle(e, "blocked")
    end
end
ns.OnEvent("ADDON_ACTION_BLOCKED", blocked)
ns.OnEvent("ADDON_ACTION_FORBIDDEN", blocked)

---------------------------------------------------------------------------
-- Start, end, the button on the screen
---------------------------------------------------------------------------
local function showSign()
    if not sign then
        sign = W.Button(UIParent, L["Automatisch passen: an"], 170, function() GL.Stop() end)
        sign:SetPoint("TOP", UIParent, "TOP", 0, -140)
        sign:SetMovable(true)
        sign:SetClampedToScreen(true)
        sign:RegisterForDrag("LeftButton")
        sign:SetScript("OnDragStart", sign.StartMoving)
        sign:SetScript("OnDragStop", sign.StopMovingOrSizing)
        W.FitChip(sign, 170)
        W.Tooltip(sign, L["Automatisch passen: an"], L["Testlauf: Amisia passt für dich bei grünen, blauen und epischen Items. Ein Klick beendet das, Ziehen verschiebt den Knopf."])
        GL.sign = sign
    end
    sign:Show()
end

local function start()
    if on then return end
    if not IsInGroup() then
        ns.msg(L["Der Test geht nur in einer Gruppe."])
        return
    end
    on = { n = {} }
    showSign()
    ns.msg(L["Automatisches Passen läuft. Ende: Klick auf den Knopf oben, /amisia beute stopp, Gruppe verlassen oder /reload."])
end

-- Asks, then starts the test.
function GL.Ask()
    if on then return end
    if not ns.IsOfficerView() then
        ns.msg(L["Nur in der Offiziersansicht."])
        return
    end
    if not IsInGroup() then
        ns.msg(L["Der Test geht nur in einer Gruppe."])
        return
    end
    if type(_G.RollOnLoot) ~= "function" or type(_G.GetLootRollItemInfo) ~= "function" then
        ns.msg(L["Dieser Client hat keine Gruppenwürfe."])
        return
    end
    W.Confirm(L["Automatisches Passen testen"],
        L["Amisia passt für dich bei jedem grünen, blauen und epischen Item, um das die Gruppe würfelt. Du bekommst diese Items dann nicht. Legendäre Items bleiben dir. Der Test läuft nur bei dir."],
        L["Starten"], start)
end

function GL.Stop()
    if not on then return end
    local n = on.n
    on = nil
    if sign then sign:Hide() end
    ns.msg(L["Automatisches Passen beendet: %d gepasst, %d blockiert, %d unklar."]:format(n.ok or 0, n.blocked or 0,
        (n.open or 0) + (n.error or 0) + (n.secret or 0)))
end

ns.OnEvent("GROUP_ROSTER_UPDATE", function()
    if on and not IsInGroup() then GL.Stop() end
end)

-- The entry at the end of the own portrait's menu (the client's Menu.ModifyMenu), for officers in a group.
local function portrait(_, root)
    if not ns.IsOfficerView() or not (on or IsInGroup()) then return end
    root:CreateDivider()
    local b = root:CreateButton(on and L["Amisia: Automatisches Passen beenden"] or L["Amisia: Automatisches Passen testen"],
        function() if on then GL.Stop() else GL.Ask() end end)
    if b and type(b.SetTooltip) == "function" then
        b:SetTooltip(function(tip)
            tip:SetText(L["Vorstufe zum Plündermeister über Gruppenbeute: Amisia passt für dich, bis du es beendest. Nur bei dir."], 1, 1, 1, 1, true)
        end)
    end
end
if type(_G.Menu) == "table" and type(_G.Menu.ModifyMenu) == "function" then
    _G.Menu.ModifyMenu("MENU_UNIT_SELF", portrait)
end

ns.RegisterSlash("beute", { en = "grouploot", officer = true, args = L["test | stopp"], desc = L["Automatisches Passen bei Gruppenwürfen testen"],   -- l10n-ok: the German command word
    run = function(rest)
        rest = (rest or ""):lower():match("^%s*(%a*)") or ""
        if rest == "test" then
            GL.Ask()
        elseif rest == "stopp" or rest == "stop" then   -- l10n-ok: typed sub-words
            if on then GL.Stop() else ns.msg(L["Automatisches Passen läuft nicht."]) end
        else
            ns.msg(on and L["Automatisches Passen läuft."] or L["Automatisches Passen läuft nicht."])
        end
    end })
end)
