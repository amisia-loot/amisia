-- The page Accounts of the module Charaktere (F-305, D-229, UI/Pages/CharAccounts.lua): the empty state, the window for a
-- code to copy and to paste with its preview, the rows, the menu (rename, remove), a request with its question, and the
-- other account in the overview (second line, tooltip, details, menu, the gold's tooltip).
local S = dofile(ADDON_DIR .. "/../tests/ui_scene.lua")
S.setup()
S.characters()
local C, K, Y = NS.Chars, NS.CharLinks, NS.CharSync
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
local function tooltip(fn)
    local out = {}
    local a, d = GameTooltip.AddLine, GameTooltip.AddDoubleLine
    GameTooltip.AddLine = function(_, s) out[#out + 1] = plain(s) end
    GameTooltip.AddDoubleLine = function(_, x, y) out[#out + 1] = plain(x) .. ": " .. plain(y) end
    fn()
    GameTooltip.AddLine, GameTooltip.AddDoubleLine = a, d
    return table.concat(out, "\n")
end
NS.ShowPage("characcounts")
local f = assert(NS.PageFrame("characcounts"))
assert(f.empty:IsShown() and not f.heads:IsShown() and #f.list.items == 0)

-- the code of this account: marked, typing puts it back
f.copy:Click()
local F = assert(AmisiaCharLinkFrame)
local code = F.area.box:GetText()
assert(F:IsShown() and code:find("^AmisiaChars1;") and not F.ok:IsShown() and not F.line:IsShown())
assert(plain(F.note:GetText()):find("^8 Charaktere%."), F.note:GetText())
F.area.box:SetText("x")
F.area.box:GetScript("OnTextChanged")(F.area.box, true)
assert(F.area.box:GetText() == code)

-- the same characters as another account's: renamed in the code's own words
AmisiaDB.charLinks.id = "12345678"
local keep = AmisiaDB.chars.list
AmisiaDB.chars.list = { ["Vulo Zweitbank"] = { at = math.floor(time()) - 7200, class = "ROGUE", level = 21, money = 1234567, zone = "Orgrimmar", bags = "14047:9", realm = "Immerwacht", faction = "A", xp = 1, xpMax = 10 } }
C.Touch()
local other = K.Export()
AmisiaDB.chars.list = keep
AmisiaDB.charLinks.id = "87654321"
C.Touch()

f.paste:Click()
assert(F.area.box:GetText() == "" and F.ok:IsShown() and not F.ok:IsEnabled())
local function paste(t) F.area.box:SetText(t) F.area.box:GetScript("OnTextChanged")(F.area.box, true) STUB.tick(0.5) end
paste("Quatsch")
assert(plain(F.note:GetText()) == "Das ist kein Charakter-Code von Amisia." and not F.ok:IsEnabled())
paste(other)
assert(F.ok:IsEnabled() and plain(F.note:GetText()):find("Ein neuer Account.", 1, true), F.note:GetText())
F.ok:Click()
assert(not F:IsShown() and #f.list.items == 1 and f.list.items[1].label == "Account 2" and not f.empty:IsShown())
assert(plain(f.state:GetText()):find("^Account 2: %d+ Charakter") , f.state:GetText())
local row = f.list.rows[1]
assert(row.via:GetText() == "per Code" and tooltip(function() row:GetScript("OnEnter")(row) end):find("Vulo Zweitbank: 21", 1, true))

-- the menu: another name, removed after the question
local function entry(list, text) for _, e in ipairs(list) do if e[1] == text then return e end end end
local function menu() return C.AccountMenu(f.list.items[1]) end
assert(not entry(menu(), "Jetzt abgleichen"), "only a paired one")
entry(menu(), "Umbenennen ...")[2]()
assert(F:IsShown() and F.line:IsShown() and F.line:GetText() == "Account 2" and not F.area:IsShown())
F.line:SetText("")
F.ok:Click()
assert(F:IsShown() and plain(F.note:GetText()) == "Gib einen Namen ein.")
F.line:SetText("Horde")
F.ok:Click()
STUB.tick(2)
assert(not F:IsShown() and K.Accounts()[1].label == "Horde")

-- the overview: the account in the second line, the place in the tooltip; details, menu, gold
NS.ShowCharacter()
local v = NS.PageFrame("characters").main
local r
for _, x in ipairs(v.list.rows) do if x.item and x.item.name == "Vulo Zweitbank" then r = x end end
assert(r and plain(r.name:GetText()) == "Vulo Zweitbank" and plain(r.sub:GetText()):find(", Horde$"), r and r.sub:GetText())
local tip = tooltip(function() r:GetScript("OnEnter")(r) end)
assert(tip:find("Account: Horde", 1, true) and tip:find("Ort: Orgrimmar", 1, true), tip)
assert(entry(C.Menu(r.item), "Accounts ...") and not entry(C.Menu(r.item), "Vergessen ...") and entry(C.Menu(r.item), "Ausblenden"))
assert(tooltip(function() v.money:GetScript("OnEnter")(v.money) end):find("davon Horde: 123 45 67", 1, true))
NS.ShowCharacter("Vulo Zweitbank")
local d = NS.PageFrame("characters").detail
local acc, last
for _, l in ipairs(d.info.tiles) do
    if l:IsShown() and l.label:GetText() == "Account" then acc = l.value:GetText() end
    if l:IsShown() and l.label:GetText() == "Zuletzt gesehen" then last = l.value:GetText() end
end
assert(acc == "Horde" and last, "every fact has its tile")
entry(C.Menu(r.item), "Accounts ...")[2]()
assert(NS.CurrentPage() == "characcounts")

-- a request: the row, the question, declined with the second button
STUB.guild = { { name = STUB.player, rank = 2, online = true }, { name = "Vulo Boje", rank = 3, online = true } }
STUB.fire("GUILD_ROSTER_UPDATE")
STUB.tick(15)
local function ask(token) STUB.fire("CHAT_MSG_ADDON", "Amisia", "1JA\t" .. token .. "\t11112222", "WHISPER", "Vulo Boje") STUB.tick(2) end
ask("0badcafe")
assert(#Y.Requests() == 1 and f.list.items[1].req, "the request stands first")
assert(plain(f.list.rows[1].ask:GetText()):find("Vulo Boje möchte koppeln, Zahl " .. Y.Requests()[1].code, 1, true))
f.list.rows[1]:Click()
local function req(text) return entry(C.RequestMenu(Y.Requests()[1]), text)[2] end
req("Annehmen ...")()
local Q = AmisiaConfirmFrame
assert(Q:IsShown() and Q.text:GetText():find("Gold, Taschen, Bank und Post", 1, true))
-- asked twice, closed: no answer yet, the request stays
req("Annehmen ...")()
Q.cancel:Click()
assert(#Y.Requests() == 1 and #K.Accounts() == 1, "closing the question declines nothing")
req("Ablehnen")()
assert(#Y.Requests() == 0 and #K.Accounts() == 1)
STUB.tick(40)
ask("0badcaff")
req("Annehmen ...")()
Q.ok:Click()
assert(#K.Accounts() == 2 and entry(C.AccountMenu(K.Accounts()[1].paired and K.Accounts()[1] or K.Accounts()[2]), "Kopplung beenden"))

-- pairing asks for a name and says what is wrong with it
f.pair:Click()
F.line:SetText("Niemand Hier")
F.ok:Click()
assert(F:IsShown() and plain(F.note:GetText()):find("nicht in deiner Gilde", 1, true))
F.line:SetText("Vulo Boje")
F.ok:Click()
assert(not F:IsShown() and Y.Asking() and plain(f.state:GetText()):find("Warte auf Vulo Boje", 1, true) and f.state:GetText():find(Y.Asking().code, 1, true))

STUB.tick(305)
assert(not plain(f.state:GetText()):find("Warte auf", 1, true), "the waiting line goes when the request is over")

-- a code with this account's own mark (a copied folder): a new mark, then it can be taken
local mark = K.Id()
NS.ShowCharLink("copy")
local same = F.area.box:GetText()
NS.ShowCharLink("paste")
paste(same)
assert(F.ok:IsEnabled() and F.ok:GetText() == "Neue Kennung" and plain(F.note:GetText()):find("von diesem Account", 1, true))
F.ok:Click()
assert(F:IsShown() and K.Id() ~= mark and F.ok:GetText() == "Übernehmen" and F.ok:IsEnabled() and plain(F.note:GetText()):find("Ein neuer Account", 1, true))
for _, a in ipairs(K.Accounts()) do assert(not a.paired, "the copied keys are gone") end
F:Hide()

-- removed after the question, its characters with it
for _, a in ipairs(K.Accounts()) do
    if a.label == "Horde" then entry(C.AccountMenu(a), "Entfernen ...")[2]() end
end
assert(Q:IsShown() and C.Find("Vulo Zweitbank"))
Q.ok:Click()
assert(C.Find("Vulo Zweitbank") == nil)
assert(NS.SettingsSectionsOf("characcounts")[1].key == "chars")
print("chars accounts page ok")
