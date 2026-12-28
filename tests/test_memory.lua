-- /amisia speicher: memory before and after a full collection, the data built so far, the saved
-- scan still waiting for the trim; nothing in combat; a client without the memory API.
local function has(t, part) return type(t) == "string" and t:find(part, 1, true) ~= nil end

-- without the client's memory API: only the data lines
UpdateAddOnMemoryUsage, GetAddOnMemoryUsage = nil, nil
local lines = NS.MemoryReport()
assert(has(lines[1], "Der Client nennt den Speicher der Addons nicht."), lines[1])

-- with it: 2048 KB before, 1024 KB after the collection -> 1 MB garbage
local calls, value = 0, 2048
UpdateAddOnMemoryUsage = function() calls = calls + 1 end
-- the client counts per addon: the core and its loaded modules are summed (F-202), here all in the core
local asked = {}
GetAddOnMemoryUsage = function(name)
    asked[name] = true
    if name ~= "Amisia" then assert(name == "Amisia_Gear" or name == "Amisia_Dungeons" or name == "Amisia_Talents" or name == "Amisia_Quests"
        or name == "Amisia_Characters" or name == "Amisia_Professions" or name == "Amisia_Auras", name); return 0 end
    local v = value; value = 1024; return v
end
NS.Data("MAGESCROLLS")
AmisiaDB.scan = { items = { [1] = "a", [2] = "b" }, sources = { x = 1 } }
lines = NS.MemoryReport()
assert(calls == 2, "measured twice: " .. calls)
assert(asked.Amisia and asked.Amisia_Gear and asked.Amisia_Dungeons and asked.Amisia_Talents and asked.Amisia_Quests and asked.Amisia_Characters and asked.Amisia_Professions and asked.Amisia_Auras, "the core and the modules")
assert(has(lines[1], "Speicher: 2.0 MB, davon Müll 1.0 MB, echte Daten 1.0 MB."), lines[1])
local text = table.concat(lines, "\n")
assert(has(text, "Geladene Daten (beim Aufbau, mit Müll): ") and has(text, "MAGESCROLLS"), text)
assert(has(text, "Noch nicht geladen: ") and has(text, "GEAR"), text)
assert(has(text, "Gespeicherter Scan: 2 Items, 1 Quellen"), text)

-- the command prints the lines
STUB.messages = {}
value = 2048
SlashCmdList.AMISIA("speicher")
assert(has(table.concat(STUB.messages, "\n"), "Speicher: 2.0 MB"), table.concat(STUB.messages, "\n"))

-- not in combat
STUB.combat = true
calls = 0
lines = NS.MemoryReport()
assert(#lines == 1 and has(lines[1], "Nicht im Kampf") and calls == 0, lines[1])
STUB.combat = false
