-- A raid's set tokens (F-295, D-221): the generated pieces per class and spec (Data/TierTokens.lua), the token as the own
-- set piece in the boss's loot, its pieces as rows under it on a click (all classes, or with a spec in the head's picker
-- only its own), and the order of the loot by drop chance or quality.
local T = NS.Theme
local BV, TT, D = T.DBOSS, NS.TierTokens, NS.Dungeons
local function plain(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- the data: "Verderbter Helm der Schildwache" is three paladin, one rogue and two priest helms
local HELM = 279032
local by = {}
for _, p in ipairs(TT.Pieces(HELM)) do by[p.class] = (by[p.class] or 0) + 1 end
assert(by.PALADIN == 3 and by.ROGUE == 1 and by.PRIEST == 2 and #TT.Pieces(HELM) == 6)
assert(TT.Piece(HELM, "PRIEST", "shadow").id == 280924 and TT.Piece(HELM, "PRIEST", "holy").id == 280918 and TT.Piece(HELM, "PRIEST", "disc").id == 280918)
assert(TT.Piece(HELM, "ROGUE", "dps").id == 280877 and TT.Piece(HELM, "MAGE", "fire") == nil and TT.Piece(HELM, "PALADIN").id == 280930)
assert(TT.Pieces(17064) == nil and TT.Pieces(nil) == nil)
assert(TT.SpecText(TT.Piece(HELM, "PRIEST", "holy")) == "Disziplin (Schaden), Disziplin (Heilung), Heilig" and TT.SpecText(TT.Piece(HELM, "ROGUE")) == "")
-- every spec of every class finds exactly one piece of each place's three tokens
for _, first in ipairs({ 279024, 279028, 279031, 279034, 279037, 279040 }) do
    for class in pairs(NS.Gear.CLASS_NAMES) do
        for _, sp in ipairs(NS.Gear.Specs(class)) do
            local n = 0
            for token = first, first + 2 do
                for _, p in ipairs(TT.Pieces(token)) do if TT.For(p, class, sp.key) then n = n + 1 end end
            end
            assert(n == 1, class .. " " .. sp.key .. " at " .. first .. ": " .. n)
        end
    end
end

-- Onyxia: the tokens, a necklace and a blue sword with a known chance
STUB.class, STUB.level, STUB.faction = "PRIEST", 60, "Alliance"
NS.GEAR = { built = "test-tier-tokens", Z = {}, I = {}, S = { { "X", "Onyxia's Lair", "Onyxia", 249, 2159, 1, 0 } }, BL = { [10184] = { 279031, HELM } } }
local function gear(id, name, loc, q, class, sub, stats)
    STUB.item(id, name, q)
    local it = STUB.items[id]
    it.equipLoc, it.classID, it.subclassID, it.minLevel, it.stats = "INVTYPE_" .. loc, class or 4, sub or 1, 60, stats or {}
end
gear(901, "Onyxias Kette", "NECK", 4, 4, 0, { ITEM_MOD_INTELLECT_SHORT = 9 })
NS.GEAR.I[901] = { "NECK", 4, 0, 60, 4, 1, 65, 0, 0, 0, 1 }
gear(902, "Blaues Schwert", "WEAPON", 3, 2, 7, { ITEM_MOD_STRENGTH_SHORT = 9 })
NS.GEAR.I[902] = { "WEAPON", 2, 7, 60, 3, 1, 60, 0, 0, 0, 1 }
STUB.item(HELM, "Verderbter Helm der Schildwache", 4)
STUB.item(279031, "Verderbter Helm des Wächters", 4)
for _, token in ipairs({ HELM, 279031 }) do
    for _, p in ipairs(TT.Pieces(token)) do
        gear(p.id, "Helm " .. p.id, "HEAD", 4, 4, 1, { ITEM_MOD_INTELLECT_SHORT = 17, ITEM_MOD_SPELL_POWER_SHORT = 27 })
    end
end
local chances = NS.DROP_CHANCES
-- without the guild's own kills in the data: a real Onyxia kill would count beside the chances here
local bis = NS.BIS
NS.BIS = nil
NS.DROP_CHANCES = { OC = { [10184] = { k = 20, s = "d", it = { [902] = 10 } } }, OX = {} }
NS.Gear._reset()
STUB.fire("PLAYER_LEVEL_UP")

local function row(id)
    for _, it in ipairs(D.BossLoot("onyxia", "Onyxia", 10184)) do if it.id == id then return it end end
end
assert(row(HELM).upgrade and row(HELM).gain > 0, "the own set piece counts")
assert(row(HELM).fit == true and #row(HELM).pieces == 6, "a priest's token")
assert(row(279031).fit == false and not row(279031).upgrade, "not a priest's")
assert(row(901).pieces == nil)

NS.ShowRaid("onyxia")
local P = NS.PageFrame("raidjournal")
local V = P.bossView
local function shown()
    local out = {}
    for _, e in ipairs(V.loot.items) do out[#out + 1] = e.id end
    return table.concat(out, ",")
end
local function rowOf(id)
    for _, r in ipairs(V.loot.rows) do if r:IsShown() and r.item and r.item.id == id then return r end end
end
-- the order: the only known chance first, by quality last
assert(shown():sub(1, 4) == "902,", shown())
assert(V.head.sorts.chance.on and not V.head.sorts.quality.on and V.head.sorts.chance:IsShown())
V.head.sorts.quality:Click()
assert(shown():sub(-4) == ",902" and AmisiaDB.settings.bis.lootSort == "quality", shown())
assert(V.head.sorts.quality.on and not V.head.sorts.chance.on)
V.head.sorts.chance:Click()
assert(shown():sub(1, 4) == "902," and AmisiaDB.settings.bis.lootSort == nil)

-- a click on the token shows its pieces: the own class first, the rest after it; a second one hides them
local before = #V.loot.items
local function scroll(n) V.loot:GetScript("OnMouseWheel")(V.loot, n) end
scroll(-50)
local r = rowOf(HELM)
assert(r.fold:IsShown() and r.fold.texture == BV.PLUS and plain(r.sub:GetText()) == "Set-Marke: Paladin, Schurke, Priester", plain(r.sub:GetText()))
r:Click()
assert(#V.loot.items == before + 6)
local at
for i, e in ipairs(V.loot.items) do if e.id == HELM then at = i end end
local list = V.loot.items
assert(list[at + 1].piece.class == "PRIEST" and list[at + 2].piece.class == "PRIEST" and list[at + 3].piece.class == "PALADIN" and list[at + 6].piece.class == "ROGUE")
-- the list moved so far that the pieces show, the token still in view
assert(rowOf(HELM) and rowOf(HELM).fold.texture == BV.MINUS and rowOf(280918) and rowOf(280924), "in view")
assert(V.loot.offset == math.min(at - 1, at + 6 - V.loot.rowCount), V.loot.offset .. " " .. V.loot.rowCount)
-- the row of an item, the list scrolled to it
local function to(id)
    scroll(50)
    for _ = 1, #V.loot.items do
        if rowOf(id) then return rowOf(id) end
        scroll(-1)
    end
    error("no row for " .. id)
end
local shadow = to(280924)
assert(plain(shadow.name:GetText()) == "Helm 280924" and plain(shadow.sub:GetText()) == "iLvl 141 · Priester · Schatten", plain(shadow.sub:GetText()))
assert(not shadow.fold:IsShown() and shadow.indent == BV.PIECE_X)
assert(plain(to(280877).sub:GetText()) == "iLvl 141 · Schurke", plain(to(280877).sub:GetText()))
-- Shift links the token, it does not fold it; the right button opens the item's menu
STUB.shift = true
to(HELM):Click()
STUB.shift = false
assert(#V.loot.items == before + 6, "Shift leaves it open")
to(HELM):Click()
assert(#V.loot.items == before, "folded again")
scroll(50)
for _, x in ipairs(V.loot.rows) do if x:IsShown() then assert((x.indent or 0) == 0, "no row keeps the indent") end end

-- with a spec in the picker: only the own token and in it only the own piece
NS.BisSetSpec("shadow")
P.lootSpec = true
P.tokenOpen = { [HELM] = true }
NS.Refresh()
assert(not shown():find("279031", 1, true), "the other classes' token is gone: " .. shown())
assert(shown():find("279032,280924", 1, true) and not shown():find("280918", 1, true) and not shown():find("280930", 1, true), shown())
P.lootSpec, P.tokenOpen = nil, nil
NS.Refresh()
-- the star shines for the wish on the own piece, and a click puts it out (2026-12-13)
NS.WishAdd(280924)
NS.Refresh()
scroll(-50)
assert(to(HELM).star.on, "the token's star shines for its piece")
to(HELM).star:Click()
NS.Refresh()
assert(not to(HELM).star.on and NS.BisChar().wish[280924] == nil, "the click takes the wish back")
NS.DROP_CHANCES, NS.BIS = chances, bis
print("tier tokens ok")
