-- The author's update note (F-424, D-323): the link "Update-Hinweis" on the page Amisia-Versionen only for the author; a
-- confirmed click asks the guild, waits for the answers and reaches everyone online with an older version by addon
-- message, never by a chat line: UN from 2.183.0 on, two hellos to older ones (the second true again); who updated
-- meanwhile, is offline or runs the newest gets nothing; nobody twice in 12 hours; nothing in the lockdown. The
-- receiving side: UN only from the author, by whisper, naming a newer version; one line in the own chat window.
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
NS.VERSION = "2.190.0"
own = NS.VERSION
local function hello(from, v, lang)
    STUB.fire("CHAT_MSG_ADDON", "Amisia", ("1HI\t%s\t1\t-\t-\trg\t%s"):format(v, lang), "GUILD", from, "", 0, 0, "", 0)
end
hello("Fraktur Eins", own, "deDE")
hello("Chorf Zwei", "2.173.0", "deDE")
hello("Anna Bergmann", "2.183.0", "frFR")
hello("Upda Ted", "2.105.0", "deDE")
hello("Moe Weg", "2.105.0", "deDE")
STUB.tick(1)

-- the addon messages to one player after the own answers: { text, target }
local sent = {}
local send = C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage = function(prefix, text, chan, target)
    if chan == "WHISPER" then sent[#sent + 1] = { text = text, target = target } end
    return send(prefix, text, chan, target)
end

NS.ShowPage("versions")
local f = assert(NS.PageFrame("versions"))
assert(NS.Feedback.IsAuthor() and f.note, "the author has the link")
assert(f.note:IsEnabled() and has(f.note.tip, "jetzt 3"), tostring(f.note.tip))

-- the click asks first; nothing goes out before the answers had their time
f.note:Click()
assert(AmisiaConfirmFrame:IsShown() and has(AmisiaConfirmFrame.text:GetText(), own .. ": 3."), AmisiaConfirmFrame.text:GetText())
assert(#sent == 0)
AmisiaConfirmFrame.ok:Click()
assert(not f.note:IsEnabled() and has(f.note.tip, "Fragt gerade"), tostring(f.note.tip))
STUB.tick(5)
assert(#sent == 0, "waits for the answers")
hello("Upda Ted", own, "deDE")
STUB.tick(20)
assert(#STUB.chat == 0, "no whisper, no chat line")
local by = {}
for _, m in ipairs(sent) do
    by[m.target] = by[m.target] or {}
    table.insert(by[m.target], m.text)
end
local old, new = by["Chorf Zwei"], by["Anna Bergmann"]
assert(#sent == 3 and #old == 2 and #new == 1, "the two still outdated: " .. #sent)
assert(new[1] == "1UN\t" .. own, new[1])
assert(old[1]:find("^1HI\t" .. own:gsub("%.", "%%.") .. "\t2\tL\t"), old[1])
assert(old[2]:find("^1HI\t" .. own:gsub("%.", "%%.") .. "\t1\t") and not old[2]:match("^1HI\t[^\t]+\t1\t(%u*)"):find("L"), "the true hello last: " .. old[2])

-- not again within 12 hours, again after them
STUB.tick(1.2)
NS.Refresh()
assert(not f.note:IsEnabled() and has(f.note.tip, "benachrichtigt: 2"), tostring(f.note.tip))
for name in pairs(AmisiaDB.sync.told) do AmisiaDB.sync.told[name] = time() - 12 * 3600 end
NS.Refresh()
assert(f.note:IsEnabled() and has(f.note.tip, "jetzt 2"))

-- the chat lockdown of a boss fight: locked, and nothing goes out when it starts in the meantime
f.note:Click()
AmisiaConfirmFrame.ok:Click()
STUB.chatLock = true
STUB.tick(25)
assert(#sent == 3, "nothing in the lockdown")
NS.Refresh()
assert(not f.note:IsEnabled() and has(f.note.tip, "gesperrt"), tostring(f.note.tip))
STUB.chatLock = false

-- a note caught in the queue by a lockdown falls after 5 minutes: nobody counts as told, the next click tries again
STUB.tick(2)
AmisiaDB.sync.told = {}
local msgs, keepMsg = {}, NS.msg
NS.msg = function(t) msgs[#msgs + 1] = t end
hello("Chorf Zwei", "2.173.0", "deDE"); STUB.tick(1)
local function click() NS.Refresh(); f.note:Click(); AmisiaConfirmFrame.ok:Click(); STUB.tick(17.05) end
local before = #sent
C_ChatInfo.SendAddonMessage = function() return 3 end   -- the client throttles: everything waits
click()
assert(next(AmisiaDB.sync.told) == nil and #sent == before, "nothing went out, nobody is told")
assert(#NS.VersionNoteTargets() < 2, "the first one waits in the queue: no second note for it")
STUB.tick(700)
C_ChatInfo.SendAddonMessage = function(prefix, text, chan, target)
    if chan == "WHISPER" then sent[#sent + 1] = { text = text, target = target } end
    return send(prefix, text, chan, target)
end
STUB.tick(60)
assert(next(AmisiaDB.sync.told) == nil and #NS.VersionNoteTargets() == 2, "both may get it again")
click(); STUB.tick(20)
assert(AmisiaDB.sync.told["Chorf Zwei"] and AmisiaDB.sync.told["Anna Bergmann"], "told once it went")

-- one more comes online: the line says how many were told before, the row's tooltip when
hello("Upda Ted", "2.105.0", "deDE"); STUB.tick(1)
NS.Refresh(); f.note:Click()
assert(has(AmisiaConfirmFrame.text:GetText(), "benachrichtigt: 2."), AmisiaConfirmFrame.text:GetText())
AmisiaConfirmFrame.ok:Click(); STUB.tick(30)
assert(has(msgs[#msgs], "geht an 1 Spieler. Schon in den letzten 12 Stunden benachrichtigt: 2."), msgs[#msgs])
local seenTip
for _, r in ipairs(NS.VersionsPageRows()) do
    if r.name == "Chorf Zwei" then for _, l in ipairs(NS.VersionsTooltipLines(r)) do seenTip = seenTip or has(l[1], "Update-Hinweis bekommen") end end
end
assert(seenTip, "the tooltip names it")
NS.msg = keepMsg

-- on load: an entry older than a day and broken ones go
AmisiaDB.sync.told = { A = time() - 90000, B = "x", C = time() - 60 }
NS.VersionLoaded(AmisiaDB)
assert(AmisiaDB.sync.told.C and not AmisiaDB.sync.told.A and not AmisiaDB.sync.told.B)

---------------------------------------------------------------------------
-- the reader
---------------------------------------------------------------------------
STUB.player = "Chorf Zwei"
NS.ShowPage("versions")
local lines = {}
NS.msg = function(t) lines[#lines + 1] = t end
local function note(from, chan, v)
    STUB.tick(61)
    lines = {}
    STUB.fire("CHAT_MSG_ADDON", "Amisia", "1UN\t" .. v, chan, from, "", 0, 0, "", 0)
    STUB.tick(1)
    return #lines, lines[1]
end
local n, text = note("Vulo Vultrox", "WHISPER", "2.191.0")
assert(n == 1 and has(text, "neue Version von Amisia: 2.191.0. Du hast noch 2.190.0.") and has(text, "CurseForge"), tostring(text))
assert(note("Fraktur Eins", "WHISPER", "2.191.0") == 0, "only from the author")
assert(note("Vulo Vultrox", "GUILD", "2.191.0") == 0, "only to one player")
assert(note("Vulo Vultrox", "WHISPER", own) == 0, "nothing newer: no line")
assert(note("Vulo Vultrox", "WHISPER", "9.9.9|cff") == 0, "a broken version is refused")
assert(NS.VersionSendNote("Fraktur Eins", "2.100.0", "2.191.0") == nil, "nobody else sends one")
