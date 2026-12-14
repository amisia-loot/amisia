-- The raiders' roll window: who leads the round, in class colour (D-227, F-303), and its buttons, all of one
-- width, the same gap apart and in the middle of the window.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end
STUB.roster = { { name = "Vuloo", class = "PRIEST" }, { name = "Fraktur", class = "SHAMAN" }, { name = "Chorf Berg", class = "WARRIOR" },
                { name = "Kim Eisherz", class = "MAGE" } }
STUB.playerRaidIndex, STUB.class = 1, "PRIEST"
STUB.fire("GROUP_ROSTER_UPDATE")
RAID_CLASS_COLORS.MAGE = { r = 0.25, g = 0.78, b = 0.92, colorStr = "ff3fc7eb" }
RAID_CLASS_COLORS.ROGUE = { r = 1, g = 0.96, b = 0.41, colorStr = "fffff468" }
local link = STUB.item(32235, "Cursed Vision of Sargeras", 4)
RandomRoll = function() end
local RW = NS._rollWindow
local n = 0
local function start(fields, opts)
    n = n + 1
    local f = { ("%04x"):format(n), "item:32235", "20", "R", "-", "-", "-", "-", "-" }
    for k, v in pairs(fields or {}) do f[k] = v end
    return RW.start(f, "Fraktur", "Fraktur", opts)
end
local function row(i) return AmisiaRollWindow.rows[i or 1] end
local function says(name, value, high) STUB.fire("CHAT_MSG_SYSTEM", RANDOM_ROLL_RESULT:format(name, value, 1, high or 100)) end
local function lead() return row().leader:GetText() end
local VULO, KIM, CHORF, FRAK = "|cffffffffVuloo|r", "|cff3fc7ebKim Eisherz|r", "|cffc79c6eChorf Berg|r", "|cff0070deFraktur|r"
local function want(text) assert(lead() == text, tostring(lead()) .. " / " .. text) end

-- the user's case: the own 10, then an 18 takes its place
start()
assert(row().leader:IsShown() and has(lead(), "Noch kein Wurf."), tostring(lead()))
says("Vuloo", 10)
want("Vorn: " .. VULO .. " 10 (Mainspec)")
says("Kim Eisherz", 18)
want("Vorn: " .. KIM .. " 18 (Mainspec)")
assert(has(row().status:GetText(), "Gewürfelt: Mainspec 10"), "the own number stays under the buttons")
-- what does not count: a lower one, a second roll, another range, someone outside; offspec is behind mainspec
says("Chorf Berg", 3); says("Chorf Berg", 99); says("Fraktur", 100, 1000); says("Fremder", 100); says("Fraktur", 99, 99)
want("Vorn: " .. KIM .. " 18 (Mainspec)")
-- the clock over: a late roll does not count
start(); says("Kim Eisherz", 5); STUB.tick(20.2); says("Fraktur", 90)
want("Vorn: " .. KIM .. " 5 (Mainspec)")

-- offspec alone, then mainspec, then the one who reserved; the same number: both names
start({ [6] = "Chorf" })
says("Fraktur", 90, 99); want("Vorn: " .. FRAK .. " 90 (Offspec)")
says("Kim Eisherz", 7); want("Vorn: " .. KIM .. " 7 (Mainspec)")
says("Vuloo", 7); want("Vorn: " .. KIM .. ", " .. VULO .. " 7 (Mainspec)")
says("Chorf Berg", 2); want("Vorn: " .. CHORF .. " 2 (Reserviert)")

-- a tie-break counts the tied only
start({ [5] = "T", [9] = "Vuloo,Kim Eisherz" })
says("Fraktur", 95); assert(has(lead(), "Noch kein Wurf."))
says("Kim Eisherz", 40); want("Vorn: " .. KIM .. " 40 (Mainspec)")
-- the end: the result, no leader
RW.finish(RW.rounds()[1].rid, "Fraktur", "Kim Eisherz", "40:MS", false, "D")
assert(not row().leader:IsShown() and has(row().status:GetText(), "Gewinner: Kim Eisherz (40, MS)"))

-- the lead's own round shows its ranking: a hand roll and a removed one too
NS.Set("ui.view", "officer")
AmisiaRollWindow:Hide()
assert(NS.StartRoll(link, 20, nil, { practice = 1, roster = { "Vuloo", "Anna" }, reserved = {} }))
local cur = NS.CurrentRoll()
if not AmisiaRollWindow:IsShown() then NS.RollWindowPractice(cur) end
NS.PracticeRoll(cur, "Anna", 60, "MS", "ROGUE"); RW.refresh()
want("Vorn: |cfffff468Anna|r 60 (Mainspec)")
NS.PracticeRoll(cur, "Vuloo", 61, "MS", "PRIEST"); RW.refresh()
want("Vorn: " .. VULO .. " 61 (Mainspec)")
NS.StopRoll()
AmisiaRollWindow:Hide()

-- two items side by side: nobody can tell which one another raider rolled for
start(nil, { foreign = true, keep = true, key = "a" }); start(nil, { foreign = true, keep = true, key = "b" })
says("Kim Eisherz", 50)
assert(has(row(1).leader:GetText(), "Noch kein Wurf.") and has(row(2).leader:GetText(), "Noch kein Wurf."))
AmisiaRollWindow:Hide()

---------------------------------------------------------------------------
-- the buttons
---------------------------------------------------------------------------
-- every line: one width, one gap, as far from the left as from the right
local function checkButtons(count, lines, what)
    local r = row()
    local at, seen = {}, 0
    for _, b in ipairs({ r.ms, r.os, r.need, r.greed, r.bidEdit, r.bidBtn, r.opts[1], r.opts[2], r.opts[3], r.opts[4], r.pass }) do
        if b:IsShown() then
            local _, _, _, x, y = b:GetPoint(1)
            if b == r.bidEdit then y = select(5, r.pass:GetPoint(1)) end   -- a lower box in the middle of its line
            at[y] = at[y] or {}
            table.insert(at[y], { x = x, w = b:GetWidth() })
            seen = seen + 1
        end
    end
    assert(seen == count, what .. ": " .. seen)
    local width, k = r:GetWidth(), 0
    for _, line in pairs(at) do
        k = k + 1
        table.sort(line, function(a, b) return a.x < b.x end)
        for i, b in ipairs(line) do
            assert(b.w == r.pass:GetWidth(), what .. ": one width")
            if i > 1 then assert(b.x - line[i - 1].x - b.w == 8, what .. ": one gap") end
        end
        local right = width - line[#line].x - line[#line].w
        assert(math.abs(right - line[1].x) <= 1, what .. ": in the middle, " .. line[1].x .. " / " .. right)
    end
    assert(k == lines, what .. ": lines " .. k)
    -- the status line under the last button, inside the row
    local _, _, _, _, sy = r.status:GetPoint(1)
    for y in pairs(at) do assert(sy <= y - r.pass:GetHeight() - 4, what .. ": the status under the buttons") end
    assert(r:GetHeight() >= -sy + 12, what .. ": the row holds the status")
end
start(); checkButtons(3, 1, "roll")
start({ [4] = "N", [7] = "1500", [8] = "750" }); checkButtons(3, 1, "need")
assert(not row().leader:IsShown(), "no rolls, no leader")
start({ [4] = "B", [7] = "10" }); checkButtons(3, 1, "bid")
start(nil, { foreign = true, ranges = { MS = { min = 1, max = 100, label = "MS" } } }); checkButtons(2, 1, "one range")
start({ [4] = "C" }, { foreign = true, options = { "Bedarf", "Gier", "Kleines Upgrade" } }); checkButtons(4, 2, "council of three")
start({ [4] = "C" }, { foreign = true, options = { "BiS", "Upgrade", "Offspec", "Style" } }); checkButtons(5, 2, "council of four")
print("roll window leader ok")
