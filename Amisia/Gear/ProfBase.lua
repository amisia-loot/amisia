-- What every part needs of the professions, also without the module Berufe (Amisia_Professions, F-370, D-281): ns.Prof with the
-- professions' names, symbols and skill lines, the ones a guild note names and the own ones with their rank; the client's words for
-- spells and items; ns.SkillLines, ns.BankTabs, ns.IsBanker, ns.AgeText. The module adds its functions (recipes, sources, known
-- recipes ...) to the same table: a caller outside it asks for the function (ns.Prof.Recipe), never only for ns.Prof.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

local Pr = {}
ns.Prof = Pr

local function call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g, h, i, j, k = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e, f, g, h, i, j, k
end

-- The client's skill lines without the headers (C_SkillInfo), or nil when the client offers no skill list (F-228: the core's, read by professions, mage scrolls, gear, quests). Second: true while a section of the skill window is folded (its lines are missing).
function ns.SkillLines()
    local info = _G.C_SkillInfo
    if not (type(info) == "table" and type(info.GetNumSkillLines) == "function" and type(info.GetSkillLineInfo) == "function") then
        return nil
    end
    local out, folded = {}, false
    local ok, n = pcall(info.GetNumSkillLines)
    for i = 1, (ok and tonumber(ns.Plain(n))) or 0 do
        local ok2, s = pcall(info.GetSkillLineInfo, i)
        if ok2 and type(s) == "table" then
            if not s.isHeader then out[#out + 1] = s
            elseif s.isExpanded == false or s.isCollapsed == true then folded = true end
        end
    end
    return out, folded
end

Pr.NAMES = {
    alchemy = L["Alchimie"], blacksmithing = L["Schmiedekunst"], enchanting = L["Verzauberkunst"], engineering = L["Ingenieurskunst"],
    leatherworking = L["Lederverarbeitung"], tailoring = L["Schneiderei"], cooking = L["Kochkunst"], firstaid = L["Erste Hilfe"],
    fishing = L["Angeln"], herbalism = L["Kräuterkunde"], mining = L["Bergbau"], skinning = L["Kürschnerei"], poisons = L["Gifte"],
}
Pr.ICONS = {
    alchemy = "Interface\\Icons\\Trade_Alchemy", blacksmithing = "Interface\\Icons\\Trade_BlackSmithing",
    enchanting = "Interface\\Icons\\Trade_Engraving", engineering = "Interface\\Icons\\Trade_Engineering",
    leatherworking = "Interface\\Icons\\INV_Misc_ArmorKit_17", tailoring = "Interface\\Icons\\Trade_Tailoring",
    cooking = "Interface\\Icons\\INV_Misc_Food_15", firstaid = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    fishing = "Interface\\Icons\\Trade_Fishing", herbalism = "Interface\\Icons\\Trade_Herbalism",
    mining = "Interface\\Icons\\Trade_Mining", skinning = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
    poisons = "Interface\\Icons\\Trade_BrewPoison",
}
-- the names of the reputation standings 1 to 8 (professions, the module Charaktere)
Pr.STANDING = { L["Hasserfüllt"], L["Feindselig"], L["Unfreundlich"], "Neutral", L["Freundlich"], L["Wohlwollend"], L["Respektvoll"],
    L["Ehrfürchtig"] }
Pr.ICON_UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"
Pr.SECONDARY = { cooking = 1, firstaid = 2, fishing = 3, poisons = 4 }

-- Professions written in a guild note ("Alchi 300 / Kräuter", "BS 225, Mining")
-- The client's skill lines (the same in every Classic client and in the data).
local NOTE_SKILL = { alchemy = 171, blacksmithing = 164, enchanting = 333, engineering = 202, leatherworking = 165,
    tailoring = 197, cooking = 185, firstaid = 129, fishing = 356, herbalism = 182, mining = 186, skinning = 393,
    poisons = 40 }
Pr.SKILL_LINES = NOTE_SKILL
local KEY_OF = {}
for key, skill in pairs(NOTE_SKILL) do KEY_OF[skill] = key end

-- The key ("alchemy") and the shown name of a skill line; no profession data needed.
function Pr.KeyOf(skill) return KEY_OF[tonumber(skill)] end
function Pr.NameOf(skill) return Pr.NAMES[Pr.KeyOf(skill) or ""] or L["Beruf %s"]:format(tostring(skill)) end

local NOTE_STEMS = {
    { "alch", "alchemy" }, { "schmied", "blacksmithing" }, { "blacksmith", "blacksmithing" },
    { "verzaub", "enchanting" }, { "enchant", "enchanting" }, { "ingenieur", "engineering" }, { "ingi", "engineering" },
    { "engineer", "engineering" }, { "leder", "leatherworking" }, { "leather", "leatherworking" },
    { "schneider", "tailoring" }, { "tailor", "tailoring" }, { "koch", "cooking" }, { "cook", "cooking" },
    { "erstehilfe", "firstaid" }, { "firstaid", "firstaid" }, { "angel", "fishing" }, { "fish", "fishing" },
    { "kräuter", "herbalism" }, { "kraeuter", "herbalism" }, { "krauter", "herbalism" }, { "kraut", "herbalism" }, -- l10n-ok: words read from notes
    { "herb", "herbalism" }, { "bergbau", "mining" }, { "mining", "mining" }, { "miner", "mining" },
    { "kürsch", "skinning" }, { "kuersch", "skinning" }, { "kursch", "skinning" }, { "skinn", "skinning" }, -- l10n-ok: words read from notes
    { "gift", "poisons" }, { "poison", "poisons" },
}
local NOTE_WORDS = { bs = "blacksmithing", vz = "enchanting", vzk = "enchanting", ench = "enchanting",
    eng = "engineering", ing = "engineering", inge = "engineering", lw = "leatherworking", lv = "leatherworking",
    schnei = "tailoring", eh = "firstaid", bb = "mining", skin = "skinning" }
local NOTE_INSIDE = { { "schmied", "blacksmithing" } }

local function noteKey(word)
    local k = NOTE_WORDS[word]
    if k then return k end
    for _, s in ipairs(NOTE_STEMS) do
        if word:sub(1, #s[1]) == s[1] then return s[2] end
    end
    for _, s in ipairs(NOTE_INSIDE) do
        if word:find(s[1], 1, true) then return s[2] end
    end
    return nil
end

-- The professions a note names, in the note's order: { { skill, rank = the number right after it (1..450) or nil } }; each skill once; {} when none. Words are runs of letters (bytes over 127 count, so umlauts stay inside); "Erste Hilfe" and "First Aid" are one word. Kept per note text (the members page reads every note each refresh): callers never change it.
local noteMemo, noteMemoN = {}, 0
local NOTE_MEMO_MAX = 2000

function Pr.FromNote(text)
    if type(text) ~= "string" or text == "" then return {} end
    local memo = noteMemo[text]
    if memo then return memo end
    local out, seen = {}, {}
    if noteMemoN >= NOTE_MEMO_MAX then
        noteMemo, noteMemoN = {}, 0
    end
    noteMemo[text], noteMemoN = out, noteMemoN + 1
    text = ns.Fold((text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    local tokens = {}
    for word, digits in text:gmatch("([%a\128-\255]*)(%d*)") do
        if word ~= "" then tokens[#tokens + 1] = word end
        if digits ~= "" then tokens[#tokens + 1] = tonumber(digits) end
    end
    local i = 1
    while i <= #tokens do
        local t, k = tokens[i], nil
        if type(t) == "string" then
            local nxt = tokens[i + 1]
            if (t == "erste" and nxt == "hilfe") or (t == "first" and nxt == "aid") then -- l10n-ok: words read from notes
                k, i = "firstaid", i + 1
            else
                k = noteKey(t)
            end
        end
        if k then
            local n = tokens[i + 1]
            local rank = type(n) == "number" and n >= 1 and n <= 450 and n or nil
            local skill = NOTE_SKILL[k]
            if not seen[skill] then
                seen[skill] = true
                out[#out + 1] = { skill = skill, rank = rank }
            end
            if rank then i = i + 1 end
        end
        i = i + 1
    end
    return out
end

-- Names from the client
function Pr.SpellName(spell)
    local name
    if C_Spell and C_Spell.GetSpellName then name = call(C_Spell.GetSpellName, spell) end
    if not name and GetSpellInfo then name = call(GetSpellInfo, spell) end
    name = ns.Plain(name)
    return type(name) == "string" and name ~= "" and name or nil
end

-- A spell's data (description above all) comes back empty until the client has loaded it; the first ask after login often finds it not loaded. spell -> "asked" (waiting for SPELL_DATA_LOAD_RESULT) or "done" (never asked again, so an empty text cannot loop).
local spellLoad = {}

-- Whether the client still has to load the spell's data: asks once and returns true while pending; false when there, loaded once already, or the client cannot load it.
function Pr.LoadSpell(spell)
    spell = tonumber(spell)
    local api = _G.C_Spell
    if not spell or type(api) ~= "table" or type(api.RequestLoadSpellData) ~= "function" then return false end
    local state = spellLoad[spell]
    if state == "done" then return false end
    if type(api.IsSpellDataCached) == "function" and ns.Plain(call(api.IsSpellDataCached, spell)) == true then
        if state then spellLoad[spell] = "done" end
        return false
    end
    if state == "asked" then return true end
    spellLoad[spell] = "asked"
    call(api.RequestLoadSpellData, spell)
    return true
end

ns.OnEvent("SPELL_DATA_LOAD_RESULT", function(spell)
    spell = tonumber(ns.Plain(spell))
    if spell and spellLoad[spell] == "asked" then
        spellLoad[spell] = "done"
        ns.Fire("PROF_SPELL_LOADED", spell)
    end
end)

-- The client's description of a spell; nil and true while the client still loads it, nil and false when it has none.
function Pr.SpellDescription(spell)
    local text
    if C_Spell and C_Spell.GetSpellDescription then text = call(C_Spell.GetSpellDescription, spell) end
    if not text and GetSpellDescription then text = call(GetSpellDescription, spell) end
    text = ns.Plain(text)
    if type(text) == "string" and text ~= "" then return text, false end
    local api = _G.C_Spell
    if type(api) ~= "table" or type(api.RequestLoadSpellData) ~= "function" then return nil, true end
    return nil, Pr.LoadSpell(spell)
end

function Pr.ItemInfo(id)
    local f = C_Item and C_Item.GetItemInfo
    if not f then return nil end
    local name, link, q = call(f, id)
    return ns.Plain(name), ns.Plain(q), ns.Plain(link)
end

-- The own professions and what the character knows
local function charKey() return ns.UnitFullName and ns.UnitFullName("player") or "?" end

-- The saved professions of the played character (AmisiaDB.prof.chars[name]: written by the module Berufe when its window is read);
-- create makes the entry.
function Pr.CharStore(create)
    if not AmisiaDB then return nil end
    local p = AmisiaDB.prof
    if type(p) ~= "table" or type(p.chars) ~= "table" then
        if not create then return nil end
        if type(p) ~= "table" then
            p = {}
            AmisiaDB.prof = p
        end
        p.chars = {}
    end
    local key = charKey()
    local c = p.chars[key]
    if type(c) ~= "table" then
        if not create then return nil end
        c = {}
        p.chars[key] = c
    end
    return c
end

function Pr.Own()
    local out, seen = {}, {}
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local list = { call(GetProfessions) }
        for i = 1, 7 do
            local idx = list[i]
            if type(idx) == "number" then
                local name, _, rank, max, _, _, skill = call(GetProfessionInfo, idx)
                skill = tonumber(ns.Plain(skill))
                if skill and not seen[skill] then
                    seen[skill] = true
                    out[#out + 1] = { skill = skill, rank = tonumber(ns.Plain(rank)) or 0, max = tonumber(ns.Plain(max)) or 0,
                        name = ns.Plain(name) }
                end
            end
        end
    end
    local booked = #out > 0
    -- a profession seen in its window but missing from the book (a client without the book functions): from the saved state
    local c = Pr.CharStore(false)
    if c then
        local extra = {}
        for skill, s in pairs(c) do
            -- a main profession the book does not list, while it lists others, was dropped
            local dropped = booked and Pr.KeyOf(skill) and not Pr.SECONDARY[Pr.KeyOf(skill)]
            if type(skill) == "number" and type(s) == "table" and not seen[skill] and not dropped then extra[#extra + 1] = skill end
        end
        table.sort(extra)
        for _, skill in ipairs(extra) do
            out[#out + 1] = { skill = skill, rank = c[skill].rank or 0, max = c[skill].max or 0, saved = true }
        end
    end
    return out
end

function Pr.Count(item)
    local f = C_Item and C_Item.GetItemCount
    return tonumber(f and call(f, item, true)) or 0
end

function ns.BankTabs()
    local B = _G.C_Bank
    local kind = Enum and Enum.BankType and Enum.BankType.Character
    if type(B) ~= "table" or type(B.FetchPurchasedBankTabIDs) ~= "function" or kind == nil then return nil end
    local ok, tabs = pcall(B.FetchPurchasedBankTabIDs, kind)
    if not ok or type(tabs) ~= "table" then return nil end
    local out = {}
    for _, id in ipairs(tabs) do out[#out + 1] = id end
    return out
end

-- Whether an interaction window is the banker's.
function ns.IsBanker(kind)
    local E = Enum and Enum.PlayerInteractionType
    return E and E.Banker ~= nil and ns.Plain(kind) == E.Banker
end
-- "vor 5 Min." for an epoch.
function ns.AgeText(at)
    local s = math.max(0, time() - (tonumber(at) or time()))
    if s < 3600 then return L["vor %d Min."]:format(math.max(1, math.floor(s / 60))) end
    if s < 86400 then return L["vor %d Std."]:format(math.floor(s / 3600)) end
    return L["vor %d Tagen"]:format(math.floor(s / 86400))
end
end)
