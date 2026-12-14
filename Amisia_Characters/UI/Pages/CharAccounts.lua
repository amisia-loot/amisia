-- Accounts (tab Charaktere, key "characcounts", F-305, D-229): the player's other accounts whose characters stand in the
-- lists too. One row per account (name, characters, gold, how it is kept up to date, since when) and, above them, the
-- requests for a pairing; a click opens the menu of either. The head: pair an account, copy
-- and paste a code. The window AmisiaCharLinkFrame serves all four (a code to copy, one to paste, the name to pair with,
-- a new name). The store is Gear/CharLinks.lua, the exchange Gear/CharSync.lua.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local C, K, Y = ns.Chars, ns.CharLinks, ns.CharSync
local S = T.CHARS
local GREY, RED, GREEN, ORANGE = T.GREY, T.RED, T.GREEN, T.ORANGE

local page
local note = nil   -- the last action's line

local function say(text)
    note = text
    ns.Refresh()
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local F
local ownMark = false   -- the pasted code bears this account's own mark
local last   -- the pasted text the preview was made from

local function stamp(at) return C.SeenText(at) .. ", " .. date("%H:%M", at) end

-- The pasted code read: the preview, and whether it can be taken.
local function preview()
    if not F or F.mode ~= "paste" then return end
    local text = F.area.box:GetText() or ""
    if text == last then return end
    last, F.info, ownMark = text, nil, false
    if text:match("^%s*$") then
        F.note:SetText("")
    else
        local info, why, same = K.Read(text)
        F.info, ownMark = info, same == true
        if info then
            local a = K.Get(info.id)
            local s = info.n == 1 and L["1 Charakter, Stand %s."]:format(stamp(info.t)) or L["%d Charaktere, Stand %s."]:format(info.n, stamp(info.t))
            if not a then
                s = s .. " " .. L["Ein neuer Account."]
            elseif (a.at or 0) > info.t then
                s = s .. " " .. ORANGE .. L["%s ist hier schon neuer: der Code ändert nur, was er besser weiß."]:format(a.label) .. "|r"
            else
                s = s .. " " .. L["Aktualisiert %s."]:format(a.label)
            end
            F.note:SetText(s)
        else
            F.note:SetText(RED .. why .. "|r" .. (same and " " .. L["Kommt er sicher vom anderen, hast du den WTF-Ordner kopiert: gib diesem Account eine neue Kennung."] or ""))
        end
    end
    F.ok:SetText(ownMark and L["Neue Kennung"] or L["Übernehmen"])
    F.ok:SetEnabled(F.info ~= nil or ownMark)
end

local function accept()
    if F.mode == "paste" then
        last = nil
        if ownMark then
            -- a copied folder: another mark for this account, then the code is another account's
            K.NewId()
            return preview()
        end
        preview()
        if not F.info then return end
        local label, n, older = K.Apply(F.info)
        if not label then
            F.note:SetText(RED .. tostring(n) .. "|r")
            return
        end
        F:Hide()
        say((older and n == 0) and L["%s: nichts Neues, hier steht schon ein neuerer Stand."]:format(label)
            or GREEN .. (n == 1 and L["%s: 1 Charakter übernommen."]:format(label) or L["%s: %d Charaktere übernommen."]:format(label, n)) .. "|r")
    elseif F.mode == "pair" then
        local ok, why = Y.Ask(F.line:GetText())
        if not ok then
            F.note:SetText(RED .. tostring(why) .. "|r")
            return
        end
        F:Hide()
        say(nil)
    elseif F.mode == "rename" then
        if not K.Rename(F.id, F.line:GetText()) then
            F.note:SetText(RED .. L["Gib einen Namen ein."] .. "|r")
            return
        end
        F:Hide()
    end
end

local function buildWindow()
    F = W.Window("AmisiaCharLinkFrame", S.LINK_W, S.LINK_H, { title = "Accounts", strata = "FULLSCREEN_DIALOG" })
    F:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
    local pad, inner = T.WINDOW_PAD, S.LINK_W - 2 * T.WINDOW_PAD
    F.text = W.Text(F, T.FONT.text, inner, true)
    F.text:SetPoint("TOPLEFT", pad, S.LINK_TEXT_Y)
    F.text:SetHeight(S.LINK_TEXT_H)
    F.text:SetJustifyV("TOP")
    F.area = W.EditArea(F)
    F.area:SetPoint("TOPLEFT", pad, S.LINK_BOX_Y)
    F.area:SetSize(inner, S.LINK_BOX_H)
    local due = false
    F.area.box:SetScript("OnTextChanged", function(self, user)
        if F.mode == "copy" then
            if user then
                self:SetText(F.code or "")
                self:HighlightText()
            end
            return
        end
        -- a long paste comes letter by letter: read once it stands
        if due then return end
        due = true
        C_Timer.After(0.2, function()
            due = false
            preview()
        end)
    end)
    F.line = W.LineEdit(F, inner)
    F.line:SetPoint("TOPLEFT", pad, S.LINK_BOX_Y)
    F.line:HookScript("OnEnterPressed", accept)
    F.note = W.Text(F, T.FONT.text, inner, true)
    F.note:SetPoint("BOTTOMLEFT", pad, S.LINK_NOTE_Y)
    F.note:SetHeight(S.LINK_NOTE_H)
    F.note:SetJustifyV("TOP")
    F.ok = W.Button(F, "", S.LINK_BUTTON_W, accept)
    F.close = W.Link(F, L["Abbrechen"], function() F:Hide() end)
end

-- Opens the window in mode "copy", "paste", "pair" or "rename" (of the account id).
local function open(mode, id)
    if not F then buildWindow() end
    if F:IsShown() then F:Hide() end
    F.mode, F.id, F.info, last, ownMark = mode, id, nil, nil, false
    local code = mode == "copy" or mode == "paste"
    F:SetHeight(code and S.LINK_H or S.LINK_LINE_H)
    F.area:SetShown(code)
    F.line:SetShown(not code)
    F.note:SetText("")
    F.ok:SetShown(mode ~= "copy")
    F.ok:SetEnabled(mode ~= "paste")
    local okText = ""
    if mode == "copy" then
        local text, n = K.Export()
        F:SetTitle(L["Code kopieren"])
        F.code = text or ""
        F.text:SetText(L["Mit Strg+C kopieren, auf deinem anderen Account einloggen und dort unter Charaktere > Accounts \"Code einfügen\". Der Code enthält Gold, Taschen, Bank und Post deiner Charaktere und ist nicht verschlüsselt: gib ihn niemandem."])
        F.area.box:SetText(F.code)
        F.note:SetText(text and (n == 1 and L["1 Charakter. Ausgeblendete sind nicht dabei."] or L["%d Charaktere. Ausgeblendete sind nicht dabei."]:format(n)) or (RED .. tostring(n) .. "|r"))
    elseif mode == "paste" then
        F:SetTitle(L["Code einfügen"])
        F.text:SetText(L["Füge hier mit Strg+V den Code ein, den du auf deinem anderen Account unter Charaktere > Accounts kopiert hast. Ein neuer Code desselben Accounts aktualisiert ihn."])
        F.area.box:SetText("")
        okText = L["Übernehmen"]
    elseif mode == "pair" then
        F:SetTitle(L["Account koppeln"])
        F.text:SetText(L["Welcher Charakter ist auf deinem anderen Account gerade online? Er muss in derselben Gilde sein und Amisia haben. Dort nimmst du die Anfrage unter Charaktere > Accounts an."])
        F.line:SetText("")
        okText = L["Anfragen"]
    else
        F:SetTitle(L["Account umbenennen"])
        F.text:SetText(L["So heißt der Account bei dir; der andere Account erfährt davon nichts."])
        F.line:SetText(K.Label(id) or "")
        okText = L["Übernehmen"]
    end
    F.ok:SetText(okText)
    W.FitChip(F.ok, S.LINK_BUTTON_W)
    F.close:SetText(mode == "copy" and L["Schließen"] or L["Abbrechen"])
    W.FitChip(F.close)
    W.Row(F, mode == "copy" and { F.close } or { F.ok, F.close }, T.LAYOUT.ITEM_GAP, T.WINDOW_PAD, S.LINK_BUTTON_Y, { point = "BOTTOMLEFT" })
    F:Show()
    if F.Raise then F:Raise() end
    if code then F.area.box:SetFocus() else F.line:SetFocus() end
    if mode == "copy" then F.area.box:HighlightText() end
    if mode == "rename" then F.line:HighlightText() end
    return F
end
function ns.ShowCharLink(mode, id) return open(mode, id) end

---------------------------------------------------------------------------
-- The rows
---------------------------------------------------------------------------
-- A request's menu: accepted only after the question, declined only by its own entry (closing the question is no answer).
local function requestMenu(req)
    return { { req.name, head = true },
        { L["Annehmen ..."], function()
            W.Confirm(L["Account koppeln"], L["%s möchte koppeln (Zahl %s). Danach sehen beide Accounts Gold, Taschen, Bank und Post aller Charaktere voneinander. Nimm nur an, wenn das dein eigener Account ist und dort dieselbe Zahl steht."]:format(req.name, req.code),
                L["Koppeln"], function()
                    local ok, why = Y.Accept(req)
                    say(ok and GREEN .. L["Mit %s gekoppelt. Die Charaktere kommen gleich."]:format(req.name) .. "|r" or RED .. tostring(why) .. "|r")
                end)
        end },
        { L["Ablehnen"], function()
            Y.Decline(req)
            say(nil)
        end } }
end
C.RequestMenu = requestMenu

local function menuOf(a)
    local out = { { a.label, head = true }, { L["Umbenennen ..."], function() open("rename", a.id) end } }
    if a.paired then
        out[#out + 1] = { L["Jetzt abgleichen"], function()
            if ns.RequestGuildRoster then ns.RequestGuildRoster() end
            if not Y.Partner(a.id) then
                return say(ORANGE .. L["%s: gerade kein bekannter Charakter online."]:format(a.label) .. "|r")
            end
            say(Y.Step(true) and L["%s: Abgleich läuft."]:format(a.label)
                or ORANGE .. L["Gerade geht es nicht: im Kampf, in einer Instanz oder in den Einstellungen aus."] .. "|r")
        end }
        out[#out + 1] = { L["Kopplung beenden"], function()
            Y.End(a.id)
            say(L["%s ist nicht mehr gekoppelt, der letzte Stand bleibt."]:format(a.label))
        end, tip = L["Die Accounts schicken sich nichts mehr. Was du hier siehst, bleibt auf dem letzten Stand."] }
    end
    out[#out + 1] = { L["Entfernen ..."], function()
        W.Confirm(L["Account entfernen"], L["%s mit seinen Charakteren hier löschen und die Kopplung beenden? Auf dem anderen Account bleibt alles, wie es ist."]:format(a.label),
            L["Entfernen"], function()
                Y.Remove(a.id)
                say(L["%s entfernt."]:format(a.label))
            end)
    end }
    return out
end
C.AccountMenu = menuOf

local function viaText(a)
    if a.paired then
        return Y.Partner(a.id) and (GREEN .. L["automatisch, online"] .. "|r") or L["automatisch"]
    end
    return a.via == "code" and L["per Code"] or (GREY .. L["nicht gekoppelt"] .. "|r")
end

local function buildRow(row)
    W.Cells(row, S.ACC_COLS)
    row.ask = W.Text(row, T.FONT.text, T.PAGE_W - T.SCROLL_ROOM - 2 * S.ACC_COLS[1][2])
    row.ask:SetPoint("LEFT", S.ACC_COLS[1][2], 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnEnter", function(self)
        local x = self.item
        if not x then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if x.req then
            GameTooltip:AddLine(x.req.name, 1, 0.82, 0)
            GameTooltip:AddLine(L["Auf dem anderen Account muss dieselbe Zahl stehen. Klick: annehmen oder ablehnen."], 0.85, 0.85, 0.85, true)
        else
            GameTooltip:AddLine(x.label, 1, 0.82, 0)
            local a, names = K.Get(x.id), {}
            for name, rec in pairs(a and a.list or {}) do names[#names + 1] = { name, rec } end
            table.sort(names, function(p, q)
                if (p[2].level or 0) ~= (q[2].level or 0) then return (p[2].level or 0) > (q[2].level or 0) end
                return p[1] < q[1]
            end)
            for i, n in ipairs(names) do
                if i > 12 then
                    GameTooltip:AddLine(L["und %d weitere"]:format(#names - 12), 0.6, 0.6, 0.6)
                    break
                end
                GameTooltip:AddDoubleLine(ns.ClassColored(n[1], n[2].class), n[2].level and tostring(n[2].level) or "-", 1, 1, 1, 0.85, 0.85, 0.85)
            end
            GameTooltip:AddLine(L["Klick: umbenennen, abgleichen, entfernen"], 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self)
        local x = self.item
        if not x then return end
        GameTooltip:Hide()
        W.Menu(self, x.req and requestMenu(x.req) or menuOf(x))
    end)
end

local function fillRow(row, x)
    row.ask:SetText(x.req and (ORANGE .. L["%s möchte koppeln, Zahl %s. Klick zum Annehmen."]:format(x.req.name, x.req.code) .. "|r") or "")
    row.name:SetText(x.label or "")
    row.n:SetText(x.n and tostring(x.n) or "")
    row.gold:SetText(x.money and C.MoneyText(x.money, true) or "")
    row.via:SetText(x.req and "" or viaText(x))
    row.at:SetText(x.req and "" or x.at and stamp(x.at) or (GREY .. "-|r"))
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local function build(parent)
    local f = W.Page(parent)
    page = f
    f:Bands({ "row", { "line", lines = 2 } })
    f.pair = W.Button(f, L["Account koppeln"], nil, function() open("pair") end)
    W.FitChip(f.pair)
    W.Tooltip(f.pair, L["Account koppeln"], L["Verbindet diesen Account mit einem zweiten, der gerade online und in derselben Gilde ist. Danach gleichen sie sich von selbst ab."])
    f.copy = W.Link(f, L["Code kopieren"], function() open("copy") end)
    W.Tooltip(f.copy, L["Code kopieren"], L["Ein Text mit den Charakteren dieses Accounts, zum Einfügen auf deinem anderen Account. Geht auch, wenn nie beide zugleich online sind."])
    f.paste = W.Link(f, L["Code einfügen"], function() open("paste") end)
    W.Tooltip(f.paste, L["Code einfügen"], L["Liest den Text, den du auf deinem anderen Account kopiert hast."])
    for _, b in ipairs({ f.copy, f.paste }) do W.FitChip(b) end
    f:Place(1, { f.pair }, { f.copy, f.paste })
    f.state = f:Line(2)
    f.heads = f:Columns({ { "name", S.ACC_COLS[1][2], S.ACC_COLS[1][3], "Account" },
        { "n", S.ACC_COLS[2][2], S.ACC_COLS[2][3], L["Charaktere"], justify = "RIGHT" },
        { "gold", S.ACC_COLS[3][2], S.ACC_COLS[3][3], "Gold", justify = "RIGHT" },
        { "via", S.ACC_COLS[4][2], S.ACC_COLS[4][3], L["Abgleich"] },
        { "at", S.ACC_COLS[5][2], S.ACC_COLS[5][3], L["Stand##Accounts"] } })
    f:Footer({ "hint" })
    f.list = f:List(S.ACC_ROWS, S.ACC_H, buildRow, fillRow, { fill = true })
    f.empty = f:Empty()
    return f
end

local function refresh(f)
    local rows = {}
    for _, r in ipairs(Y.Requests()) do rows[#rows + 1] = { req = r } end
    for _, a in ipairs(K.Accounts()) do rows[#rows + 1] = a end
    f.list:SetItems(rows)
    f.heads:SetShown(#rows > 0)
    f.empty:Set(L["Noch kein anderer Account"], L["Spielst du mehrere Accounts? Kopple sie, wenn beide zugleich online sind, oder nimm den Code. Dann stehen alle deine Charaktere in einer Übersicht."])
    f.empty:SetShown(#rows == 0)
    local ask = Y.Asking()
    f.state:SetText(ask and L["Warte auf %s: dort unter Charaktere > Accounts annehmen. Es muss dieselbe Zahl stehen: %s"]:format(ask.name, T.GOLD_TEXT .. ask.code .. "|r")
        or note or "")
    f.hint:SetText(#rows > 0 and L["Klick auf einen Account: umbenennen, abgleichen, entfernen."] or L["Nur deine eigenen Accounts bekommen diese Daten, nie die Gilde."])
end

ns.RegisterPanel{ key = "characcounts", label = "Accounts", sub = L["Die Charaktere deiner anderen Accounts in derselben Übersicht: gekoppelt oder per Code."],
    icon = "Interface\\Icons\\INV_Misc_GroupNeedMore", order = 83, group = "characters", forever = true, create = build, refresh = refresh }

local function shown() return page ~= nil and page:IsVisible() and ns.CurrentPage and ns.CurrentPage() == "characcounts" end
for _, event in ipairs({ "CHAR_LINKS", "CHARS_CHANGED" }) do ns.Listen(event, W.RefreshWhileShown(shown, 1)) end
ns.Listen("PAGE_CHOSEN", function() note = nil end)
end)
