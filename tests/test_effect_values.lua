-- Measured effects (F-358, D-265): ns.BIS.FV says what a proc, a use effect, a set bonus or an enchantment is worth to a
-- spec on level 60, in attack power or spell damage. It counts in the lists, the gain, the model and the explanation,
-- as a part of its own; without a value the note "not scored" stays. Every check runs, the failures are listed together.
local Gear = NS.Gear
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
local REAL_GEAR, REAL_W, REAL_BIS = NS.GEAR, NS.GEAR_WEIGHTS, NS.BIS
local PROC, PLAIN, SETA, SETB = 201, 202, 203, 204

local function fixture(level)
    STUB.class, STUB.level, STUB.faction = "SHAMAN", level or 60, "Alliance"
    STUB.worn = {}
    NS.GEAR = { built = "test-worth", Z = {}, cap = 60, S = { { "V", "Händler", 1429, "" } },
        I = { [PROC] = { "TRINKET", 4, 0, 50, 3, 1, 55, 0, 0, 0, 1 }, [PLAIN] = { "TRINKET", 4, 0, 50, 3, 1, 55, 0, 0, 0, 1 },
            [SETA] = { "HEAD", 4, 1, 50, 3, 1, 55, 0, 0, 0, 1 }, [SETB] = { "LEGS", 4, 1, 50, 3, 1, 55, 0, 0, 0, 1 } },
        ST = { [PROC] = "ATTACK_POWER=12", [PLAIN] = "ATTACK_POWER=30", [SETA] = "ATTACK_POWER=10", [SETB] = "ATTACK_POWER=10" } }
    local w = { AP = 1, SP = 0.2, STR = 2, STA = 0.1 }
    NS.GEAR_WEIGHTS = { brackets = { 60 }, order = { "SHAMAN" }, ratings = REAL_W.ratings, specs = { SHAMAN = {
        { key = "enh", name = "Verstärkung", role = "dps", unit = "AP", why = "Test.", all = w },
        { key = "ele", name = "Elementar", role = "dps", unit = "SP", why = "Test.", all = { SP = 1, AP = 0.01 } } } } }
    NS.BIS = { SC = {}, EF = {}, FX = { [PROC] = "Chance bei Treffer: Zorn", [PLAIN] = "Benutzen: Tanz" },
        SET = { [7] = { name = "Probe", items = { SETA, SETB }, b = { { 2, "" } } } },
        FV = { ["SHAMAN/enh"] = { u = "AP", I = { [PROC] = 48 }, S = { [7] = { [2] = 25 } }, E = { [1900] = 60 }, EO = { [1900] = 30 } } } }
    for id, ap in pairs({ [PROC] = 12, [PLAIN] = 30, [SETA] = 10, [SETB] = 10 }) do
        STUB.item(id, "Ding " .. id, 3)
        local it, row = STUB.items[id], NS.GEAR.I[id]
        it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_" .. row[1], 4, row[3], 50
        it.stats = { ITEM_MOD_ATTACK_POWER_SHORT = ap }
    end
    Gear._reset()
    NS.BisBump()
    NS.BisSetSpec("enh")
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
end
local function restore()
    NS.Reset("bis.effects")
    NS.GEAR, NS.GEAR_WEIGHTS, NS.BIS = REAL_GEAR, REAL_W, REAL_BIS
    STUB.worn = {}
    Gear._reset()
    NS.BisBump()
end
local failures = {}
local function check(name, fn)
    local ok, err = pcall(fn)
    if not ok then failures[#failures + 1] = name .. ": " .. tostring(err) end
    restore()
end
local function best(spec, level)
    return Gear.Best({ class = "SHAMAN", spec = spec or "enh", kind = "Speedrun", level = level or 60, sources = { V = true } })
end

check("1 the lists count it", function()
    fixture()
    local t = best().TRINKET1
    assert(t[1][1] == PROC and t[1][2] == 60, "12 + 48: " .. tostring(t[1][1]) .. " " .. tostring(t[1][2]))
    assert(t[2][1] == PLAIN and t[2][2] == 30)
    assert(Gear.Stats(PROC).FXAP == nil, "the shared stats stay as they are")
end)

check("2 switched off, below 60 and for another spec it does not", function()
    fixture()
    best()
    NS.Set("bis.effects", false)
    assert(best().TRINKET1[1][1] == PLAIN, "the switch")
    NS.Set("bis.effects", true)
    assert(best().TRINKET1[1][1] == PROC, "and back")
    assert(best("enh", 59).TRINKET1[1][1] == PLAIN, "level 59")
    assert(Gear.EffectPoints(PROC, "SHAMAN", "ele", 60) == nil, "no value for the other spec")
end)

check("3 the notes", function()
    fixture()
    local text, counted = Gear.EffectNote(PROC, "SHAMAN", "enh", 60)
    assert(counted == true and has(text, "Effekt: wie 48 Angriffskraft (Simulation, Stufe 60)") and has(text, "Zorn"), tostring(text))
    text, counted = Gear.EffectNote(PLAIN, "SHAMAN", "enh", 60)
    assert(counted == false and text == "Effekt nicht gewertet: Benutzen: Tanz", tostring(text))
    assert(select(2, Gear.EffectNote(PROC, "SHAMAN", "enh", 55)) == false, "below 60 it is not scored")
    assert(Gear.EffectNote(SETA, "SHAMAN", "enh", 60) == nil, "no effect, no note")
    local all = table.concat(NS.BisExplain(PROC), "\n")
    assert(has(all, "Effekt, wie Angriffskraft") and has(all, "Effekt: wie 48"), all)
end)

check("4 a set bonus", function()
    fixture()
    local b = Gear.SetBonusesOf(7, "SHAMAN", "enh", 60)
    assert(b[2] and b[2].FXAP == 25, "the bonus has its worth")
    assert(Gear.SetBonusesOf(7)[2] == false and Gear.SetBonusesOf(7, "SHAMAN", "ele", 60)[2] == false, "without a value: not scored")
    NS.BIS.SET[8] = { name = "Doppelt", items = { SETA, SETB }, b = { { 2, "ATTACK_POWER=10" }, { 2, "" } } }
    assert(Gear.SetBonusesOf(8)[2].AP == 10, "the unscored half of a bonus does not hide its stats")
    NS.BIS.SET[8] = nil
    local r = best()
    assert(r.sets and r.sets[1].bonus == 25, "the set plan counts it")
end)

check("5 an enchantment, by hand", function()
    fixture()
    local none = {}
    assert(Gear.FxEnchant(1900, none, "SHAMAN", "enh", 60, "MH").FXAP == 60)
    assert(Gear.FxEnchant(1900, none, "SHAMAN", "enh", 60, "OH").FXAP == 30)
    assert(Gear.FxEnchant(1901, none, "SHAMAN", "enh", 60, "MH") == none and next(none) == nil)
end)

check("6 the gain against a worn item", function()
    fixture()
    local plain = NS.BisGain(PROC)
    assert(plain == 60, "an empty slot: " .. tostring(plain))
    STUB.worn[13], STUB.worn[14] = STUB.items[PROC].link, STUB.items[PLAIN].link
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
    local w = NS.BisWornScores()
    assert(w.slot.TRINKET1 == 60 and w.slot.TRINKET2 == 30, "worn: " .. tostring(w.slot.TRINKET1) .. " " .. tostring(w.slot.TRINKET2))
end)

if #failures > 0 then error(#failures .. " of 6 failed:\n" .. table.concat(failures, "\n"), 0) end
print("measured effects ok")
