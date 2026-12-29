--[[locale enUS]]
-- The module Charaktere on an English client (F-292, F-293): every page, the tooltip's lines, the login line, the menu
-- and the settings without a missing text, the numbers in the English form.
local S = dofile(ADDON_DIR .. "/../tests/ui_scene.lua")
S.setup()
S.characters()
local C = NS.Chars
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
NS.ShowCharacter()
local v = NS.PageFrame("characters").main
assert(plain(v.money:GetText()) == "2,626", plain(v.money:GetText()))
for _, k in ipairs({ "bags", "profs", "place", "main" }) do v.tabs.buttons[k]:Click() end
assert(v.heads.main.cells.rest.label:GetText() == "Rested" and plain(v.list.rows[3].views.main.rest:GetText()):find("about ", 1, true))
for _, name in ipairs({ "Vulo Vultrox", "Vulo Lager", "Vulo Klinge", "Vuloo" }) do
    NS.ShowCharacter(name)
    C.Menu(C.Find(name))
    for _, b in pairs(NS.PageFrame("characters").detail.tabs.buttons) do b:Click() end
end
for _, r in ipairs(v.list.rows) do if r.item then r:GetScript("OnEnter")(r) end end
assert(C.MailLine():find("Mail expires soon: Vulo Lager (2 letters, the first in ", 1, true), C.MailLine())
NS.ShowCharItems("", "Vulo Lager")
local p = NS.PageFrame("charitems")
for _, b in pairs(p.places) do b:Click() end
p.places.worn:Click()
assert(p.tabs.name:GetText() == "Worn")
NS.ShowCharItems("nothing like it")
for _, k in ipairs({ "coins", "rep" }) do
    NS.ShowPage("charrep")
    NS.PageFrame("charrep").tabs.buttons[k]:Click()
    for _, r in ipairs(NS.PageFrame("charrep").list.rows) do if r.item then r.cells[1]:GetScript("OnEnter")(r.cells[1]) end end
end
NS.ShowPage("charlocks")
local q = NS.PageFrame("charlocks")
local free
for _, r in ipairs(q.locks.rows) do
    if r.item then
        free = free or plain(r.cells[1].top:GetText()) == "free"
        r.cells[1]:GetScript("OnEnter")(r.cells[1])
    end
end
assert(free, "free")
-- the page Accounts (F-305): its rows, menus and every mode of its window
S.accounts()
NS.ShowPage("characcounts")
local ap = NS.PageFrame("characcounts")
assert(#ap.list.items == 2 and ap.list.rows[1].via:GetText() == "automatic")
for i = 1, 2 do
    ap.list.rows[i]:GetScript("OnEnter")(ap.list.rows[i])
    C.AccountMenu(ap.list.items[i])
end
for _, mode in ipairs({ "copy", "paste", "pair" }) do NS.ShowCharLink(mode) end
NS.ShowCharLink("rename", ap.list.items[1].id)
for _, t in ipairs({ "", "x", "AmisiaChars2;x", "AmisiaChars1;x" }) do NS.CharLinks.Read(t) end
for _, n in ipairs({ "", "Nobody Here" }) do NS.CharSync.Ask(n) end
NS.ShowCharacter("Vulo Zweitbank")
C.Menu(C.Find("Vulo Zweitbank"))
NS.ShowSettingsSection("chars")
NS.Dispatch("characters rune")
assert(NS.CurrentPage() == "charitems")
local missing = {}
for k in pairs(NS.MissingTranslations()) do missing[#missing + 1] = k end
assert(#missing == 0, "missing translation: " .. table.concat(missing, " | "))
print("chars page en ok")
