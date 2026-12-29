-- Mail to the own characters (F-399, D-306, docs/specs/2026-12-29-charaktere-uebersichtlicher.md): a letter this character sends or returns to
-- another own one stands in that one's mail at once (C.AddMail), not only when it opens its mailbox; then the mailbox's content replaces all.
-- Read by secure hooks right after the client's own SendMail and ReturnInboxItem, while the letter's items still lie in their places; it
-- counts when the client confirms it (MAIL_SEND_SUCCESS, MAIL_SUCCESS for a returned one). Cash on delivery is not owned. Nothing is sent or changed.
local ADDON, ns = ...
ns.Load(function()
local C = ns.Chars

local LIFE = 30 * 86400        -- a letter's days
local SEND_SLOTS, TAKE_SLOTS = 12, 16

local function plain(fn, ...)
    if type(fn) ~= "function" then return nil end
    local r = { pcall(fn, ...) }
    if not r[1] then return nil end
    for i = 2, 14 do r[i] = ns.Plain(r[i]) end
    return unpack(r, 2, 14)
end

-- The own character a letter goes to, as typed ("Vorname Nachname", also with "-Realm"); nil for anybody else. Without a realm only one of this realm.
local function ownCharacter(to)
    to = ns.FullName(ns.Plain(to))
    if not to then return nil end
    local name, realm = to:match("^([^%-]+)%-(.+)$")
    name = name or to
    realm = (realm or C.MyRealm() or ""):gsub("%s", ""):lower()
    local near
    for _, r in ipairs(C.All(true)) do
        if not r.me and not r.account and (not r.realm or realm == "" or r.realm:gsub("%s", ""):lower() == realm) then
            if r.name:lower() == name:lower() then return r.name end
            -- lower() knows no umlauts
            if ns.SearchIndex.Norm(r.name) == ns.SearchIndex.Norm(name) then near = r.name end
        end
    end
    return near
end

local function letter(money, items)
    money = math.max(0, math.floor(tonumber(money) or 0))
    if money == 0 and #items == 0 then return nil end
    return { math.floor(time()) + LIFE, money, C.PackItems(items) }
end

local pending, back   -- the letter on its way and the one being returned: { name, letter }
local function sent(to)
    pending = nil
    local name = ownCharacter(to)
    if not name or (tonumber(plain(_G.GetSendMailCOD)) or 0) > 0 then return end
    local items = {}
    for i = 1, tonumber(_G.ATTACHMENTS_MAX_SEND) or SEND_SLOTS do
        local _, item, _, count = plain(_G.GetSendMailItem, i)
        item, count = tonumber(item), tonumber(count)
        if item and item > 0 then items[#items + 1] = { item, math.max(1, count or 1) } end
    end
    local l = letter(plain(_G.GetSendMailMoney), items)
    if l then pending = { name, l } end
end

local function returned(index)
    back = nil
    local _, _, sender, _, money = plain(_G.GetInboxHeaderInfo, index)
    local name = ownCharacter(sender)
    if not name then return end
    local items = {}
    for a = 1, tonumber(_G.ATTACHMENTS_MAX_RECEIVE) or TAKE_SLOTS do
        local _, item, _, count, _, _, currency = plain(_G.GetInboxItem, index, a)
        item, count = tonumber(item), tonumber(count)
        if item and item > 0 and not currency then items[#items + 1] = { item, math.max(1, count or 1) } end
    end
    local l = letter(money, items)
    if l then back = { name, l } end
end

if type(_G.hooksecurefunc) == "function" then
    if type(_G.SendMail) == "function" then hooksecurefunc("SendMail", function(to) sent(to) end) end
    if type(_G.ReturnInboxItem) == "function" then hooksecurefunc("ReturnInboxItem", function(index) returned(index) end) end
end
ns.OnEvent("MAIL_SEND_SUCCESS", function()
    local p = pending
    pending = nil
    if p then C.AddMail(p[1], p[2]) end
end)
ns.OnEvent("MAIL_SUCCESS", function()
    local p = back
    back = nil
    if p then C.AddMail(p[1], p[2]) end
end)
ns.OnEvent("MAIL_FAILED", function() pending, back = nil, nil end)
end)
