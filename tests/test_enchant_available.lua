-- Which enchantments the suggestions leave out (D-269): a source one cannot have yet (the ninth field of a source), unless a
-- crafter of the guild knows the recipe or the item lies in the bags; and what only a weapon's own strikes do (fx 2) for
-- casters and healers. The one on the item is named all the same.
local Gear, E = NS.Gear, NS.Enchants
local failures = {}
local function check(name, fn)
    local ok, err = pcall(fn)
    if not ok then failures[#failures + 1] = name .. ": " .. tostring(err) end
end
local function setup(class, spec)
    STUB.class, STUB.level = class, 60
    STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
    NS.GEAR = { game = "forever", cap = 60, built = "test-avail", I = { [405] = { "WEAPONMAINHAND", 2, 15, 60, 4, 1, 70, 0, 1.8, 0, 1 } }, Z = {},
        S = { { "V", "Händler", 1429, "" } } }
    Gear._reset()
    STUB.item(405, "Dolch", 4)
    local it = STUB.items[405]
    it.equipLoc, it.classID, it.subclassID, it.minLevel = "INVTYPE_WEAPONMAINHAND", 2, 15, 60
    it.stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 40, ITEM_MOD_SPELL_POWER_SHORT = 20, ITEM_MOD_STRENGTH_SHORT = 5 }
    NS.ENCHANT = { build = "test", built = "test", E = {
        [1] = "SPELL_POWER=30|0|0|Spell Power +30", [2] = "SPELL_POWER=40|0|0|Later", [3] = "|2|0|Fiery Weapon",
        [4] = "|1|0|On Cast", [5] = "SPELL_POWER=50|0|0|Later Item", [6] = "STRENGTH=15|0|0|Strength +15", [7] = "INTELLECT=5|2|0|Both" },
      S = { "r:101:1:333:300:2::15", "r:102:2:333:300:2::15:1", "r:103:3:333:265:2::15", "r:104:4:333:300:2::15",
            "i:5105:5:0:1:2::15:1", "r:106:6:333:300:2::15", "r:107:7:333:300:2::15",
            -- one enchantment, two sources: the later one goes, the other stays
            "r:108:1:333:300:2::15:1" } }
    NS.BisBump()
    NS.BisSetSpec(spec)
    STUB.worn = { [16] = it.link }
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
end
local function ids(res)
    local t = {}
    for _, r in ipairs(res and res.list or {}) do t[r.id] = r end
    return t
end

check("1 a caster: nothing later, nothing for strikes", function()
    setup("PRIEST", "shadow")
    local t = ids(assert(E.ForSlot("MAINHAND")))
    assert(t[1] and #t[1].sources == 1 and t[1].sources[1].id == 101, "what one can have, by the recipe one can have")
    assert(not t[2] and not t[5], "nothing one cannot have yet")
    assert(not t[3] and t[4], "a chance on hit is nothing to a caster, an effect on casts stays")
    assert(t[7], "stats beside it still count")
    assert(not t[6], "strength brings a caster nothing worth a line")
end)

check("2 a healer alike, a fighter keeps the strikes", function()
    setup("PRIEST", "holy")
    assert(not ids(E.ForSlot("MAINHAND"))[3], "a healer")
    setup("ROGUE", "dps")
    local t = ids(E.ForSlot("MAINHAND"))
    assert(t[3] and not t[2], "a rogue: the chance on hit, but nothing later")
end)

check("3 once somebody has it, it counts", function()
    setup("PRIEST", "shadow")
    local has, count = NS.Crafters.Has, NS.Prof.Count
    NS.Crafters.Has = function(spell) return spell == 102 end
    NS.Prof.Count = function(item) return item == 5105 and 1 or 0 end
    local ok, err = pcall(function()
        local t = ids(E.ForSlot("MAINHAND"))
        assert(t[2] and t[5], "a crafter of the guild, an item in the bags")
    end)
    NS.Crafters.Has, NS.Prof.Count = has, count
    assert(ok, err)
end)

check("4 the one on the item keeps its name", function()
    setup("PRIEST", "shadow")
    STUB.worn[16] = STUB.items[405].link:gsub("item:405:%d*:", "item:405:2:")
    STUB.fire("PLAYER_EQUIPMENT_CHANGED")
    local res = E.ForSlot("MAINHAND")
    assert(res.current and res.current.id == 2 and res.current.name == "Later", "worn is worn")
end)

if #failures > 0 then error(#failures .. " of 4 failed:\n" .. table.concat(failures, "\n"), 0) end
print("enchantments one can have ok")
