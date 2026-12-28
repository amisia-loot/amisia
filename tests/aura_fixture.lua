-- The client's spells for the tests of the module Auras (F-393): names, the spellbook with ranks, cooldowns whose answers are secret in a
-- fight, and a target. Load with dofile(ADDON_DIR .. "/../tests/aura_fixture.lua") before the world is entered; returns F.
local F = { cooldowns = {}, spells = {
    [139] = "Erneuerung", [6074] = "Erneuerung", [25315] = "Erneuerung", [1244] = "Machtwort: Seelenstärke", [589] = "Schattenwort: Schmerz",
    [594] = "Schattenwort: Schmerz", [10894] = "Schattenwort: Schmerz", [8092] = "Gedankenschlag", [8102] = "Gedankenschlag", [772] = "Verwunden",
    [99999] = "Trank der Tests", [14751] = "Innerer Fokus" } }
Enum.SpellBookSpellBank, Enum.SpellBookItemType = { Player = 0 }, { Spell = 1, FutureSpell = 2 }
Enum.StatusBarTimerDirection, Enum.StatusBarInterpolation = { ElapsedTime = 0, RemainingTime = 1 }, { Immediate = 0 }
Enum.SecondsFormatterAbbreviation = { OneLetter = 3 }
-- a secret value: comparing, calling or joining it fails as in the client; SetAlphaFromBoolean alone may take it
local secrets = setmetatable({}, { __mode = "k" })
local function secret(v)
    local no = function() error("attempt to use a secret value") end
    local t = setmetatable({}, { __eq = no, __lt = no, __le = no, __concat = no, __call = no, __index = no })
    secrets[t] = { v = v }
    return t
end
_G.issecretvalue = function(v) return type(v) == "table" and secrets[v] ~= nil end
_G.C_Secrets = { ShouldAurasBeSecret = function() return InCombatLockdown() end }
_G.C_Spell = {
    GetSpellName = function(id) return F.spells[id] end,
    GetSpellTexture = function(id) return F.spells[id] and 100000 + id or nil end,
    GetSpellCooldownDuration = function(id, noGCD)
        assert(noGCD == true, "without the global cooldown")
        local left = math.max(0, (F.cooldowns[id] or 0) - STUB.clock)
        return { left = left, IsZero = function() if InCombatLockdown() then return secret(left == 0) end return left == 0 end }
    end,
}
F.book = { { 1244 }, { 139 }, { 25315 }, { 589 }, { 8092 }, { 8102 }, { 772, passive = true }, { 10894, future = true } }
_G.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #F.book } end,
    GetSpellBookItemInfo = function(i)
        local b = F.book[i]
        return { spellID = b[1], actionID = b[1], name = F.spells[b[1]], itemType = b.future and 2 or 1, isPassive = b.passive or false }
    end,
    IsSpellKnown = function(id) for _, b in ipairs(F.book) do if b[1] == id then return true end end return false end,
}
_G.C_UnitAuras = { GetAuraDataByIndex = function(unit, i, filter)
    if InCombatLockdown() then return secret({}) end
    local n = 0
    for _, a in ipairs(STUB.auras[unit] or {}) do
        if (a.harmful == true) == (filter == "HARMFUL") then
            n = n + 1
            if n == i then return { spellId = a.id, name = F.spells[a.id], icon = 100000 + a.id } end
        end
    end
end }
_G.C_DurationUtil = { CreateDurationTextBinding = function()
    local b = {}
    for _, m in ipairs({ "SetToDefaults", "SetFormatter", "SetZeroDurationText", "SetExpiredText", "SetFontString", "SetEnabled" }) do b[m] = function() end end
    b.SetDuration = function(self, d) self.duration = d end
    return b
end }
_G.C_StringUtil = { CreateSecondsFormatter = function()
    return { SetDefaultAbbreviation = function() end, SetCanRoundUpLastUnit = function() end, SetDesiredUnitCount = function() end }
end }
-- the target: nil, or { enemy = , dead = }
local exists = _G.UnitExists
_G.UnitExists = function(u) if u == "target" then return F.target ~= nil end if u == "pet" then return F.pet == true end return exists and exists(u) or u == "player" end
_G.UnitIsDeadOrGhost = function(u) return u == "target" and F.target ~= nil and F.target.dead == true end
_G.UnitCanAttack = function(_, u) return u == "target" and F.target ~= nil and F.target.enemy == true end
_G.UnitCanAssist = function(_, u) return u == "target" and F.target ~= nil and not F.target.enemy end
function F.setTarget(t, auras)
    F.target = t
    STUB.auras.target = auras or {}
    STUB.auras.target.enemy = t and t.enemy
    STUB.fire("PLAYER_TARGET_CHANGED")
end
-- what the client's own container sees of a change on unit (UNIT_AURA)
function F.auras(unit, list)
    STUB.auras[unit] = list
    for _, a in ipairs(NS.Auras.List()) do
        local r = NS.AuraShow.Region(a.id)
        for _, c in ipairs({ r and r.slot and r.slot.g.c or false, r and r.gone or false }) do if c and c.unit == unit then c:UpdateAllAuras() end end
    end
end
function F.fight(on)
    if on then STUB.fire("PLAYER_REGEN_DISABLED") STUB.combat = true
    else STUB.combat = false STUB.fire("PLAYER_REGEN_ENABLED") end
end
-- a frame that takes the alpha of a boolean it may not read
local create = _G.CreateFrame
_G.CreateFrame = function(...)
    local f = create(...)
    f.SetAlphaFromBoolean = function(self, v, yes, no)
        if issecretvalue(v) then v = secrets[v].v end
        self:SetAlpha(v and yes or no)
    end
    return f
end
-- whether a player sees something of the aura: its button, its "missing" icon, its cooldown
function F.sees(id)
    local r = NS.AuraShow.Region(id)
    if not r or not r.frame:IsShown() then return false end
    if r.slot then return r.slot.g.holder:IsShown() and r.slot.g.c.parts[r.slot.key].found ~= nil end
    if not r.live:IsShown() then return false end
    if r.cd then return r.body:GetAlpha() > 0 end
    return r.gone ~= nil and r.goneClip:IsShown() and r.gone:GetWidth() <= 1
end
return F
