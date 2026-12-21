-- "[Einladen]" behind "<Name> ist jetzt online." (F-197, D-127; invites.onlineLink): a CHAT_MSG_SYSTEM filter finds
-- ERR_FRIEND_ONLINE_SS and adds an addon link "|Haddon:Amisia:inv:<name>|h"; a click invites (C_PartyInfo.InviteUnit). No
-- link for oneself, someone in the group, or when this client may not invite; a secret line (chat lockdown) stays
-- untouched. Name in class colour (invites.onlineClass); online/offline text in Amisia's language (D-128). Sends and saves nothing.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local OI = {}
ns.OnlineInvite = OI

local PREFIX = "addon:Amisia:inv:"
local COLOUR = "|cff4fb8ff"

local function enabled() return ns.Get("invites.onlineLink") and true or false end

local function toPattern(fmt)
    if type(fmt) ~= "string" or fmt == "" then return nil end
    local p = fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    p = p:gsub("%%%%%d%%%$s", "(.-)")
    p = p:gsub("%%%%s", "(.-)")
    return "^" .. p .. "$"
end

local linePattern, lineFrom
local function pattern()
    local fmt = _G.ERR_FRIEND_ONLINE_SS
    if lineFrom ~= fmt then linePattern, lineFrom = toPattern(fmt), fmt end
    return linePattern
end
local offPattern, offFrom
local function offlinePattern()
    local fmt = _G.ERR_FRIEND_OFFLINE_S
    if offFrom ~= fmt then offPattern, offFrom = toPattern(fmt), fmt end
    return offPattern
end

-- The client's online/offline lines rebuilt in Amisia's language when ui.language differs (D-128), with the client's
-- player link; unchanged otherwise.
function OI.InLanguage(text)
    if ns.LANG == ns.CLIENT_LANG or type(text) ~= "string" then return text end
    local p = pattern()
    local linked, shown
    if p then linked, shown = text:match(p) end
    if linked then
        return L["%s ist jetzt online."]:format(("|Hplayer:%s|h[%s]|h"):format(linked, shown or linked))
    end
    local op = offlinePattern()
    local name = op and text:match(op)
    if name then return L["%s ist jetzt offline."]:format(name) end
    return text
end

function OI.NameOf(text)
    text = ns.Plain(text)
    local p = type(text) == "string" and pattern()
    if not p then return nil end
    local linked, shown = text:match(p)
    local name = linked or shown
    if type(name) ~= "string" then return nil end
    name = name:match("^([^:|%[%]]+)")
    if not name or name == "" then return nil end
    return name
end

function OI.CanInvite()
    if not IsInGroup() then return true end
    if UnitIsGroupLeader("player") then return true end
    return IsInRaid() and UnitIsGroupAssistant("player") and true or false
end

local function classToken(localized)
    for _, list in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE or {}, _G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
        for token, shown in pairs(list) do
            if shown == localized then return token end
        end
    end
    return nil
end

function OI.ClassOf(name)
    local m = ns.GuildMember(name)
    if m and m.class ~= "" then return m.class end
    local fl = _G.C_FriendList
    if type(fl) ~= "table" or type(fl.GetNumFriends) ~= "function" or type(fl.GetFriendInfoByIndex) ~= "function" then return nil end
    local ok, n = pcall(fl.GetNumFriends)
    n = ok and tonumber(ns.Plain(n)) or 0
    for i = 1, n do
        local okF, f = pcall(fl.GetFriendInfoByIndex, i)
        local fname = okF and type(f) == "table" and ns.Plain(f.name)
        if type(fname) == "string" and ns.SameName(ns.FullName(fname) or fname, name) then
            local cls = ns.Plain(f.className)
            return type(cls) == "string" and classToken(cls) or nil
        end
    end
    return nil
end

function OI.Colour(text, name)
    local class = OI.ClassOf(name)
    if not class then return text end
    local out = text:gsub("(|h%[)(.-)(%]|h)", function(open, shown, close)
        return open .. ns.ClassColored(shown, class) .. close
    end, 1)
    return out
end

local function linkFor(name)
    return ("%s|H%s%s|h[%s]|h|r"):format(COLOUR, PREFIX, name, L["Einladen##online"])
end

function OI.Filter(_, _, text, ...)
    local name = OI.NameOf(text)
    if not name then
        local plain = ns.Plain(text)
        if type(plain) == "string" then return false, OI.InLanguage(plain), ... end
        return false, text, ...
    end
    text = OI.InLanguage(ns.Plain(text))
    if ns.Get("invites.onlineClass") then text = OI.Colour(text, name) end
    if not enabled() or not OI.CanInvite() then return false, text, ... end
    local me = ns.UnitFullName("player")
    if (me and ns.SameName(name, me)) or ns.InMyGroup(name) then return false, text, ... end
    return false, text .. " " .. linkFor(name), ...
end

function OI.Invite(name)
    name = ns.Plain(name)
    if type(name) ~= "string" or name == "" then return false end
    if not OI.CanInvite() then
        ns.msg(L["Einladen kann nur der Gruppenleiter (im Raid auch Assistenten)."])
        return false
    end
    if ns.InMyGroup(name) then
        ns.msg(L["%s ist schon in deiner Gruppe."]:format(name))
        return false
    end
    local api = _G.C_PartyInfo
    local fn = type(api) == "table" and api.InviteUnit or rawget(_G, "InviteUnit")
    if type(fn) ~= "function" then return false end
    local ok = pcall(fn, name)
    if ok then ns.msg(L["Eingeladen: %s"]:format(name)) end
    return ok
end

function OI.OnLink(_, link)
    if type(link) ~= "string" or link:sub(1, #PREFIX) ~= PREFIX then return end
    OI.Invite(link:sub(#PREFIX + 1))
end

do
    local reg = _G.EventRegistry
    if type(reg) == "table" and type(reg.RegisterCallback) == "function" then
        pcall(reg.RegisterCallback, reg, "SetItemRef", OI.OnLink, OI)
    end
    local add = _G.ChatFrame_AddMessageEventFilter
    local util = _G.ChatFrameUtil
    if type(add) ~= "function" and type(util) == "table" then add = util.AddMessageEventFilter end
    if type(add) == "function" then
        local function pass(ok, ...)
            if ok then return ... end
            ns.ReportError((...))
            return false
        end
        pcall(add, "CHAT_MSG_SYSTEM", function(...) return pass(pcall(OI.Filter, ...)) end)
    end
end
end)
