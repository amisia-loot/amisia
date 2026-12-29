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
        return { left = left, EvaluateRemainingDuration = function(_, c) return c:at(left) end, IsZero = function() if InCombatLockdown() then return secret(left == 0) end return left == 0 end }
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
_G.C_DurationUtil = { CreateDuration = function()
    return { SetTimeFromStart = function(self, from, len) assert(type(from) == "number" and type(len) == "number") self.from, self.len = from, len end,
        EvaluateRemainingDuration = function(self, c) return c:at(math.max(0, self.from + self.len - STUB.clock)) end,
        IsZero = function(self) return self.len == 0 or self.from + self.len <= STUB.clock end }
end, CreateDurationTextBinding = function()
    local b = {}
    for _, m in ipairs({ "SetToDefaults", "SetFormatter", "SetZeroDurationText", "SetExpiredText", "SetFontString", "SetEnabled", "ClearTextColorCurve" }) do b[m] = function() end end
    b.SetEnabled = function(self, on) self.on = on end
    b.SetFormatter = function(self, f) assert(type(f) == "table") self.formatter = f end
    b.SetDuration = function(self, d) self.duration = d end
    b.SetTextColorCurve = function(self, c, p) assert(c.points and p == 0) self.curve = c end
    return b
end }
_G.C_StringUtil = { CreateSecondsFormatter = function()
    return { SetDefaultAbbreviation = function() end, SetCanRoundUpLastUnit = function() end, SetDesiredUnitCount = function() end }
end, CreateNumericRuleFormatter = function()
    -- the client's rules: the last one whose threshold the number reaches; one format specifier, or one for each component
    return { SetBreakpoints = function(self, rules)
        for i, r in ipairs(rules) do
            assert(type(r.format) == "string" and (i == 1 or r.threshold > rules[i - 1].threshold), "rules go upwards")
            local _, n = r.format:gsub("%%[%d%.]*[dfs]", "")
            assert(n == (r.components and #r.components or n), "a specifier for each component")
        end
        self.rules = rules
    end, write = function(self, v)
        local r
        for _, x in ipairs(self.rules) do if v >= x.threshold then r = x end end
        local function round(n, x) if not x.step then return n end return (x.rounding == 1 and math.ceil or x.rounding == 2 and math.floor or function(k) return math.floor(k + 0.5) end)(n / x.step) * x.step end
        if not r.components then return (r.format:gsub("%%[%d%.]*[dfs]", function(f) return f:format(round(v, r)) end)) end
        local out = {}
        for i, c in ipairs(r.components) do
            local n = c.div and v / c.div or v
            if c.mod then n = n % c.mod end
            out[i] = round(n, c)
        end
        return r.format:format(unpack(out))
    end }
end }
-- colours over the time left, sounds the client plays for auras, weapon enchantments, items
Enum.LuaCurveType, Enum.DurationTextBindingProperty = { Step = 1 }, { RemainingDuration = 0 }
local function stepAt(self, x)
    local y
    for _, p in ipairs(self.points) do if x >= p[1] then y = p[2] end end
    return y
end
_G.C_CurveUtil = { CreateCurve = function()
    return { points = {}, SetType = function(self, t) self.type = t end, AddPoint = function(self, x, y) assert(type(x) == "number" and type(y) == "number") self.points[#self.points + 1] = { x, y } end, at = stepAt }
end, CreateColorCurve = function()
    return { points = {}, SetType = function(self, t) self.type = t end, AddPoint = function(self, x, c) self.points[#self.points + 1] = { x, c } end }
end }
_G.CreateColor = _G.CreateColor or function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
Enum.UnitAuraSoundTrigger = { Added = 0, ApplicationsIncreased = 1, Removed = 2 }
F.sounds = {}
C_UnitAuras.AddAuraSound = function(trigger, s)
    assert(type(trigger) == "number" and type(s.spellID) == "number" and type(s.soundFileID) == "number" and s.throttleSeconds <= 5)
    F.sounds[#F.sounds + 1] = { trigger = trigger, spell = s.spellID, unit = s.unitToken, file = s.soundFileID }
    return #F.sounds
end
C_UnitAuras.RemoveAuraSound = function(id) assert(F.sounds[id]) F.sounds[id] = false end
function F.soundCount() local n = 0 for _, s in ipairs(F.sounds) do if s then n = n + 1 end end return n end
F.items = { [13] = { 0, 0 }, [14] = { 0, 0 }, [13444] = { 0, 0, count = 5, name = "Erheblicher Manatrank" } }
_G.GetInventoryItemCooldown = function(_, slot) local i = F.items[slot] return i[1], i[2], 1 end
_G.GetInventoryItemTexture = function(_, slot) return 200000 + slot end
_G.C_Item = _G.C_Item or {}
C_Item.GetItemCooldown = function(id) local i = F.items[id] return i[1], i[2], 1 end
C_Item.GetItemCount = function(id) return F.items[id] and F.items[id].count or 0 end
C_Item.GetItemNameByID = function(id) return F.items[id] and F.items[id].name end
C_Item.GetItemIconByID = function(id) return 300000 + id end
C_Item.GetItemSpell = function(id) return id == 13444 and "Mana" or nil end
_G.C_Container = _G.C_Container or {}
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end
C_Container.GetContainerItemID = function(_, slot) return slot == 1 and 2589 or 13444 end
-- the target and the focus: nil, or { enemy = , dead = }
local exists = _G.UnitExists
_G.UnitExists = function(u) if u == "target" or u == "focus" then return F[u] ~= nil end if u == "pet" then return F.pet == true end return exists and exists(u) or u == "player" end
_G.UnitIsDeadOrGhost = function(u) return F[u] ~= nil and F[u].dead == true end
_G.UnitCanAttack = function(_, u) return F[u] ~= nil and F[u].enemy == true end
_G.UnitCanAssist = function(_, u) return F[u] ~= nil and not F[u].enemy end
function F.setTarget(t, auras, unit)
    unit = unit or "target"
    F[unit] = t
    STUB.auras[unit] = auras or {}
    STUB.auras[unit].enemy = t and t.enemy
    STUB.fire(unit == "focus" and "PLAYER_FOCUS_CHANGED" or "PLAYER_TARGET_CHANGED")
end
-- what the client's own container sees of a change on unit (UNIT_AURA)
function F.auras(unit, list)
    STUB.auras[unit] = list
    for _, a in ipairs(NS.Auras.List()) do
        local r = NS.AuraShow.Region(a.id)
        for _, c in ipairs({ r and r.slot and r.slot.g.c or false, r and r.gone and r.gone.c or false }) do if c and c.unit == unit then c:UpdateAllAuras() end end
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
    if r.sort == "own" then return r.body:GetAlpha() > 0 end
    if r.sort == "weapon" then
        for _, h in pairs(r.hands) do
            local part = h.c.hand
            if (h.clip or h.c):IsShown() then if h.clip then return h.c:GetWidth() <= 1 else return part.found end end
        end
        return false
    end
    return r.gone ~= nil and r.gone.clip:IsShown() and r.gone.c:GetWidth() <= 1
end
-- F-405: health, power, points and totems, all secret in a fight; what a widget is handed of them is kept in F.values to be looked at
F.unit = { player = { health = { 80, 100 }, [0] = { 50, 200 }, [4] = { 0, 5 }, kind = 0 } }
F.values = setmetatable({}, { __mode = "k" })
local function hide(v) if not InCombatLockdown() then return v end local s = secret(v) F.values[s] = v return s end
function F.open(v) if type(v) == "table" and secrets[v] then return secrets[v].v end return v end
STUB.open = F.open
local function of(u, what) local x = F.unit[u] return x and x[what] or nil end
_G.CurveConstants = { ScaleTo100 = { at = function(_, x) return x * 100 end } }
_G.UnitHealth = function(u) return hide((of(u, "health") or { 0 })[1]) end
_G.UnitHealthMax = function(u) local v = (of(u, "health") or { 0, 0 })[2] if u == "player" or u == "pet" then return v end return hide(v) end
_G.UnitHealthPercent = function(u, predicted, c) assert(predicted == true) local h = of(u, "health") or { 0, 1 } return hide(c and c:at(h[1] / h[2]) or h[1] / h[2]) end
_G.UnitPowerType = function(u) return of(u, "kind") or 0 end
local function power(u, kind) return of(u, kind or of(u, "kind") or 0) or { 0, 0 } end
_G.UnitPower = function(u, kind) return hide(power(u, kind)[1]) end
_G.UnitPowerMax = function(u, kind) local v = power(u, kind)[2] if u == "player" then return v end return hide(v) end
_G.UnitPowerPercent = function(u, kind, unmodified, c) assert(unmodified == false) local p = power(u, kind) local x = p[2] == 0 and 0 or p[1] / p[2] return hide(c and c:at(x) or x) end
_G.AbbreviateNumbers = function(v) return hide(tostring(F.open(v))) end
_G.GetComboPoints = function(a, b) assert(a == "player" and b == "target") return hide(F.points or 0) end
F.totems = {}
_G.GetTotemInfo = function(slot) local t = F.totems[slot] return hide(t ~= nil), hide(t and t.name or ""), hide(0), hide(0), hide(t and t.icon or 0) end
_G.GetTotemDuration = function(slot) local t = F.totems[slot] if not t then return nil end local d = C_DurationUtil.CreateDuration() d:SetTimeFromStart(t.at, t.len) return d end
-- spells: usable, poor, out of range, glowing, running; the client's word on a cooldown (isOnGCD counts only while its event is handled)
F.usable, F.poor, F.far, F.lit, F.current, F.gcd, F.charges, F.watched = {}, {}, {}, {}, {}, 0, {}, {}
C_Spell.IsSpellUsable = function(id) return F.usable[id] ~= false and not F.poor[id], F.poor[id] == true end
C_Spell.IsSpellInRange = function(id, unit) assert(unit == "target") if not F.target then return nil end return not F.far[id] end
C_Spell.IsCurrentSpell = function(id) return F.current[id] == true end
C_Spell.EnableSpellRangeCheck = function(id, on) F.watched[id] = on or nil end
_G.C_SpellActivationOverlay = { IsSpellOverlayed = function(id) return F.lit[id] == true end }
C_Spell.GetSpellCooldown = function(id)
    local own = (F.cooldowns[id] or 0) > STUB.clock
    return { isActive = own or F.gcd > STUB.clock, isOnGCD = not own and F.gcd > STUB.clock, isEnabled = true, startTime = hide(0), duration = hide(0) }
end
local cooldownOf = C_Spell.GetSpellCooldownDuration
C_Spell.GetSpellCooldownDuration = function(id, noGCD)
    if noGCD == true then return cooldownOf(id, true) end
    local left = math.max(0, math.max(F.cooldowns[id] or 0, F.gcd) - STUB.clock)
    return { left = left, global = true, IsZero = function() return left == 0 end }
end
C_Spell.GetSpellCharges = function(id) local c = F.charges[id] if not c then return nil end return { currentCharges = hide(c[1]), maxCharges = c[2], isActive = c[1] < c[2] } end
C_Spell.GetSpellChargeDuration = function(id) return { left = F.charges[id][3], charge = true, IsZero = function() return false end } end

-- casts of others: what the client hides is a string beginning with "secret", which nothing here may look at (ns.Plain drops it)
local secretBefore = _G.issecretvalue
_G.issecretvalue = function(v) return type(v) == "string" and v:sub(1, 6) == "secret" or secretBefore ~= nil and secretBefore(v) or false end
F.casts, F.bar = {}, 100
_G.UnitCastingInfo = function(u) local c = F.casts[u] if c and not c.channel then return "secret raw", c.name, "secret icon", 1, 2, false, "secret guid", false, "secret id", c.bar, 0 end end
_G.UnitChannelInfo = function(u) local c = F.casts[u] if c and c.channel then return "secret raw", c.name, "secret icon", 1, 2, false, false, "secret id", false, 0, c.bar end end
_G.UnitSpellTargetName = function(u) local c = F.casts[u] return c and c.on end
_G.PlayerIsSpellTarget = function(u) local c = F.casts[u] return c ~= nil and c.on == "secret ich" end
local function castTime(u) local c = F.casts[u] local d = C_DurationUtil.CreateDuration() d:SetTimeFromStart(c.at, c.len) return d end
_G.UnitCastingDuration, _G.UnitChannelDuration = castTime, castTime
-- unit(s) begin a cast: { len, name, on = its target, channel }; late: the client saw it begin only midway
function F.cast(units, c, late)
    F.bar = F.bar + 1
    for i, u in ipairs(units) do
        F.casts[u] = { name = "secret " .. (c.name or "Zauber"), on = c.on and "secret " .. c.on or nil, channel = c.channel, len = c.len or 2, at = STUB.clock, bar = F.bar + i * 1000 }
        STUB.fire(c.channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START", u, not late and "secret guid" or nil, "secret id", F.casts[u].bar)
    end
end
-- it ends: went through, or broken off
function F.castEnd(units, broken)
    for _, u in ipairs(units) do
        local c = F.casts[u]
        F.casts[u] = nil
        if c.channel then STUB.fire("UNIT_SPELLCAST_CHANNEL_STOP", u, "secret guid", "secret id", broken and "secret who" or nil, c.bar)
        else
            if broken then STUB.fire("UNIT_SPELLCAST_INTERRUPTED", u, "secret guid", "secret id", "secret who", c.bar) else STUB.fire("UNIT_SPELLCAST_SUCCEEDED", u, "secret guid", "secret id", c.bar) end
            STUB.fire("UNIT_SPELLCAST_STOP", u, "secret guid", "secret id", c.bar)
        end
    end
end
F.level = {}
_G.UnitLevel = function(u) return F.level[u] or 60 end
_G.UnitClassification = function(u) return F.level[u] and "elite" or "normal" end
return F
