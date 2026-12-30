-- The guild's data per guild (F-355, D-258). AmisiaDB is one table per account, but the bank count and log, the bank needs and pledges, the
-- loot rules, the loot prio, the points and the own guild call belong to one guild. AmisiaDB holds those of the guild in use (AmisiaDB.guildData.cur);
-- a character of another guild parks them (guildData.parked[guild]) and gets its own guild's. So every reader keeps its key, and nothing of
-- one guild reaches another. A character without a guild sees the last guild's data and sends nothing (Core/Comm.lua: only to the own guild).
-- Until the client names the guild (a moment after the login) the messages of these data neither go nor count: ns.GuildDataReady.
local ADDON, ns = ...
ns.Load(function()

local KEEP_DAYS, KEEP_MAX = 180, 5   -- parked guilds: how long unused, how many at most

-- What belongs to a guild, and the messages (and blob arts) that carry it.
local KEYS = { "bank", "bankLog", "bankNeeds", "bankPledges", "bankPledgesDone", "lootRules", "prio", "points", "guildCall", "guildRaids" }
local KINDS = {}
for kind in ("GN GQ GP BE BC BQ BH MR MQ LV LQ KV KQ KC EA EX EJ EQ LC KS HR HM HQ HO KD KG KB"):gmatch("%u%u") do KINDS[kind] = true end

local known   -- the guild the client named this session; nil without a guild or before that

local function guildName()
    if not ns.InGuild() then return nil end
    local g = type(GetGuildInfo) == "function" and ns.Plain((GetGuildInfo("player"))) or nil
    return type(g) == "string" and g ~= "" and #g <= 64 and not g:find("[%c|]") and g or nil
end

local function root()
    if type(AmisiaDB) ~= "table" then return nil end
    local d = AmisiaDB.guildData
    if type(d) ~= "table" then
        d = {}
        AmisiaDB.guildData = d
    end
    d.v = 1
    if type(d.cur) ~= "string" or d.cur == "" then d.cur = nil end
    if type(d.parked) ~= "table" then d.parked = {} end
    for guild, p in pairs(d.parked) do
        if type(guild) ~= "string" or type(p) ~= "table" or type(p.data) ~= "table" or type(p.at) ~= "number" then d.parked[guild] = nil end
    end
    return d
end

-- The guild a file from before F-355 belongs to: the one of the account's highest character in a guild.
local function ownerOfOld()
    local a = type(AmisiaDB.account) == "table" and type(AmisiaDB.account.chars) == "table" and AmisiaDB.account.chars or {}
    local best, level, by
    for name, c in pairs(a) do
        if type(c) == "table" and type(c.guild) == "string" and c.guild ~= "" then
            local l = tonumber(c.level) or 0
            if not best or l > level or (l == level and tostring(name) < by) then best, level, by = c.guild, l, tostring(name) end
        end
    end
    return best
end

local function park(d, guild, keys)
    local p = d.parked[guild] or { data = {} }
    for _, k in ipairs(keys) do
        if AmisiaDB[k] ~= nil then p.data[k] = AmisiaDB[k] end
        AmisiaDB[k] = nil
    end
    p.at = time()
    if next(p.data) ~= nil then d.parked[guild] = p end
end

local function prune(d)
    local list, limit = {}, time() - KEEP_DAYS * 86400
    for guild, p in pairs(d.parked) do
        if p.at < limit then d.parked[guild] = nil else list[#list + 1] = { guild = guild, at = p.at } end
    end
    table.sort(list, function(a, b)
        if a.at ~= b.at then return a.at > b.at end
        return a.guild < b.guild
    end)
    for i = KEEP_MAX + 1, #list do d.parked[list[i].guild] = nil end
end

-- The parts shape what they own (a guild without data starts empty), then hear of the change.
local function loaded()
    for _, fn in ipairs({ ns.BankLogLoaded or false, ns.BankNeedsLoaded or false, ns.LootRulesLoaded or false, ns.GuildRaidsLoaded or false,
                          ns.GuildCalls and ns.GuildCalls.Loaded or false }) do
        if fn then fn(AmisiaDB) end
    end
    for _, name in ipairs({ "GUILD_DATA", "LOOT_PRIO", "POINTS", "DATA_CHANGED" }) do ns.Fire(name) end
    if ns.Refresh then ns.Refresh() end
end

local function use(guild)
    local d = root()
    if not d then return false end
    local swapped = false
    if not d.cur then
        d.cur = ownerOfOld() or guild
        -- the bank names its guild itself
        local b = AmisiaDB.bank
        local of = type(b) == "table" and type(b.guild) == "string" and b.guild ~= "" and b.guild or nil
        if of and of ~= d.cur then
            park(d, of, { "bank", "bankLog" })
            swapped = true
        end
    end
    if d.cur ~= guild then
        park(d, d.cur, KEYS)
        d.cur = guild
        swapped = true
    end
    local p = d.parked[guild]
    if p then
        for _, k in ipairs(KEYS) do if AmisiaDB[k] == nil then AmisiaDB[k] = p.data[k] end end
        d.parked[guild] = nil
        swapped = true
    end
    if swapped then
        prune(d)
        loaded()
    end
    return true
end

-- Whether the guild's data in AmisiaDB are those of the character's guild (looked up and exchanged here when the guild is new).
function ns.GuildDataReady()
    if not ns.InGuild() then
        known = nil
        return false
    end
    local g = guildName()
    if g and g ~= known and use(g) then known = g end
    return known ~= nil
end

-- The character's guild as the client named it this session, or nil.
function ns.GuildDataName() return ns.GuildDataReady() and known or nil end

-- Whether a message kind or blob art carries a guild's data.
function ns.GuildDataKind(kind) return KINDS[kind] == true end

-- Whether a raid was recorded in another guild than the character's (a raid from before F-355 names none: it counts).
function ns.OtherGuildRaid(s)
    local g = type(s) == "table" and s.guild
    if type(g) ~= "string" or g == "" then return false end
    local mine = ns.GuildDataName()
    return mine ~= nil and mine ~= g
end

-- The table that holds a guild's data: AmisiaDB for the guild in use (or no name), else its parked data, made when there are none.
-- For writing: the parked data count as used now. By the data's owner, not the character's guild: a guildless character sees the last guild's data.
function ns.GuildDataOf(guild)
    local d = root()
    if not d then return nil end
    if type(guild) ~= "string" or guild == "" or not d.cur or guild == d.cur then return AmisiaDB end
    d.parked[guild] = d.parked[guild] or { data = {} }
    d.parked[guild].at = time()
    return d.parked[guild].data
end

for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_GUILD_UPDATE", "GUILD_ROSTER_UPDATE" }) do
    ns.OnEvent(event, function() ns.GuildDataReady() end)
end
end)
