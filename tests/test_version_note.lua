-- The author's update note (F-424, D-323): the link "Update-Hinweis" on the page Amisia-Versionen only for the author; a
-- confirmed click asks the guild, waits for the answers and whispers everyone online with an older version, German to a
-- German client, else English, one line under 255 bytes, 1.5 s apart; who updated meanwhile, is offline or runs the
-- newest gets nothing; nobody twice in 12 hours; nothing in the chat lockdown.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

STUB.player = "Vulo Vultrox"
STUB.guild = {
    { name = "Vulo Vultrox", class = "PRIEST", rank = 1 },
    { name = "Fraktur Eins", class = "SHAMAN", rank = 1 },
    { name = "Chorf Zwei", class = "WARRIOR", rank = 3 },
    { name = "Anna Bergmann", class = "PRIEST", rank = 4 },
    { name = "Upda Ted", class = "ROGUE", rank = 4 },
    { name = "Moe Weg", class = "MAGE", rank = 4, online = false, last = { 0, 0, 3, 0 } },
    { name = "Ohne Addon", class = "DRUID", rank = 4 },
}
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(11)
local own = NS.VERSION
local function hello(from, v, lang)
    STUB.fire("CHAT_MSG_ADDON", "Amisia", ("1HI\t%s\t1\t-\t-\trg\t%s"):format(v, lang), "GUILD", from, "", 0, 0, "", 0)
end
hello("Fraktur Eins", own, "deDE")
hello("Chorf Zwei", "2.173.0", "deDE")
hello("Anna Bergmann", "2.105.0", "frFR")
hello("Upda Ted", "2.105.0", "deDE")
hello("Moe Weg", "2.105.0", "deDE")
STUB.tick(1)

local function whispers()
    local out = {}
    for _, m in ipairs(STUB.chat) do
        if m.chan == "WHISPER" then out[#out + 1] = m end
    end
    return out
end

NS.ShowPage("versions")
local f = assert(NS.PageFrame("versions"))
assert(NS.Feedback.IsAuthor() and f.note, "the author has the link")
assert(f.note:IsEnabled() and has(f.note.tip, "jetzt 3"), tostring(f.note.tip))

-- the click asks first; nothing goes out before the answers had their time
f.note:Click()
assert(AmisiaConfirmFrame:IsShown() and has(AmisiaConfirmFrame.text:GetText(), own .. ": 3."), AmisiaConfirmFrame.text:GetText())
assert(#whispers() == 0)
AmisiaConfirmFrame.ok:Click()
assert(not f.note:IsEnabled() and has(f.note.tip, "Fragt gerade"), tostring(f.note.tip))
STUB.tick(5)
assert(#whispers() == 0, "waits for the answers")
hello("Upda Ted", own, "deDE")
STUB.tick(12.5)
assert(#whispers() == 1, "one at a time: " .. #whispers())
STUB.tick(5)
local w = whispers()
assert(#w == 2, "the two still outdated: " .. #w)
local by = {}
for _, m in ipairs(w) do
    by[m.target] = m.text
    assert(#m.text <= 255, "one chat line: " .. #m.text)
    assert(has(m.text, own) and has(m.text, "CurseForge"), m.text)
end
assert(has(by["Chorf Zwei"], "Du hast 2.173.0"), "German client: German")
assert(has(by["Anna Bergmann"], "you have 2.105.0"), "any other client: English")

-- not again within 12 hours, again after them
STUB.tick(1.2)
NS.Refresh()
assert(not f.note:IsEnabled() and has(f.note.tip, "angeschrieben: 2"), tostring(f.note.tip))
for name in pairs(AmisiaDB.sync.told) do AmisiaDB.sync.told[name] = time() - 12 * 3600 end
NS.Refresh()
assert(f.note:IsEnabled() and has(f.note.tip, "jetzt 2"))

-- the chat lockdown of a boss fight: locked, and nothing goes out when it starts in the meantime
f.note:Click()
AmisiaConfirmFrame.ok:Click()
STUB.chatLock = true
STUB.tick(25)
assert(#whispers() == 2, "nothing in the lockdown")
NS.Refresh()
assert(not f.note:IsEnabled() and has(f.note.tip, "gesperrt"), tostring(f.note.tip))
STUB.chatLock = false

-- on load: an entry older than a day and broken ones go
AmisiaDB.sync.told = { A = time() - 90000, B = "x", C = time() - 60 }
NS.VersionLoaded(AmisiaDB)
assert(AmisiaDB.sync.told.C and not AmisiaDB.sync.told.A and not AmisiaDB.sync.told.B)
