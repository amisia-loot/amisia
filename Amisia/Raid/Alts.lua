-- Amisia alts: which character is the alt of which main, set by an officer with /amisia twinks <Twink> = <Main> (D-282). Counting
-- per player goes through ns.MainOf / ns.SameMain; soft-reserves, bench and late marks stay per character.
-- Stored in AmisiaDB.alts = { at, by, n, list = { { alt, main } } }; the officers of the guild keep it alike (PointsBook.lua, D-283).
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local MAX_ALTS = 2000
local NAME_MAX = 48

local stripCodes = ns.StripCodes

-- A typed name as the points take it (Points.lua cleanName: one odd name would spoil the whole shared list) and without "=".
local function cleanName(raw)
    local name = ns.FullName(stripCodes(tostring(raw or "")))
    if not name or #name > NAME_MAX or name:find("[%d%c,:;()|=]") then return nil end
    return name
end

-- Storage and lookups

local index, indexOf   -- lower alt name -> entry, built from the stored list
-- memos, valid for the list indexOf: lower name -> entry (false: no alt), lower main -> its alts
local entryMemo, altsMemo = {}, {}
local function stored()
    local a = AmisiaDB and AmisiaDB.alts
    if type(a) ~= "table" or type(a.list) ~= "table" then return nil end
    return a
end

local function byAlt()
    local a = stored()
    local list = a and a.list or nil
    if indexOf ~= list or not index then
        index, indexOf, entryMemo, altsMemo = {}, list, {}, {}
        for _, e in ipairs(list or {}) do
            if type(e) == "table" and type(e.alt) == "string" and type(e.main) == "string" then index[e.alt:lower()] = e end
        end
    end
    return index
end

-- Saves the entries as a new list (the lookups notice another table).
local function save(list)
    AmisiaDB.alts = #list > 0 and { at = time(), by = ns.UnitFullName("player"), n = #list, list = list } or nil
    ns.Fire("ALTS")
end

-- The stored entries without those of alt low (lower name), and whether there was one.
local function without(low)
    local a, out, hit = stored(), {}, false
    for _, e in ipairs(a and a.list or {}) do
        if type(e) == "table" and type(e.alt) == "string" and type(e.main) == "string" then
            if e.alt:lower() == low then hit = true else out[#out + 1] = e end
        end
    end
    return out, hit
end

-- A typed name as the guild roster or a saved raid spells it: any case, umlauts too, a first name alone when one character has it.
-- nil and why when several have it; the typed name when nobody has.
local function spelled(name)
    local fold, hits, n = ns.Fold(name), {}, 0
    local short = not name:find(" ", 1, true)
    local exact
    local function look(full)
        if type(full) ~= "string" or full == "" then return end
        local f = ns.Fold(full)
        if f == fold then exact = exact or full
        elseif short and f:match("^(%S+)") == fold and not hits[f] then
            hits[f] = full
            n = n + 1
        end
    end
    for _, m in ipairs(ns.GuildRoster and ns.GuildRoster() or {}) do look(m.name) end
    for _, s in ipairs(ns.Sessions()) do for full in pairs(s.members or {}) do look(full) end end
    if exact or n == 0 then return exact or name end
    if n > 1 then return nil, L["%s heißen mehrere: bitte mit Nachnamen."]:format(name) end
    return (select(2, next(hits)))
end

-- Makes alt the alt of main (an earlier main is replaced). A main that is an alt itself counts for its own main; an alt that
-- has alts is refused, so the list never holds chains. Returns the entry, or nil and why.
function ns.SetAlt(alt, main)
    if not AmisiaDB then return nil, L["Amisia ist noch nicht geladen."] end
    alt, main = cleanName(alt), cleanName(main)
    if not alt or not main then return nil, L["Kein gültiger Name."] end
    local why
    alt, why = spelled(alt)
    if not alt then return nil, why end
    main, why = spelled(main)
    if not main then return nil, why end
    main = ns.MainOf(main) or main
    if alt:lower() == main:lower() then return nil, L["Das ist derselbe Spieler."] end
    if #ns.AltsOf(alt) > 0 then return nil, L["%s hat selbst Twinks und kann keiner sein."]:format(alt) end
    local list = without(alt:lower())
    if #list >= MAX_ALTS then return nil, L["Die Twink-Liste ist voll."] end
    local e = { alt = alt, main = main }
    list[#list + 1] = e
    ns.PointsBook.NoteAlt(alt, main)
    save(list)
    return e
end

-- Takes one alt off the list; whether it was on it.
function ns.ClearAlt(name)
    local e = AmisiaDB and ns.AltEntry(name)
    if not e then return false end
    ns.PointsBook.NoteAlt(e.alt, "")
    save((without(e.alt:lower())))
    return true
end

function ns.ClearAlts()
    local a = stored()
    for _, e in ipairs(a and a.list or {}) do if type(e) == "table" and type(e.alt) == "string" then ns.PointsBook.NoteAlt(e.alt, "") end end
    if AmisiaDB then AmisiaDB.alts = nil end
    ns.Fire("ALTS")
end

-- The guild's alts from the points book ([lower alt] = { alt, main }) into the list; alts of other guilds stay. An alt of an alt counts for the
-- top one, a loop for nobody: the same at every officer.
function ns.AltsFromBook(book)
    if not AmisiaDB then return end
    local a, list = stored(), {}
    for _, e in ipairs(a and a.list or {}) do
        if type(e) == "table" and type(e.alt) == "string" and type(e.main) == "string" and not book[e.alt:lower()] then list[#list + 1] = e end
    end
    for _, low in ipairs(ns.SortedKeys(book)) do
        local e, main, steps = book[low], book[low].main, 0
        while main ~= "" and steps < 6 do
            local up = book[main:lower()]
            if not up or up.main == "" then break end
            main, steps = up.main, steps + 1
        end
        if main ~= "" and steps < 6 and main:lower() ~= low then list[#list + 1] = { alt = e.alt, main = main } end
    end
    save(list)
end

-- { n } or nil without a list.
function ns.AltsInfo()
    local a = stored()
    if not a then return nil end
    return { n = #a.list }
end

-- The entry of an alt: exact name first, then ns.SameName when exactly one entry fits.
local function entryOf(name)
    name = ns.FullName(name)
    if not name then return nil end
    local idx = byAlt()
    local low = name:lower()
    local memo = entryMemo[low]
    if memo ~= nil then return memo or nil end
    local hit = idx[low]
    if not hit then
        for _, x in pairs(idx) do
            if ns.SameName(x.alt, name) then
                if hit then hit = nil break end
                hit = x
            end
        end
    end
    entryMemo[low] = hit or false
    return hit
end
ns.AltEntry = entryOf

-- The main of a character, or the name itself when it is no known alt (nil for no name).
function ns.MainOf(name)
    local e = entryOf(name)
    if e then return e.main end
    return ns.FullName(name)
end

-- Whether name is a known alt: its main, else nil.
function ns.AltMain(name)
    local e = entryOf(name)
    return e and e.main or nil
end

-- The alts of a main, sorted by name.
function ns.AltsOf(main)
    main = ns.FullName(main)
    if not main then return {} end
    local idx = byAlt()
    local low = main:lower()
    local list = altsMemo[low]
    if not list then
        list = {}
        for _, e in pairs(idx) do
            if ns.SameName(e.main, main) then list[#list + 1] = e.alt end
        end
        table.sort(list)
        altsMemo[low] = list
    end
    local out = {}
    for i, alt in ipairs(list) do out[i] = alt end
    return out
end

-- Whether two names belong to one player: the same character, or the same main.
function ns.SameMain(a, b)
    if ns.SameName(a, b) then return true end
    local ma, mb = ns.MainOf(a), ns.MainOf(b)
    return ma ~= nil and mb ~= nil and ns.SameName(ma, mb)
end

-- "Liste löschen" (/amisia twinks löschen, D-167): the whole list after a question.
function ns.AskClearAlts()
    if not ns.IsOfficerView() then
        ns.msg(L["Die Twink-Liste ändern nur Offiziere."])
        return
    end
    local info = ns.AltsInfo()
    if not info then ns.msg(L["Keine Twinks eingetragen."]) return end
    return ns.W.Confirm(L["Twink-Liste löschen?"], L["Amisia löscht alle %d eingetragenen Twinks."]:format(info.n), L["Löschen##Knopf"], function()
        ns.ClearAlts()
        ns.msg(L["Twink-Liste gelöscht."])
    end)
end

local CLEAR = { ["löschen"] = true, loeschen = true, clear = true, delete = true }   -- l10n-ok: typed sub-words
local USAGE = L["Aufruf: /amisia twinks <Twink> = <Main>, /amisia twinks löschen [Twink], /amisia twinks <Name>"]
ns.RegisterSlash("twinks", { en = "alts", args = L["[Twink = Main|löschen|Name]"], desc = L["Twinks und ihre Mains eintragen und ansehen"],
    run = function(rest)
        rest = type(rest) == "string" and rest:match("^%s*(.-)%s*$") or ""
        local word, tail = rest:match("^(%S+)%s*(.-)$")
        if word and CLEAR[word:lower()] then
            if tail == "" then ns.AskClearAlts() return end
            if not ns.IsOfficerView() then ns.msg(L["Die Twink-Liste ändern nur Offiziere."]) return end
            ns.msg(ns.ClearAlt(tail) and L["%s ist kein Twink mehr."]:format(tail) or L["%s steht nicht in der Twink-Liste."]:format(tail))
            return
        end
        local alt, main = rest:match("^(.-)%s*=%s*(.-)$")
        if alt then
            if not ns.IsOfficerView() then ns.msg(L["Die Twink-Liste ändern nur Offiziere."]) return end
            if alt == "" or main == "" then ns.msg(USAGE) return end
            local e, why = ns.SetAlt(alt, main)
            ns.msg(e and L["%s ist ein Twink von %s."]:format(e.alt, e.main) or why)
            return
        end
        local name = ns.FullName(rest)
        if name then
            local of = ns.AltMain(name)
            if of then
                ns.msg(L["%s ist ein Twink von %s."]:format(name, of))
            else
                local alts = ns.AltsOf(name)
                ns.msg(#alts > 0 and L["Twinks von %s: %s."]:format(name, table.concat(alts, ", "))
                    or L["%s hat keine Twinks in der Liste."]:format(name))
            end
            return
        end
        local info = ns.AltsInfo()
        ns.msg((info and (info.n == 1 and L["1 Twink"] or L["%d Twinks"]:format(info.n)) or L["Keine Twinks eingetragen."]) .. " " .. USAGE)
    end })
end)
