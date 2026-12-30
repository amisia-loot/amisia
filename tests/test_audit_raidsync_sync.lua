--[[clients Vulo_Sturmwind Fraktur Kim_Eisherz]]
-- Audit 2026-12-30: a boss entered by hand and deleted again goes at every officer and stays gone when the keeper changes, other entries stay;
-- a wish held in a takeover that was broken off is not applied at a later one.
local VULO, FRAK, KIM = "Vulo Sturmwind", "Fraktur", "Kim Eisherz"
BUS.setRaid({ VULO, FRAK, KIM })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = FRAK, rank = 2 }, { name = KIM, rank = 2 } })
for i, name in ipairs(CLIENTS) do
    C(name, ([[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
        STUB.officer, STUB.leader = true, false
        STUB.lootMethod, STUB.mlRaidID, STUB.playerRaidIndex = 2, 1, %d
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]]):format(i))
end
local function master(i)
    for _, name in ipairs(CLIENTS) do C(name, ([[STUB.mlRaidID = %d; STUB.fire("PARTY_LOOT_METHOD_CHANGED")]]):format(i)) end
end
local function kills(name)
    return C(name, [[local out = {} for _, k in ipairs(NS.Active().kills) do out[#out + 1] = k.name end table.sort(out) return table.concat(out, ",")]])
end
BUS.tick(30)
assert(C(FRAK, "NS.SyncKeeperName()") == VULO and C(KIM, "NS.SyncKeeperName()") == VULO)

-- 1. Vulo enters two bosses; Fraktur saw a fight of his own that Vulo has not
C(FRAK, "local s, t = NS.Active(), time(); s.kills[1] = { enc = 77, name = 'Eigener Kampf', start = t - 900, t = t - 800, ok = true, src = 'enc', size = 40, diff = 9, who = {}, n = 0 }")
C(VULO, "NS.AddKill(NS.Active(), { name = 'Falscher Boss' }); NS.AddKill(NS.Active(), { name = 'Echter Boss' })")
BUS.tick(10)
assert(kills(FRAK) == "Echter Boss,Eigener Kampf,Falscher Boss", kills(FRAK))
C(VULO, "local s = NS.Active(); for _, k in ipairs(s.kills) do if k.name == 'Falscher Boss' then NS.DeleteKill(s, k) break end end")
BUS.tick(10)
assert(kills(VULO) == "Echter Boss", kills(VULO))
assert(kills(FRAK) == "Echter Boss,Eigener Kampf" and kills(KIM) == "Echter Boss", "deleted at the others too: " .. kills(FRAK) .. " / " .. kills(KIM))
-- a follower deletes one, it goes everywhere
C(KIM, "local s = NS.Active(); NS.DeleteKill(s, s.kills[1])")
BUS.tick(15)
assert(kills(VULO) == "" and kills(KIM) == "" and kills(FRAK) == "Eigener Kampf", kills(VULO) .. " / " .. kills(KIM) .. " / " .. kills(FRAK))
-- entered twice: both stay until one is deleted
C(VULO, "NS.AddKill(NS.Active(), { name = 'Doppelt' }); NS.AddKill(NS.Active(), { name = 'Doppelt' })")
BUS.tick(10)
C(VULO, "NS.AddAwardTo(NS.Active(), { name = 'Fraktur', item = 32235, kind = 'MS' })")
BUS.tick(10)
assert(kills(KIM) == "Doppelt,Doppelt", kills(KIM))
C(VULO, "local s = NS.Active(); NS.DeleteKill(s, s.kills[1])")
BUS.tick(10)
assert(kills(KIM) == "Doppelt", kills(KIM))
C(VULO, "local s = NS.Active(); NS.DeleteKill(s, s.kills[1])")
BUS.tick(10)
assert(kills(KIM) == "", kills(KIM))
-- a follower's own entry stays while its wish is under way
BUS.drop(function(m) return m.sender == KIM end)
C(KIM, "NS.AddKill(NS.Active(), { name = 'Kims Boss' })")
C(VULO, "NS.AddKill(NS.Active(), { name = 'Vulos Boss' })")
BUS.tick(10)
assert(kills(KIM) == "Kims Boss,Vulos Boss", kills(KIM))
BUS.drop(nil)
C(KIM, "NS.SyncNow()")
BUS.tick(15)
master(2)
BUS.tick(40)
assert(C(FRAK, "NS.SyncIsKeeper()") == true, "Fraktur keeps now")
for _, name in ipairs({ VULO, KIM }) do assert(kills(name) == "Eigener Kampf,Kims Boss,Vulos Boss", name .. ": " .. kills(name)) end

-- 2. back to Vulo, Anna on the bench; Fraktur begins to take over (nobody answers him), Kim takes her off, Vulo takes over again
master(1)
BUS.tick(40)
C(VULO, "assert(NS.BenchAdd(NS.Active(), 'Anna Berg', {}))")
BUS.tick(10)
local benched = "NS.IsBenched(NS.Active(), 'Anna Berg') and true or false"
assert(C(KIM, benched) == true)
BUS.drop(function(m) return m.target == FRAK and (m.kind == "NW" or m.kind == "BL") and m.sender == VULO or m.sender == KIM and m.kind == "NW" end)
master(2)
BUS.tick(2)
C(KIM, "NS.BenchRemove(NS.Active(), 'Anna Berg')")
BUS.tick(3)
assert(BUS.count(function(m) return m.sender == KIM and m.target == FRAK and m.text:find("\tOP\t", 1, true) end) >= 1, "the wish went to Fraktur")
master(1)
BUS.drop(nil)
BUS.tick(60)
assert(C(VULO, benched) == false and C(FRAK, benched) == false, "Vulo took it")
C(VULO, "NS.BenchAdd(NS.Active(), 'Anna Berg', {})")
BUS.tick(20)
master(2)
BUS.tick(60)
assert(C(FRAK, "NS.SyncIsKeeper()") == true and C(FRAK, benched) == true and C(VULO, benched) == true, "Anna stays on the bench")
