-- The same keys (D-209 Nachtrag): with Gargul loaded and its shortcut keys at their defaults, the officer gets one
-- chat line naming the keys both use and where to turn them off; none once they are off, none in the raider view.
local function has(s, part) return type(s) == "string" and s:find(part, 1, true) ~= nil end
local keys = { ["ShortcutKeys.rollOffOrAuction"] = "ALT_CLICK", ["ShortcutKeys.award"] = "ALT_SHIFT_CLICK",
               ["ShortcutKeys.disenchant"] = "CTRL_SHIFT_CLICK", ["ShortcutKeys.rollOff"] = "DISABLED" }
_G.Gargul = { Settings = { get = function(_, path) return keys[path] end } }

-- not loaded: nothing
assert(#NS.ForeignKeyClashes() == 0, "not loaded")
STUB.loaded.Gargul = true
local clash = NS.ForeignKeyClashes()
assert(#clash == 3, "three keys: " .. table.concat(clash, ", "))

-- once, at the login (15 s later)
STUB.messages = {}
STUB.fire("PLAYER_LOGIN")
STUB.tick(16)
local said = table.concat(STUB.messages, "\n")
assert(has(said, "Gargul nutzt dieselben Tasten wie Amisia") and has(said, "Alt-Klick (Würfeln)")
    and has(said, "Alt+Shift-Klick (Vergeben)") and has(said, "Strg+Shift-Klick (Entzaubern)") and has(said, "/gl"), said)
STUB.messages = {}
STUB.fire("GROUP_ROSTER_UPDATE")
STUB.tick(6)
assert(not has(table.concat(STUB.messages, "\n"), "dieselben Tasten"), "only once a session")

-- Amisia's own clicks off: no clash; the other addon's keys off: no clash
NS.Set("rolls.altClick", false); NS.Set("rolls.bagClick", false)
assert(#NS.ForeignKeyClashes() == 2, "the roll key is no clash with Amisia's Alt-click off")
NS.Set("rolls.altClick", true); NS.Set("rolls.bagClick", true)
keys["ShortcutKeys.rollOffOrAuction"], keys["ShortcutKeys.award"], keys["ShortcutKeys.disenchant"] = "DISABLED", "DISABLED", "DISABLED"
assert(#NS.ForeignKeyClashes() == 0, "turned off there")
