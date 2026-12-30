-- F-417, D-316: the loot table: characters by slot from the own raids and the other group's, tokens on their piece's slot, item levels, several
-- items of one slot, raiders without loot, the filters, the order; officers only.
local function has(s, x) return type(s) == "string" and s:find(x, 1, true) ~= nil end
STUB.guild = { { name = "Vuloo", rank = 1, self = true } }; STUB.rankFlags = { [1] = { [22] = true } }
STUB.fire("GUILD_ROSTER_UPDATE"); STUB.tick(12); NS.GuildMember("Vuloo")
STUB.officer = true
NS.Set("ui.view", "officer")
local LG = NS.LootGrid
NS.GuildRaids.LIMITS.guildMin = 0
local function item(id, name, q, loc, lvl)
    STUB.item(id, name, q)
    local it = STUB.items[id]
    it.equipLoc, it.level, it.ilvl = loc, lvl, lvl
end
local INFO = { [9001] = { "INVTYPE_HEAD", 60 }, [9002] = { "INVTYPE_HEAD", 71 }, [9003] = { "INVTYPE_2HWEAPON", 66 }, [9004] = { "INVTYPE_FINGER", 63 },
    [9005] = { "INVTYPE_NON_EQUIP_IGNORE", 1 }, [9006] = { "INVTYPE_NON_EQUIP_IGNORE", 1 }, [9007] = { "INVTYPE_HANDS", 68 }, [9008] = { "INVTYPE_HOLDABLE", 62 } }
INFO[9007][1] = "INVTYPE_HAND"
for id, n in pairs({ [9001] = "Alter Helm", [9002] = "Neuer Helm", [9003] = "Großaxt", [9004] = "Ring", [9005] = "Rezept", [9006] = "Marke der Hände", [9007] = "Setzhandschuhe", [9008] = "Kugel" }) do STUB.item(id, n, 4) end
C_Item.GetItemInfoInstant = function(id) local i = INFO[id] if i then return id, "", "", i[1], 1, 4, 1 end end
C_Item.GetDetailedItemLevelInfo = function(id) return INFO[id] and INFO[id][2] end
NS.TierTokens = { Pieces = function(id) return id == 9006 and { { id = 9001, class = "MAGE" }, { id = 9007, class = "PRIEST" } } or nil end }

local now = time()
local function raid(id, start, members, awards, extra)
    local s = { id = id, date = date("%Y-%m-%d", start), zone = extra.zone, instanceID = extra.inst, start = start, last = start + 5400, members = {}, loot = {}, items = {},
        drops = {}, awards = {}, gone = {}, kills = {}, bench = {}, outside = {} }
    for n, c in pairs(members) do s.members[n] = { class = c, first = start, last = start } end
    for i, a in ipairs(awards) do s.awards[i] = { id = ("%s%011d"):format(id, i), name = a[1], item = a[2], kind = a[3] or "MS", t = start + 60 * i, src = "Boss", to = a[4] or "player" } end
    table.insert(AmisiaDB.sessions, s)
end
NS.Active = function() return nil end
AmisiaDB.sessions = {}
NS.Sessions = function() return AmisiaDB.sessions end
raid("a", now - 40 * 86400, { ["Anna Berg"] = "PRIEST", ["Bob Berg"] = "WARRIOR" }, { { "Anna Berg", 9001 }, { "Bob Berg", 9003 } }, { zone = "Alt", inst = 1 })
raid("b", now - 86400, { ["Anna Berg"] = "PRIEST", ["Bob Berg"] = "WARRIOR", ["Cleo Tal"] = "MAGE", Unknown = "MAGE" },
    { { "Anna Berg", 9002 }, { "Anna Berg", 9006 }, { "Anna Berg", 9005, "-" }, { "Bob Berg", 9004, "OS" }, { "Bob Berg", 9001, "-", "de" } }, { zone = "Neu", inst = 2 })
-- the other group's raid, read only
local other = { id = "g:1", foreign = true, date = date("%Y-%m-%d", now - 86400), zone = "Neu", instanceID = 2, start = now - 86000, last = now - 80000,
    members = { ["Dora Tal"] = { class = "MAGE" } }, awards = { { id = "c1", name = "Dora Tal", item = 9008, kind = "MS", t = now - 85000, src = "Boss" } } }
NS.GuildRaids.Raids = function() return { other } end

local r = LG.Build({})
LG.Sort(r.chars, "n", true)
local function names() local o = {} for _, c in ipairs(r.chars) do o[#o + 1] = c.name:match("%S+") .. c.n end return table.concat(o, " ") end
assert(names() == "Anna4 Bob2 Dora1 Cleo0", names())
assert(r.raids == 3 and r.items == 7 and #r.zones == 2)
local anna = r.chars[1]
assert(#anna.by.HEAD == 2 and anna.by.HEAD[1].item == 9002 and anna.by.HEAD[1].lvl == 71, "the best of two helms first")
assert(anna.by.HANDS[1].item == 9006 and anna.by.HANDS[1].piece == 9007 and anna.by.HANDS[1].lvl == 68, "the token on its piece's slot, for her class")
assert(anna.by.OTHER[1].item == 9005 and anna.by.OTHER[1].lvl == nil)
assert(math.abs(anna.avg - (60 + 71 + 68) / 3) < 0.01 and anna.raids == 2)
assert(r.chars[2].by.MAINHAND[1].item == 9003 and r.chars[2].by.FINGER[1].kind == "OS" and not r.chars[2].by.HEAD, "disenchanted counts for nobody")
assert(r.chars[3].by.OFFHAND[1].item == 9008 and r.slots.HEAD.items == 2 and r.slots.HEAD.chars == 1)
LG.Sort(r.chars, "MAINHAND", true)
assert(r.chars[1].name == "Bob Berg")
-- filters
r = LG.Build({ range = "4w" }); LG.Sort(r.chars, "n", true)
assert(names() == "Anna3 Bob1 Dora1 Cleo0" and r.raids == 2, names())
r = LG.Build({ inst = 1 }); LG.Sort(r.chars, "name")
assert(names() == "Anna1 Bob1", names())
r = LG.Build({ class = "MAGE" }); LG.Sort(r.chars, "n", true)
assert(names() == "Dora1 Cleo0", names())
r = LG.Build({ text = "großaxt" })
assert(names() == "Bob2", names())

-- the page
NS.ShowPage("lootgrid")
assert(NS.CurrentPage() == "lootgrid")
local f = NS.PageFrame("lootgrid")
local function rows() local o = {} for _, x in ipairs(f.list.rows) do if x:IsShown() then o[#o + 1] = x end end return o end
assert(#rows() == 4 and has(f.state:GetText(), "4 Charaktere · 7 Items · 3 Raids"), f.state:GetText())
local row = rows()[1]
assert(has(row.name:GetText(), "Anna Berg") and row.n:GetText() == "4" and row.avg:GetText() == "66", row.avg:GetText())
local head = row.cells[1]
assert(head.lvl:GetText() == "71" and head.count:GetText() == "2" and head.icon:IsShown() and not row.cells[2].icon:IsShown())
row:Click()
assert(#rows() == 8 and rows()[2].iName:IsShown() and has(rows()[2].iName:GetText(), "Neuer Helm") and rows()[2].iLvl:GetText() == "71" and not rows()[2].cells[1]:IsShown())
rows()[2]:GetScript("OnEnter")(rows()[2])
rows()[1]:Click()
assert(#rows() == 4)
f.heads.name:GetScript("OnClick")(f.heads.name)
assert(has(rows()[1].name:GetText(), "Anna") and has(rows()[4].name:GetText(), "Dora"))
for _, c in ipairs(rows()[1].cells) do c:GetScript("OnEnter")(c) end
f.heads.HEAD:GetScript("OnEnter")(f.heads.HEAD)
f.csv:Click()
assert(f.csvArea:IsShown() and has(f.csvArea.box:GetText(), "Neuer Helm (71) + Alter Helm (60)"), f.csvArea.box:GetText())
f.csv:Click()
NS.ShowLootGrid("Bob Berg")
assert(#rows() == 3 and has(rows()[1].name:GetText(), "Bob"), #rows())
f.search:SetText(""); f.search:GetScript("OnEnterPressed")(f.search)

-- the page is the officers' alone (the user, 2026-12-29): no page, no link on Beute, no command for a raider
NS.IsOfficerView = function() return false end
NS.UnitFullName = function() return "Bob Berg" end
NS.Refresh()
NS.ShowPage("lootlog")
NS.ShowLootGrid("Anna Berg")
assert(NS.CurrentPage() ~= "lootgrid", "a raider cannot open it: " .. tostring(NS.CurrentPage()))
local log = NS.PageFrame("lootlog")
assert(log and log.grid and not log.grid:IsShown(), "no link on Beute")
NS.IsOfficerView = function() return true end
NS.Refresh()
assert(log.grid:IsShown(), "an officer has the link")
log.grid:Click()
assert(NS.CurrentPage() == "lootgrid")
