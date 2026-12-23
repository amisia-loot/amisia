-- Swaps after the SR round was opened again (F-360, D-270, spec docs/specs/2026-12-23-sr-aenderung-nach-schluss.md): the round keeps what
-- everybody had at that moment (R.Compared); who has something else afterwards is shown to the host, who can allow it or set it
-- back, and to the raid leader, who only looks. Reckoned here from the round's own entries; nothing is sent, nobody else sees it.
-- A second reservation taken in addition is no swap ("added"): it is only marked in the view "Raider".
local ADDON, ns = ...
ns.Load(function()

local R = ns.SRRound
local W = {}
ns.SRWatch = W

local WAIT = 10                    -- a reservation taken back waits this long for the new one, so both make one row
local SOUND_GAP = 10

local rounds                       -- the round the state below belongs to: { id, host }
local since = {}                   -- [name] = { sig, at } since when the raider's entries differ this way
local shown = {}                   -- [name] = the difference the window opened for (closed by hand it stays closed for it)
local dirty, waiting, afterFight = true, false, false
local soundAt

-- What is gone from the sorted list a and what is new in b.
local function diff(a, b)
    local n, lost, gained = {}, {}, {}
    for _, id in ipairs(b) do n[id] = (n[id] or 0) + 1 end
    for _, id in ipairs(a) do
        if (n[id] or 0) > 0 then n[id] = n[id] - 1 else lost[#lost + 1] = id end
    end
    for _, id in ipairs(b) do
        if (n[id] or 0) > 0 then n[id] = n[id] - 1; gained[#gained + 1] = id end
    end
    return lost, gained
end

-- Every raider whose entries differ: { { name, class, lost, gained, kind = "swap"/"added", sig } }, by name; whether this client leads the round.
function W.Changes()
    local c = R.Compared()
    if not c then return {}, false end
    local out = {}
    for name, old in pairs(c.base) do
        local _, have = R.StandOf(c.now, name)
        local lost, gained = diff(old, have or {})
        if #lost > 0 or #gained > 0 then
            local _, class = ns.InGroup(name)
            out[#out + 1] = { name = name, class = class, lost = lost, gained = gained, kind = #lost > 0 and "swap" or "added",
                              sig = table.concat(lost, ",") .. ">" .. table.concat(gained, ",") }
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out, c.host
end

-- The swaps the window lists: complete ones at once, one that only took back after WAIT seconds; not the own one.
function W.Rows()
    local rows, t, self = {}, GetTime(), ns.UnitFullName("player")
    local all, host = W.Changes()
    waiting = false
    local differs = {}
    for _, e in ipairs(all) do differs[e.name] = true end
    for name in pairs(since) do if not differs[name] then since[name] = nil end end
    -- closed by hand it stays closed for this swap, also over a moment without the new item
    for name in pairs(shown) do if not differs[name] then shown[name] = nil end end
    for _, e in ipairs(all) do
        local s = since[e.name]
        if not s or s.sig ~= e.sig then
            s = { sig = e.sig, at = t }
            since[e.name] = s
        end
        if e.kind == "swap" and not (self and ns.SameName(e.name, self)) then
            if #e.gained >= #e.lost or t - s.at >= WAIT then rows[#rows + 1] = e else waiting = true end
        end
    end
    return rows, host
end

-- For the view "Raider" of the host and the raid leader: f(name) -> "swap", "added" or nil (the changes reckoned once).
function W.Kinds()
    local all, list = W.Changes(), ns.GroupRoster()
    return function(name)
        for _, e in ipairs(all) do
            if ns.SameNameIn(e.name, name, list) then return e.kind end
        end
        return nil
    end
end

local function sound()
    if type(PlaySound) ~= "function" or not SOUNDKIT then return end
    if soundAt and GetTime() - soundAt < SOUND_GAP then return end
    soundAt = GetTime()
    local kit = SOUNDKIT.RAID_WARNING or SOUNDKIT.ALARM_CLOCK_WARNING_3
    if kit then pcall(PlaySound, kit) end
end

function W.Check()
    local c = R.Compared()
    if not c then
        rounds, since, shown, waiting, afterFight = nil, {}, {}, false, false
        if W.Window then W.Window.Hide() end
        return
    end
    -- another round, or its lead changed: nothing of the old state counts
    if not rounds or rounds.id ~= c.id or rounds.host ~= c.host then
        rounds, since, shown = { id = c.id, host = c.host }, {}, {}
    end
    local rows, host = W.Rows()
    local new = false
    for _, e in ipairs(rows) do
        if shown[e.name] ~= e.sig then new = true end
    end
    if not W.Window then return end
    if new and ns.Get("softres.changeWarn") then
        if InCombatLockdown() then
            afterFight = true
        else
            afterFight = false
            for _, e in ipairs(rows) do shown[e.name] = e.sig end
            W.Window.Show(rows, host)
            sound()
            return
        end
    end
    W.Window.Update(rows, host)
end

ns.Listen("SRROUND", function() dirty = true end)
ns.OnEvent("PLAYER_REGEN_ENABLED", function() if afterFight then dirty = true end end)
ns.OnEvent("PARTY_LEADER_CHANGED", function() dirty = true end)
C_Timer.NewTicker(1, ns.Perf.Wrap("Ticker SoftResWatch", function()
    if not dirty and not waiting then return end
    dirty = false
    local ok, err = pcall(W.Check)
    if not ok then ns.ReportError(err) end
end))

end)
