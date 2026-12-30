--[[clients Vulo_Sturmwind Kim_Eisherz Anna]]
-- The buttons "Minor Upgrade" (1-98) and "Diss" (1-97) under Mainspec and Offspec (F-426): the lead's round says that it counts them, the
-- order is reserved, MS, MU, OS, DE; none in a tie-break, a bid round or one of a lead with an older version; the award's kind and note.
local VULO, KIM, ANNA = "Vulo Sturmwind", "Kim Eisherz", "Anna"
local LINK = "|cffa335ee|Hitem:32235::::::::70:::::|h[Cursed Vision of Sargeras]|h|r"
BUS.setRaid({ VULO, KIM, ANNA })
BUS.setGuild({ { name = VULO, rank = 1 }, { name = KIM, rank = 1 }, { name = ANNA, rank = 4 } })
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.item(32235, "Cursed Vision of Sargeras", 4)
        STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player ~= "Anna"
        STUB.party = true
        STUB.leader = STUB.player == "Vulo Sturmwind"
        for _, m in ipairs(STUB.roster) do m.leader = m.name == "Vulo Sturmwind" end
        STUB.instance = { name = "Stratholme", type = "party", id = 329 }
        RANDOMS = {}
        RandomRoll = function(lo, hi) RANDOMS[#RANDOMS + 1] = lo .. "-" .. hi end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("PLAYER_ENTERING_WORLD"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(30)
-- the server's line, read by everyone
local function says(name, value, high)
    for _, c in ipairs(CLIENTS) do
        C(c:gsub("_", " "), ("STUB.fire('CHAT_MSG_SYSTEM', RANDOM_ROLL_RESULT:format(%q, %d, 1, %d))"):format(name, value, high))
    end
end
local function row(name, what) return C(name, "local row = AmisiaRollWindow.rows[1]; return " .. what) end
local function start()
    C(VULO, "NS.StopRoll()"); BUS.tick(12)
    assert(C(VULO, ("return NS.StartRoll(%q, 20) == true"):format(LINK)))
    BUS.tick(2)
end
local function winner() C(VULO, "NS.StopRoll()"); BUS.tick(1); return C(VULO, "return NS.LastRoll().winner") end
local function kind(name) return C(VULO, ("local k, n = NS.RollKind(32235, %q); return k .. '/' .. tostring(n)"):format(name)) end

-- both windows offer them, each under the button above it
start()
for _, who in ipairs({ VULO, KIM }) do
    assert(row(who, "row.mu:IsShown() and row.de:IsShown() and row.mu:IsEnabled()"), who)
    assert(row(who, "select(4, row.mu:GetPoint(1)) == select(4, row.ms:GetPoint(1)) and select(4, row.de:GetPoint(1)) == select(4, row.os:GetPoint(1))"), "the columns")
    assert(row(who, "select(5, row.mu:GetPoint(1)) < select(5, row.ms:GetPoint(1)) - row.ms:GetHeight()"), "the line under it")
end
assert(row(KIM, "row.de:GetText()"):find("INV_Enchant_Disenchant", 1, true), "the disenchant icon")
C(KIM, "AmisiaRollWindow.rows[1].mu:Click()")
C(ANNA, "AmisiaRollWindow.rows[1].de:Click()")
assert(C(KIM, "RANDOMS[1]") == "1-98" and C(ANNA, "RANDOMS[1]") == "1-97", "their ranges")
assert(row(KIM, "not row.ms:IsEnabled() and not row.mu:IsEnabled() and not row.de:IsEnabled()"), "one roll only")
-- the order: DE < OS < MU < MS, whatever the number
says(ANNA, 97, 97)
assert(row(KIM, "row.leader:GetText()"):find("97 (Diss)", 1, true), row(KIM, "row.leader:GetText()"))
says(VULO, 60, 99)
assert(row(KIM, "row.leader:GetText()"):find("60 (Offspec)", 1, true))
says(KIM, 5, 98)
assert(row(ANNA, "row.leader:GetText()"):find("5 (Minor Upgrade)", 1, true))
assert(row(VULO, "row.leader:GetText()"):find("5 (Minor Upgrade)", 1, true), "the lead's ranking says the same")
assert(row(KIM, "row.status:GetText()"):find("Gewürfelt: Minor Upgrade 5", 1, true), row(KIM, "row.status:GetText()"))
assert(winner() == KIM, "a minor upgrade before offspec")
assert(row(ANNA, "row.status:GetText()"):find("Gewinner: Kim Eisherz (5, Minor Upgrade)", 1, true), row(ANNA, "row.status:GetText()"))
assert(kind(KIM) == "MS/Minor Upgrade" and kind(ANNA) == "-/Diss" and kind(VULO) == "OS/nil", kind(KIM) .. " " .. kind(ANNA))

-- mainspec before a minor upgrade; only Diss left: it wins
start(); says(KIM, 98, 98); says(ANNA, 2, 100)
assert(winner() == ANNA)
start(); says(ANNA, 3, 97)
assert(winner() == ANNA)

-- one who reserved it and only wants it disenchanted stands last too
C(VULO, "KEPT = NS.ReservedBy; NS.ReservedBy = function() return { 'Anna' } end")
start(); says(ANNA, 97, 97); says(KIM, 1, 99)
assert(row(KIM, "row.leader:GetText()"):find("1 (Offspec)", 1, true) and row(VULO, "row.leader:GetText()"):find("1 (Offspec)", 1, true))
assert(winner() == KIM and kind(ANNA) == "-/Diss")
start(); says(ANNA, 1, 98); says(KIM, 100, 100)
assert(winner() == ANNA, "her reservation with a minor upgrade")
C(VULO, "NS.ReservedBy = KEPT")

-- a tie of two minor upgrades: the tie-break is a plain roll, the award keeps the kind of the round before
start(); says(ANNA, 40, 98); says(KIM, 40, 98)
C(VULO, "NS.StopRoll()"); BUS.tick(2)
C(VULO, "NS.RerollTie()"); BUS.tick(2)
assert(row(KIM, "row.ms:IsShown() and not row.mu:IsShown() and not row.de:IsShown()"), "none in a tie-break")
says(ANNA, 90, 98); says(KIM, 10, 100)
assert(winner() == KIM and kind(KIM) == "MS/Minor Upgrade", kind(KIM))

-- by hand; the wrong range is refused
start()
assert(C(VULO, "return NS.AddManualRoll('Anna', 98, 'mu').kind") == "MU" and C(VULO, "return NS.AddManualRoll('Anna', 98, 'de')") == nil)
C(VULO, "NS.StopRoll()"); BUS.tick(12)

-- a lead with an older version does not count them: no buttons, and such a roll leads nowhere
C(KIM, [[NS._rollWindow.start({ "00aa", "item:32235", "20", "R", "-", "-", "-", "-", "-" }, "Vulo Sturmwind", "Vulo Sturmwind")]])
assert(row(KIM, "row.ms:IsShown() and not row.mu:IsShown() and not row.de:IsShown()"), "an older lead")
says(ANNA, 98, 98)
assert(row(KIM, "row.leader:GetText()"):find("Noch kein Wurf", 1, true))
-- nor a bid round
C(KIM, [[NS._rollWindow.start({ "00ab", "item:32235", "20", "B", "-", "-", "2", "-", "-" }, "Vulo Sturmwind", "Vulo Sturmwind")]])
assert(row(KIM, "row.bidBtn:IsShown() and not row.mu:IsShown()"))

-- the award dialog: Diss has no kind, the note says it; a typed note stays
C(VULO, [[NS.StartRoll("]] .. LINK .. [[", 20); STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format("Anna", 50, 1, 97)); NS.StopRoll()
    S0 = { id = "x", zone = "Stratholme", date = "2026-12-30", t0 = time(), members = { Anna = {} }, awards = {}, drops = {}, kills = {} }
    NS.ShowAwardDialog("]] .. LINK .. [[", S0, "Anna")]])
assert(C(VULO, "return AmisiaAwardDialog.note:GetText()") == "Diss" and C(VULO, "return AmisiaAwardDialog.kinds['-'].on") == true)
assert(C(VULO, "return AmisiaAwardDialog.plus.on") ~= true, "no plus-one")
print("roll kinds ok")
