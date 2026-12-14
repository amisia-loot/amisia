--[[clients Vulo_Anker Vulo_Boje Kim_Eisherz]]
-- Two officers and a raider record the same raid with group loot (F-307, D-231): everyone makes the same awards, the raid
-- sync joins them, what one officer deletes stays deleted on every client, and the raider's plus-one stays at none.
local A, B, X = "Vulo Anker", "Vulo Boje", "Kim Eisherz"
BUS.setGuild({ { name = A, rank = 2 }, { name = B, rank = 2 }, { name = X, rank = 4 } })
BUS.setRaid({ A, B, X })
for i, name in ipairs(CLIENTS) do
    C(name, ([[STUB.rankFlags = { [1] = { [22] = true }, [2] = { [22] = true } }
        STUB.playerRaidIndex = %d
        STUB.fire("GUILD_ROSTER_UPDATE") STUB.fire("PLAYER_ENTERING_WORLD") STUB.fire("GROUP_ROSTER_UPDATE")]]):format(i))
end
BUS.tick(40)
local function drop(key, win, roll, only)
    for _, name in ipairs(CLIENTS) do
        if not only or name == only then
            C(name, ([[DROPS = DROPS or {}
                _G.C_LootHistory = { GetSortedInfoForDrop = function(enc, k) return DROPS[k] end }
                DROPS[%d] = { itemHyperlink = STUB.item(32235, "Vision", 4), rollInfos = { { playerName = %q, playerClass = "MAGE", state = 0, roll = %d } } }
                DROPS[%d].winner = DROPS[%d].rollInfos[1]
                STUB.fire("LOOT_HISTORY_UPDATE_DROP", 601, %d)]]):format(key, win, roll, key, key, key))
        end
    end
end
local function ids(name) return C(name, "local t = {} for _, a in ipairs(NS.Active().awards) do t[#t + 1] = a.id .. a.name end table.sort(t) return table.concat(t, ',')") end
drop(1, X, 80)
drop(2, B, 81)
BUS.tick(60)
assert(C(A, "#NS.Active().awards") == 2 and ids(A) == ids(B) and ids(A) == ids(X), ids(A) .. " | " .. ids(B) .. " | " .. ids(X))
-- a roll only one officer saw reaches the others
drop(3, A, 82, B)
BUS.tick(90)
assert(C(A, "#NS.Active().awards") == 3 and ids(A) == ids(B), ids(A) .. " | " .. ids(B))
-- deleted: on every client, also when its roll is told again
C(A, "NS.DeleteAward(NS.Active(), NS.Active().awards[1].id)")
BUS.tick(60)
drop(1, X, 80)
BUS.tick(60)
assert(C(A, "#NS.Active().awards") == 2 and ids(A) == ids(B) and ids(A) == ids(X), ids(A) .. " | " .. ids(B) .. " | " .. ids(X))
for _, name in ipairs(CLIENTS) do assert(C(name, ("NS.PlusCount(%q)"):format(X)) == 0) end
print("group awards sync ok")
