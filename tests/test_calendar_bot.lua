-- F-223 (D-148, spec docs/specs/2026-11-16-kalender-termin-aus-discord.md): an event of the sign-up bot
-- in Discord, pasted as its JSON. "Termin anlegen ..." > "Aus Discord ..." fills the form with the
-- event's day, time (the calendar's clock), title (31 characters, the whole one into the description)
-- and description (Discord's decorations away) and picks the instance the title names; the player still
-- clicks "Anlegen". The same JSON pasted into the lineup gives the sign-ups with role and class. The
-- first JSON below is made up after the bot's documented fields; a real event (2026-11-29) follows.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

STUB.player, STUB.class = "Vulo Pala", "PALADIN"
STUB.guild = {
    { name = "Vulo Hunt", rank = 2, class = "HUNTER", level = 60 },
    { name = "Vulo Pala", rank = 3, class = "PALADIN", level = 58 },
    { name = "Xorgok", rank = 3, class = "WARRIOR", level = 60 },
    { name = "Thymae", rank = 3, class = "DRUID", level = 60 },
}
_G.CanEditGuildEvent = function() return false end

local now = os.date("*t", STUB.now)
local function epochIn(days, hour, minute)
    return os.time({ year = now.year, month = now.month, day = now.day + days, hour = hour or 20, min = minute or 0 })
end
local start = epochIn(6, 19, 45)

local cal = STUB.calendar({
    events = {},
    month = { { title = "Schon da", at = start, eventType = 0, id = 71, calendarType = "GUILD_EVENT" } },
    create = true, maxDays = 60,
    textures = { [0] = { { title = "Molten Core" }, { title = "Black Temple" } }, [1] = { { title = "Burg Schattenfang" } } },
})
STUB.fire("PLAYER_ENTERING_WORLD"); STUB.tick(2)
local CB, CC = NS.CalBot, NS.CalCreate
assert(CB and CB.Available(), "the client reads JSON")

local function json(at, title, extra)
    return ([[{"id":"998707032230203474","serverId":"1","leaderName":"Vulo","channelName":"raids",
 "title":"%s","description":"**Bitte** Feuerresi mitbringen <@123456> :fire:\nInfos: https://example.org/x <t:1800000000:R>",
 "startTime":%s,"endTime":%s,"date":"22-11-2026","time":"19:45",
 "advancedSettings":{"duration":180,"limit":25,"classes":[{"name":"Tank"}]},
 "signUps":[
  {"name":"Xorgok","id":1,"userId":"11","className":"Tank","specName":"Protection","roleName":"Tanks","status":"primary","position":2},
  {"name":"Thymae","id":2,"userId":"12","className":"Druid","specName":"Balance","roleName":"Ranged","status":"primary","position":1},
  {"name":"Belugia","id":3,"userId":"13","className":"Priest","specName":"Holy1","roleName":"Healers","status":"primary","position":7},
  {"name":"Fervorstrike","id":4,"userId":"14","className":"Absence","specName":"Absence","status":"primary","position":14},
  {"name":"Essa","id":5,"userId":"15","className":"Tentative","specName":"Tentative","status":"primary","position":15},
  {"name":"Kinnell","id":6,"userId":"16","className":"Hunter","specName":"Marksmanship","roleName":"Ranged","status":"queued","position":16},
  {"name":"12345","id":7,"userId":"17","className":"Mage","specName":"Fire","roleName":"Ranged","status":"primary","position":17}
 ]%s}]]):format(title or "Black Temple", tostring(at), tostring(at + 3 * 3600), extra or "")
end

-- the reader: only an event of the bot, sizes and nesting capped
assert(CB.Looks(json(start)) and not CB.Looks("Tank\nXorgok") and not CB.Looks('{"title":"x"}'))
assert(select(2, CB.Read("Black Temple 19:45")) == "not")
assert(select(2, CB.Read('{"startTime":"bald","title":"x"}')) == "not", "a start that is no time")
assert(select(2, CB.Read('{"startTime":12,"title":"x"}')) == "not", "a start that is no sensible moment")
assert(select(2, CB.Read('{"startTime":' .. start .. ',"x":"' .. ("a"):rep(CB.MAX_JSON) .. '"}')) == "big")
assert(select(2, CB.Read('{"startTime":' .. start .. ',"x":' .. ("["):rep(30) .. ("]"):rep(30) .. '}')) == "big", "nested too deep")
assert(CB.Start({ startTime = start * 1000 }) == start, "a start in milliseconds")
assert(CB.Plain("**Hallo** <:Tank:123> <@&99> [Plan](https://example.org/a) ~~alt~~ :smile:", 80) == "Hallo Plan alt", CB.Plain("**Hallo** <:Tank:123> <@&99> [Plan](https://example.org/a) ~~alt~~ :smile:", 80))
assert(CB.Plain("\226\154\148\239\184\143 Raid \226\156\133 – „MC“ \226\173\144", 80) == "Raid – „MC“", "3-byte symbols go, dashes and quotes stay: " .. tostring(CB.Plain("\226\154\148\239\184\143 Raid \226\156\133 – „MC“ \226\173\144", 80)))

-- the form's values: day, time, title, description, the instance the title names
local f = assert(CB.Form(json(start)))
local sd = os.date("*t", start)
assert(f.time == 19 * 60 + 45 and os.date("%Y-%m-%d", f.day) == os.date("%Y-%m-%d", start), "day and time")
assert(f.title == "Black Temple" and f.type == 0 and f.tex == 2 and f.texTitle == "Black Temple", "title and instance")
assert(f.desc == "Bitte Feuerresi mitbringen Infos:", "the description without Discord's marks: [" .. f.desc .. "]")
assert(f.signups == 7 and f.kind == "signup")
-- a long title: cut to 31, whole at the start of the description
local long = "Black Temple Farmrun mit Gildenbank und Kuchen"
local f2 = assert(CB.Form(json(start, long)))
assert(#f2.title <= 31 and has(long, f2.title) and f2.desc:sub(1, #long) == long, f2.title .. " / " .. f2.desc)
-- no instance in the title: the player picks
local f3 = assert(CB.Form(json(start, "Gildentreffen")))
assert(f3.type == nil and f3.tex == nil)
-- past and too far ahead
assert(select(2, CB.Form(json(STUB.now - 3600))) == "past")
assert(select(2, CB.Form(json(STUB.now + 200 * 86400))) == "late")

-- the page: "Termin anlegen ..." > "Aus Discord ..." > paste > the form on the event's day
NS.SignupLoadTerms(); STUB.tick(1)
NS.ShowPage("calendar")
STUB.tick(1)
local P = NS.PageFrame("calendar")
NS.ShowCalendar(NS.NightOf(epochIn(2)))
STUB.tick(1)
P.create:Click()
assert(P.form:IsShown() and P.formBot:IsShown(), "the link in the form")
P.formBot:Click()
assert(P.botBox:IsShown() and not P.form:IsShown() and has(P.dayTitle:GetText(), "Termin aus Discord"), P.dayTitle:GetText())
assert(has(P.botHint:GetText(), "JSON"), "how to get it")
-- something else: the reason, the paste field stays
P.botBox.box:SetText("Black Temple\nTank (3): Xorgok")
P.botTake:Click()
assert(P.botBox:IsShown() and has(P.botHint:GetText(), "kein Termin des Anmelde-Bots"), P.botHint:GetText())
P.botBox.box:SetText(json(STUB.now - 3600))
P.botTake:Click()
assert(P.botBox:IsShown() and has(P.botHint:GetText(), "Vergangenheit"), P.botHint:GetText())
-- the event
P.botBox.box:SetText(json(start))
P.botTake:Click()
STUB.tick(1)
assert(P.form:IsShown() and not P.botBox:IsShown(), "the form again")
assert(has(P.dayTitle:GetText(), "Neuer Termin") and has(P.dayTitle:GetText(), ("%02d.%02d."):format(sd.day, sd.month)), P.dayTitle:GetText())
assert(P.titleBox:GetText() == "Black Temple" and P.timeBox:GetText() == "19:45", P.titleBox:GetText() .. " " .. P.timeBox:GetText())
assert(P.descBox.box:GetText() == "Bitte Feuerresi mitbringen Infos:")
assert(P.typePick:GetValue() == 0 and P.texPick:GetValue() == 2, "raid and the instance")
assert(P.kind:GetValue() == "signup")
-- an event at the same time stands already: said, not refused
assert(has(P.formHint:GetText(), "steht schon") and has(P.formHint:GetText(), "Schon da"), P.formHint:GetText())
assert(P.formAdd:IsEnabled())
-- nothing was made by the paste; "Anlegen" makes it with the player's click
assert(#cal.made == 0, "the paste makes nothing")
STUB.inClick = true
P.formAdd:Click()
STUB.inClick = false
assert(#cal.made == 1)
local m = cal.made[1]
assert(m.inClick and m.title == "Black Temple" and m.hour == 19 and m.minute == 45 and m.eventType == 0 and m.textureIndex == 2, "the client's calls")
assert(m.year == sd.year and m.month == sd.month and m.monthDay == sd.day, "on the event's day")
assert(m.calendarType == "GUILD_EVENT" and m.description == "Bitte Feuerresi mitbringen Infos:")
STUB.tick(2)

-- an event before the night's start stands under the night before: the same-time hint finds it
local early = os.time({ year = now.year, month = now.month, day = now.day + 8, hour = 1, min = 30 })
cal.setMonthEvents({ { title = "Nachtraid", at = early, eventType = 0, id = 72, calendarType = "GUILD_EVENT" } })
STUB.fire("CALENDAR_UPDATE_EVENT_LIST"); STUB.tick(6)
NS.ShowCalendar(NS.NightOf(epochIn(2)))
STUB.tick(5)
P.create:Click()
P.formBot:Click()
P.botBox.box:SetText(json(early, "Gildentreffen"))
P.botTake:Click()
STUB.tick(5)
NS.Refresh()
assert(P.form:IsShown() and P.timeBox:GetText() == "01:30", P.timeBox:GetText())
assert(has(P.formHint:GetText(), "Nachtraid"), "the early event of that calendar day: " .. tostring(P.formHint:GetText()))
P.formCancel:Click()

-- "Zurück" leaves the paste field for the form
NS.ShowCalendar(NS.NightOf(epochIn(2)))
STUB.tick(1)
P.create:Click()
P.formBot:Click()
P.botBack:Click()
assert(P.form:IsShown() and not P.botBox:IsShown())
P.formCancel:Click()

-- the lineup: the same JSON gives the sign-ups with role, class and state, on the event's night
local res = assert(NS.ParseLineup(json(start)))
local by = {}
for _, e in ipairs(res.list) do by[e.n] = e end
assert(res.bot and res.date == NS.NightOf(start) and res.title == "Black Temple", tostring(res.date))
assert(by.Xorgok and by.Xorgok.r == "T", "the tank")
assert(by.Thymae and by.Thymae.r == "R" and by.Thymae.c == "DRUID", "role and class")
assert(by.Belugia and by.Belugia.r == "H" and by.Belugia.c == "PRIEST", "a numbered spec")
assert(by.Fervorstrike and by.Fervorstrike.a, "absent")
assert(by.Essa and by.Essa.m, "tentative")
assert(by.Kinnell and by.Kinnell.b and by.Kinnell.c == "HUNTER", "the waiting list is the bench")
assert(#res.list == 6 and res.skipped == 1, "a name of digits is no name: " .. #res.list .. "/" .. res.skipped)
local key, line = NS.SetLineupText(json(start))
assert(key == NS.NightOf(start), tostring(key) .. " " .. tostring(line))
local n = 0
for _ in ipairs(NS.LineupNight(key).list) do n = n + 1 end
assert(n == 6, "the night's list: " .. n)
-- a name that is a role, class or heading word, or has three words, is still a name
local odd = assert(NS.ParseLineup(('{"startTime":%d,"title":"x","signUps":[{"name":"Holy","className":"Priest","roleName":"Healers"},'
    .. '{"name":"Hunt","className":"Hunter","roleName":"Ranged"},{"name":"Info","className":"Mage"},'
    .. '{"name":"Anna vom Berg","className":"Warrior","roleName":"Melee"},{"name":"|cffff0000Rot|r","className":"Rogue"},'
    .. '{"name":{"x":1}},7,{"name":"Vulo Pala","className":"Paladin","roleName":"Tanks"}]}'):format(start)))
local ob = {}
for _, e in ipairs(odd.list) do ob[e.n] = e end
assert(ob.Holy and ob.Holy.r == "H" and ob.Holy.c == "PRIEST", "a name that is a spec word")
assert(ob.Hunt and ob.Hunt.c == "HUNTER" and ob.Info and ob.Info.c == "MAGE", "a class word and a heading word")
assert(ob["Anna vom"] and ob["Anna vom"].r == "M", "three words: the first two")
assert(ob["Vulo Pala"] and ob["Vulo Pala"].r == "T", "a surname that is a class word")
assert(odd.skipped == 2, "a table and a number are no sign-ups: " .. odd.skipped)
for _, e in ipairs(odd.list) do assert(not e.n:find("|", 1, true), "no codes in a name") end
-- a real event of the bot (api/v4, template "wowforever", 2026-11-29; names and ids made up, the fields as the
-- bot sent them): its "classes" are the roles, the class comes from a spec of one class only
local REAL = [==[{"date":"10-12-2026","time":"20:00","title":"Hyjal Summit (20)","displayTitle":"Hyjal Summit (20)","description":"","templateId":"wowforever","startTime":1796929200,"endTime":1796929200,"closingTime":1796929200,"id":"1000000000000000001","serverId":"1","channelId":"2","leaderId":"3","leaderName":"Raidleiter","channelName":"thursday-hyjal-summit-20","classes":[{"name":"Tank","type":"primary","limit":999,"specs":[{"name":"Protection","roleName":"Tanks"},{"name":"Protection1","roleName":"Tanks"},{"name":"Guardian","roleName":"Tanks"}]},{"name":"Melee","type":"primary","limit":999,"specs":[{"name":"Arms","roleName":"Dps"},{"name":"Fury","roleName":"Dps"},{"name":"Retribution","roleName":"Dps"},{"name":"Feral","roleName":"Dps"},{"name":"Assassination","roleName":"Dps"},{"name":"Combat","roleName":"Dps"},{"name":"Subtlety","roleName":"Dps"},{"name":"Survival","roleName":"Dps"},{"name":"Enhancement","roleName":"Dps"}]},{"name":"Ranged","type":"primary","limit":999,"specs":[{"name":"Arcane","roleName":"Dps"},{"name":"Fire","roleName":"Dps"},{"name":"Frost","roleName":"Dps"},{"name":"Affliction","roleName":"Dps"},{"name":"Demonology","roleName":"Dps"},{"name":"Destruction","roleName":"Dps"},{"name":"Beastmastery","roleName":"Dps"},{"name":"Marksmanship","roleName":"Dps"},{"name":"Balance","roleName":"Dps"},{"name":"Shadow","roleName":"Dps"},{"name":"Smite","roleName":"Dps"},{"name":"Elemental","roleName":"Dps"}]},{"name":"Healer","type":"primary","limit":999,"specs":[{"name":"Discipline","roleName":"Healers"},{"name":"Holy","roleName":"Healers"},{"name":"Holy1","roleName":"Healers"},{"name":"Restoration","roleName":"Healers"},{"name":"Restoration1","roleName":"Healers"}]},{"name":"Late","type":"default","limit":999,"specs":[]},{"name":"Bench","type":"default","limit":999,"specs":[]},{"name":"Tentative","type":"default","limit":999,"specs":[]},{"name":"Absence","type":"default","limit":999,"specs":[]}],"roles":[{"name":"Dps","cName":"Dps","limit":999}],"signUps":[{"name":"Brann","className":"Tank","specName":"Protection","roleName":"Tanks","status":"primary","cClassName":"Tank","cSpecName":"Protection","cRoleName":"Tanks","position":4,"entryTime":1795973310,"id":1,"userId":"100"},{"name":"Ilsa","className":"Tank","specName":"Protection1","roleName":"Tanks","status":"primary","cClassName":"Tank","cSpecName":"Protection1","cRoleName":"Tanks","position":5,"entryTime":1795973373,"id":2,"userId":"101"},{"name":"Kael/Torvan","className":"Melee","specName":"Combat","roleName":"Dps","status":"primary","cClassName":"Melee","cSpecName":"Combat","cRoleName":"Dps","position":6,"entryTime":1795973388,"id":3,"userId":"102"},{"name":"Vulo","className":"Ranged","specName":"Shadow","roleName":"Dps","status":"primary","cClassName":"Ranged","cSpecName":"Shadow","cRoleName":"Dps","position":3,"entryTime":1795973278,"id":4,"userId":"103"},{"name":"Flori","className":"Ranged","specName":"Balance","roleName":"Dps","status":"primary","cClassName":"Ranged","cSpecName":"Balance","cRoleName":"Dps","position":1,"entryTime":1795973202,"id":5,"userId":"104"},{"name":"Chorf","className":"Melee","specName":"Combat","roleName":"Dps","status":"primary","cClassName":"Melee","cSpecName":"Combat","cRoleName":"Dps","position":2,"entryTime":1795973237,"id":6,"userId":"105"}]}]==]
-- its start moved into the test calendar's 60 days
REAL = REAL:gsub('"startTime":%d+', '"startTime":' .. start)
assert(CB.Looks(REAL) and CB.Read(REAL), "the real event is read")
local realForm = assert(CB.Form(REAL))
assert(realForm.title == "Hyjal Summit (20)" and realForm.at == start and realForm.signups == 6, tostring(realForm.title))
local real = assert(NS.ParseLineup(REAL))
local rb = {}
for _, e in ipairs(real.list) do rb[e.n] = e end
assert(#real.list == 6 and real.skipped == 0 and real.title == "Hyjal Summit (20)", #real.list .. "/" .. real.skipped)
assert(rb.Vulo.r == "R" and rb.Vulo.c == "PRIEST", "Ranged, Shadow: a priest")
assert(rb.Flori.r == "R" and rb.Flori.c == "DRUID", "Ranged, Balance: a druid")
assert(rb.Chorf.r == "M" and rb.Chorf.c == "ROGUE", "Melee, Combat: a rogue")
assert(rb.Kael and rb.Kael.r == "M" and rb.Kael.c == "ROGUE", "main/alt: the first name")
assert(rb.Brann.r == "T" and rb.Brann.c == nil and rb.Ilsa.r == "T" and rb.Ilsa.c == nil, "Protection: two classes, the role only")

-- the same event copied from Firefox's tree view of the JSON (its default view, seen 2026-11-29): one row
-- per field, key, tab, value (strings in quotes), objects and lists as their key alone, list items as 0, 1 ...
local function treeCopy(t, out)
    local keys = {}
    for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do
        local v, label = t[k], type(k) == "number" and tostring(k - 1) or k
        if type(v) == "table" then out[#out + 1] = label .. "\t"; treeCopy(v, out)
        elseif type(v) == "string" then out[#out + 1] = label .. '\t"' .. v .. '"'
        else out[#out + 1] = label .. "\t" .. tostring(v) end
    end
    return out
end
local TREE = "JSON\tRohdaten\tKopfzeilen\nSpeichern\tKopieren\n" .. table.concat(treeCopy(C_EncodingUtil.DeserializeJSON(REAL), {}), "\n")
assert(CB.Looks(TREE) and CB.Read(TREE), "the tree copy is read")
local treeForm = assert(CB.Form(TREE))
assert(treeForm.title == "Hyjal Summit (20)" and treeForm.at == start and treeForm.signups == 6, tostring(treeForm.signups))
local tree = assert(NS.ParseLineup(TREE))
local tb = {}
for _, e in ipairs(tree.list) do tb[e.n] = e end
assert(#tree.list == 6 and tree.skipped == 0, "the template's classes and specs are no sign-ups: " .. #tree.list)
assert(tb.Vulo.c == "PRIEST" and tb.Flori.c == "DRUID" and tb.Chorf.c == "ROGUE" and tb.Kael.r == "M" and tb.Brann.r == "T")
-- a line a browser copies before the JSON stays out
assert(NS.ParseLineup("Pretty-print\n" .. REAL .. "\n"), "a line before the object")
assert(not CB.Looks("signUps\nclassName\tTank"), "no start, no event")

-- the bot's raid plan of an event (F-282, D-213; api/raidplan/<ID>, seen 2026-12-10 on the guild's Hyjal
-- Summit (20): the fields, types and order as the bot sent them, names and ids made up): four groups and two
-- called "Bench", five slots each, roles as "classes", the class only through the spec
local PLAN = [==[{"slots":[{"specName":"Protection1","color":"#F48CBA","slotNumber":1,"name":"Illmar","className":"Tank","specEmoteId":"9101","isConfirmed":"unconfirmed","id":"101","classEmoteId":"8101","groupNumber":1,"userId":"101"},{"specName":"Guardian","color":"#F48CBA","slotNumber":2,"name":"Wenna","className":"Tank","specEmoteId":"9102","isConfirmed":"unconfirmed","id":"102","classEmoteId":"8102","groupNumber":1,"userId":"102"},{"specName":"Combat","color":"#F48CBA","slotNumber":3,"name":"Chorvo","className":"Melee","specEmoteId":"9103","isConfirmed":"unconfirmed","id":"103","classEmoteId":"8103","groupNumber":1,"userId":"103"},{"specName":"Retribution","color":"#F48CBA","slotNumber":4,"name":"Dj Purgo - er/ihm","className":"Melee","specEmoteId":"9104","isConfirmed":"unconfirmed","id":"104","classEmoteId":"8104","groupNumber":1,"userId":"104"},{"specName":"Enhancement","color":"#F48CBA","slotNumber":5,"name":"Funta","className":"Melee","specEmoteId":"9105","isConfirmed":"unconfirmed","id":"105","classEmoteId":"8105","groupNumber":1,"userId":"105"},{"specName":"Combat","color":"#F48CBA","slotNumber":1,"name":"Valor/Corrax","className":"Melee","specEmoteId":"9106","isConfirmed":"unconfirmed","id":"106","classEmoteId":"8106","groupNumber":2,"userId":"106"},{"specName":"Beastmastery","color":"#F48CBA","slotNumber":2,"name":"Ziepa","className":"Ranged","specEmoteId":"9107","isConfirmed":"unconfirmed","id":"107","classEmoteId":"8107","groupNumber":2,"userId":"107"},{"specName":"Fury","color":"#F48CBA","slotNumber":3,"name":"Dabo","className":"Melee","specEmoteId":"9108","isConfirmed":"unconfirmed","id":"108","classEmoteId":"8108","groupNumber":2,"userId":"108"},{"specName":"Restoration1","color":"#F48CBA","slotNumber":4,"name":"Zica","className":"Healer","specEmoteId":"9109","isConfirmed":"unconfirmed","id":"109","classEmoteId":"8109","groupNumber":2,"userId":"109"},{"specName":"Restoration","color":"#F48CBA","slotNumber":5,"name":"Detlo","className":"Healer","specEmoteId":"9110","isConfirmed":"unconfirmed","id":"110","classEmoteId":"8110","groupNumber":2,"userId":"110"},{"specName":"Shadow","color":"#F48CBA","slotNumber":1,"name":"Klotar","className":"Ranged","specEmoteId":"9111","isConfirmed":"unconfirmed","id":"111","classEmoteId":"8111","groupNumber":3,"userId":"111"},{"specName":"Affliction","color":"#F48CBA","slotNumber":2,"name":"Fork/Strikerone","className":"Ranged","specEmoteId":"9112","isConfirmed":"unconfirmed","id":"112","classEmoteId":"8112","groupNumber":3,"userId":"112"},{"specName":"Affliction","color":"#F48CBA","slotNumber":3,"name":"anna_mtg","className":"Ranged","specEmoteId":"9113","isConfirmed":"unconfirmed","id":"113","classEmoteId":"8113","groupNumber":3,"userId":"113"},{"specName":"Demonology","color":"#F48CBA","slotNumber":4,"name":"mal.within","className":"Ranged","specEmoteId":"9114","isConfirmed":"unconfirmed","id":"114","classEmoteId":"8114","groupNumber":3,"userId":"114"},{"specName":"Arcane","color":"#F48CBA","slotNumber":5,"name":"Nimra","className":"Ranged","specEmoteId":"9115","isConfirmed":"unconfirmed","id":"115","classEmoteId":"8115","groupNumber":3,"userId":"115"},{"specName":"Shadow","color":"#F48CBA","slotNumber":1,"name":"Vulo","className":"Ranged","specEmoteId":"9116","isConfirmed":"unconfirmed","id":"116","classEmoteId":"8116","groupNumber":4,"userId":"116"},{"specName":"Balance","color":"#F48CBA","slotNumber":2,"name":"Flori","className":"Ranged","specEmoteId":"9117","isConfirmed":"unconfirmed","id":"117","classEmoteId":"8117","groupNumber":4,"userId":"117"},{"specName":"Arcane","color":"#F48CBA","slotNumber":3,"name":"Flora Jugo them/them","className":"Ranged","specEmoteId":"9118","isConfirmed":"unconfirmed","id":"118","classEmoteId":"8118","groupNumber":4,"userId":"118"},{"specName":"Holy","color":"#F48CBA","slotNumber":4,"name":"Priestor","className":"Healer","specEmoteId":"9119","isConfirmed":"unconfirmed","id":"119","classEmoteId":"8119","groupNumber":4,"userId":"119"},{"specName":"Restoration1","color":"#F48CBA","slotNumber":5,"name":"Frakto","className":"Healer","specEmoteId":"9120","isConfirmed":"unconfirmed","id":"120","classEmoteId":"8120","groupNumber":4,"userId":"120"},{"specName":"Fury","color":"#F48CBA","slotNumber":1,"name":"Pento","className":"Melee","specEmoteId":"9121","isConfirmed":"unconfirmed","id":"121","classEmoteId":"8121","groupNumber":5,"userId":"121"},{"specName":"Holy","color":"#F48CBA","slotNumber":2,"name":"Brokk","className":"Healer","specEmoteId":"9122","isConfirmed":"unconfirmed","id":"122","classEmoteId":"8122","groupNumber":5,"userId":"122"},{"specName":"Elemental","color":"#F48CBA","slotNumber":3,"name":"Caxo","className":"Ranged","specEmoteId":"9123","isConfirmed":"unconfirmed","id":"123","classEmoteId":"8123","groupNumber":5,"userId":"123"},{"specName":"Protection","color":"#F48CBA","slotNumber":4,"name":"Shenla","className":"Tank","specEmoteId":"9124","isConfirmed":"unconfirmed","id":"124","classEmoteId":"8124","groupNumber":5,"userId":"124"},{"specName":"Restoration","color":"#F48CBA","slotNumber":5,"name":"Katzo","className":"Healer","specEmoteId":"9125","isConfirmed":"unconfirmed","id":"125","classEmoteId":"8125","groupNumber":5,"userId":"125"},{"specName":"Survival","color":"#F48CBA","slotNumber":1,"name":"Juunko","className":"Melee","specEmoteId":"9126","isConfirmed":"unconfirmed","id":"126","classEmoteId":"8126","groupNumber":6,"userId":"126"},{"specName":"Beastmastery","color":"#F48CBA","slotNumber":2,"name":"Traxo","className":"Ranged","specEmoteId":"9127","isConfirmed":"unconfirmed","id":"127","classEmoteId":"8127","groupNumber":6,"userId":"127"},{"specName":"Frost","color":"#F48CBA","slotNumber":3,"name":"BeatStyleQ","className":"Ranged","specEmoteId":"9128","isConfirmed":"unconfirmed","id":"128","classEmoteId":"8128","groupNumber":6,"userId":"128"},{"specName":"Marksmanship","color":"#F48CBA","slotNumber":4,"name":"Schneido","className":"Ranged","specEmoteId":"9129","isConfirmed":"unconfirmed","id":"129","classEmoteId":"8129","groupNumber":6,"userId":"129"},{"specName":"Restoration","color":"#F48CBA","slotNumber":5,"name":"Buxxo","className":"Healer","specEmoteId":"9130","isConfirmed":"unconfirmed","id":"130","classEmoteId":"8130","groupNumber":6,"userId":"130"}],"groupCount":6,"showRoles":true,"slotCount":5,"editPermissions":"managers","classes":[{"specs":[{"color":"#3FC7EB","name":"Arcane","roleEmoteId":"1001","emoteId":"1002"},{"color":"#3FC7EB","name":"Fire","roleEmoteId":"1003","emoteId":"1004"}],"name":"Ranged","emoteId":"1005"},{"specs":[{"color":"#C69B6D","name":"Protection1","roleEmoteId":"1006","emoteId":"1007"}],"name":"Tank","emoteId":"1008"}],"groups":[{"name":"Group 1","position":1},{"name":"Group 2","position":2},{"name":"Group 3","position":3},{"name":"Group 4","position":4},{"name":"Bench","position":5},{"name":"Bench","position":6}],"dividers":[],"id":"1000000000000000002","title":"Composition Tool","showClasses":false}]==]
assert(CB.LooksPlan(PLAN) and not CB.Looks(PLAN), "a plan, not an event")
assert(not CB.LooksPlan(REAL), "an event is no plan")
local pr = assert(NS.ParseLineup(PLAN))
assert(pr.plan and #pr.list == 30 and pr.skipped == 0 and pr.date == nil and pr.title == nil, #pr.list .. "/" .. pr.skipped)
local pb = {}
for _, e in ipairs(pr.list) do pb[e.n] = e end
assert(pb.Illmar.pg == 1 and pb.Illmar.r == "T" and pb.Illmar.c == nil, "group 1, a tank, Protection: the role only")
assert(pb.Chorvo.pg == 1 and pb.Chorvo.r == "M" and pb.Chorvo.c == "ROGUE", "Melee, Combat: a rogue in group 1")
assert(pb.Valor and pb.Valor.pg == 2 and pb.Valor.c == "ROGUE", "main/alt: the first name, in group 2")
assert(pb.Zica.pg == 2 and pb.Zica.r == "H", "a healer")
assert(pb.Vulo.pg == 4 and pb.Vulo.r == "R" and pb.Vulo.c == "PRIEST", "Ranged, Shadow: a priest in group 4")
assert(pb.Flori.pg == 4 and pb.Flori.c == "DRUID", "Balance: a druid")
assert(pb.Pento.b and not pb.Pento.pg and pb.Pento.c == "WARRIOR", "a group called Bench: the bench")
assert(pb.Buxxo.b and pb.Buxxo.r == "H", "the second Bench group too")
assert(pb["mal within"] and pb["mal within"].pg == 3 and pb["anna mtg"] and pb["anna mtg"].pg == 3, "Discord names with . and _")
assert(pb["Dj Purgo"] and pb["Dj Purgo"].pg == 1 and pb["Flora Jugo"] and pb["Flora Jugo"].pg == 4, "pronouns after a name drop")
local placed, benched = 0, 0
for _, e in ipairs(pr.list) do
    assert(not e.n:find("[/|]"), "no slash or code in a name: " .. e.n)
    if e.pg then placed = placed + 1 end
    if e.b then benched = benched + 1 end
end
assert(placed == 20 and benched == 10, placed .. " placed, " .. benched .. " benched")
-- the slot order is the plan's, whatever order the list has
local shuffled = PLAN:gsub('"slotNumber":1,"name":"Illmar"', '"slotNumber":5,"name":"Illmar"')
local sh = assert(NS.ParseLineup(shuffled))
assert(sh.list[1].n == "Wenna" and sh.list[4].n == "Illmar" and sh.list[5].n == "Funta", sh.list[4].n)
-- into the night shown: each in his group, the bench on the bench
local planNight = NS.NightOf(epochIn(3))
local pk = assert(NS.SetLineupText(PLAN, planNight))
assert(pk == planNight, tostring(pk))
local inGroup, onBench = {}, 0
for _, e in ipairs(NS.LineupNight(pk).list) do
    if e.g then inGroup[e.g] = (inGroup[e.g] or 0) + 1 end
    if e.b then onBench = onBench + 1 end
    if e.n == "Vulo" then assert(e.g == 4, "Vulo in group 4: " .. tostring(e.g)) end
    if e.n == "Pento" then assert(e.b and not e.g, "Pento on the bench") end
end
assert(inGroup[1] == 5 and inGroup[2] == 5 and inGroup[3] == 5 and inGroup[4] == 5 and not inGroup[5] and onBench == 10,
    "groups 1-4 full, ten on the bench")
-- the plan copied from Firefox's tree view
local PTREE = "JSON\tRohdaten\tKopfzeilen\nSpeichern\tKopieren\n" .. table.concat(treeCopy(C_EncodingUtil.DeserializeJSON(PLAN), {}), "\n")
assert(CB.LooksPlan(PTREE) and not CB.Looks(PTREE), "the tree copy is a plan")
local pt = assert(NS.ParseLineup(PTREE))
local ptb = {}
for _, e in ipairs(pt.list) do ptb[e.n] = e end
assert(#pt.list == 30 and pt.skipped == 0, "the plan's groups and the classes' specs are no slots: " .. #pt.list)
assert(ptb.Vulo.pg == 4 and ptb.Vulo.c == "PRIEST" and ptb.Pento.b and ptb.Illmar.pg == 1 and ptb.Illmar.r == "T")
-- a plan without slots, a slot without a name, a group past eight
assert(select(2, NS.ParseLineup(PLAN:gsub('"slots":%b[]', '"slots":[]'))) ~= nil, "no slots: a reason")
local odd9 = assert(NS.ParseLineup('{"slots":[{"name":"Nine","className":"Melee","specName":"Arms","groupNumber":9,"slotNumber":1,"userId":"1"},'
    .. '{"name":"","groupNumber":1,"slotNumber":2,"userId":"2"},7],"groups":[]}'))
assert(#odd9.list == 1 and not odd9.list[1].pg and not odd9.list[1].b and odd9.skipped == 2, "group 9 unplaced, two skipped")

-- an event without sign-ups, and a broken paste
assert(select(2, NS.ParseLineup(json(start):gsub('"signUps":%b[]', '"signUps":[]'))) ~= nil)
assert(NS.ParseLineup('{"startTime":"x","signUps":[]}') == nil)

-- a client without the JSON reader: no link, the reason
local real = C_EncodingUtil.DeserializeJSON
C_EncodingUtil.DeserializeJSON = nil
assert(not CB.Available() and select(2, CB.Read(json(start))) == "api")
NS.ShowCalendar(NS.NightOf(epochIn(2)))
STUB.tick(1)
P.create:Click()
assert(P.form:IsShown() and not P.formBot:IsShown(), "no link without the reader")
P.formCancel:Click()
C_EncodingUtil.DeserializeJSON = real
