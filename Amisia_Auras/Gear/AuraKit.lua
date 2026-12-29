-- What the own auras share beside their list (F-405, D-309): reading a text out, the look one copies from an aura to another, and the ready made
-- displays of "Neue Aura".
--   A.Speak(text)               the client's voice reads text (may be secret: it is only handed on)
--   A.CopyLook(id), A.PasteLook(id), A.HasLook()
--   A.Presets()                 { { name, tip, fn }, ... }; fn(group) makes the aura and returns it, or nil and why not
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local A = ns.Auras

-- The settings are those of the game's own text to speech.
function A.Speak(text)
    local V, S = _G.C_VoiceChat, _G.C_TTSSettings
    if not (V and V.SpeakText) then return end
    local function setting(name, usual, ...)
        local fn = S and S[name]
        if type(fn) ~= "function" then return usual end
        local ok, v = pcall(fn, ...)
        return ok and tonumber(v) or usual
    end
    local kind = _G.Enum and Enum.TtsVoiceType and Enum.TtsVoiceType.Standard or 0
    pcall(V.SpeakText, setting("GetVoiceOptionID", 0, kind), text, setting("GetSpeechRate", 0), setting("GetSpeechVolume", 100), true)
end

-- The look one copied: form, size and everything of A.STYLE; not the places of the display and what it watches.
local copied
function A.HasLook() return copied ~= nil end
function A.CopyLook(id)
    local a = A.Get(id)
    if a then copied = { look = a.look, size = a.size, width = a.width, st = a.st or {} } end
end
function A.PasteLook(id)
    local a = A.Get(id)
    if not (a and copied) then return false end
    A.Batch(function()
        A.Set(id, "look", copied.look)
        for _, key in ipairs({ "size", "width", "st" }) do A.Set(id, key, copied[key]) end
    end)
    return true
end

local function add(kind, more) return function(group)
    local m = {}
    for k, v in pairs(more) do m[k] = v end
    m.group = group
    return A.Add(kind, 0, m)
end end
function A.Presets()
    return {
        { L["Mein Leben als Balken"], L["Ein Balken mit deinem Leben in Prozent."], add("power", { look = "bar", size = 20, width = 220, y = -180, st = { barColor = "3fae4a", barIcon = "none" } }) },
        { L["Meine Ressource als Balken"], L["Mana, Wut oder Energie, je nachdem, was du gerade hast."], add("power", { what = "power", look = "bar", size = 16, width = 220, y = -202, st = { barIcon = "none", valueAs = "number" } }) },
        { L["Combopunkte"], L["Ein Feld je Punkt."], add("combo", { look = "bar", size = 12, width = 220, y = -160, st = { barIcon = "none", time = false } }) },
        { L["Schwungtimer"], L["Läuft bis zum nächsten Schlag deiner Waffenhand."], add("swing", { look = "bar", size = 10, width = 220, y = -222, fight = "in", st = { barIcon = "none", name = false, barSpark = true } }) },
        { L["Meine Schwächungszauber auf dem Ziel"], L["Eine Reihe, die im Kampf von selbst zusammenrückt."], add("list", { harm = true, unit = "target", what = "mine", size = 32, x = -120, y = -120 }) },
        { L["Schwächungszauber auf mir"], L["Eine Reihe mit Rahmen in der Farbe der Zauberart."], add("list", { harm = true, unit = "player", size = 40, x = -160, y = 120, st = { border = 2, dispel = true } }) },
        { L["Kurze Stärkungszauber auf mir"], L["Alles, was höchstens eine Minute hält."], add("list", { unit = "player", what = "short", longest = 60, size = 32, x = -160, y = -80 }) },
        { L["Hinrichten: Ziel unter 20 %"], L["Erscheint, sobald dein Ziel weniger als 20 % Leben hat."], add("power", { unit = "target", cut = "below", limit = 20, look = "text", say = L["Hinrichten!"], size = 32, y = 140,
            st = { textColor = "ff4030", outline = "thick", move = "pulse" } }) },
        { L["Warnung: wenig Leben"], L["Erscheint, sobald du weniger als 30 % Leben hast."], add("power", { cut = "below", limit = 30, look = "text", say = L["Wenig Leben!"], size = 36, y = 180,
            st = { textColor = "ff2020", outline = "thick", move = "blink" } }) },
        { L["Warnung: wenig Mana"], L["Erscheint, sobald du weniger als 20 % Mana hast."], add("power", { what = "mana", cut = "below", limit = 20, look = "text", say = L["Wenig Mana!"], size = 28, y = 220,
            st = { textColor = "4a90ff", outline = "thick" } }) },
        { L["Aggro!"], L["Erscheint, sobald dein Ziel dich angreift."], add("state", { what = "aggro", look = "text", say = L["Aggro!"], size = 36, y = 260, st = { textColor = "ff8020", outline = "thick", time = false } }) },
        { L["Ausrüstung reparieren"], L["Erscheint außerhalb des Kampfs, wenn ein Teil unter 30 % Haltbarkeit hat."], add("state", { what = "repair", limit = 30, fight = "out", size = 36, x = 300, y = 200 }) },
    }
end
end)
