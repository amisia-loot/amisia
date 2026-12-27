--[[clients Vulo_Sturmwind Raideraa_Langname Raiderab_Langname Raiderac_Langname Raiderad_Langname Raiderae_Langname Raideraf_Langname Raiderag_Langname Raiderah_Langname Raiderai_Langname Raideraj_Langname Raiderak_Langname Raideral_Langname Raideram_Langname Raideran_Langname Raiderao_Langname Raiderap_Langname Raideraq_Langname Raiderar_Langname Raideras_Langname Raiderat_Langname Raiderau_Langname Raiderav_Langname Raideraw_Langname Raiderax_Langname]]
-- A full round of soft-reserves (F-385, D-295; user 2026-12-27: "für 40 Leute ausgelegt, dass alle das smooth reservieren können und wieder
-- zurücknehmen können"): 24 raiders each reserve twice, take one back and take another within 20 s. The lead's client may send about one message a
-- second; before F-385 the median answer took half a minute with 40, and everybody asked for the whole list. Measured with 40: median 3 s.
local HOST = CLIENTS[1]
BUS.setRaid(CLIENTS)
local g = {}
for i, name in ipairs(CLIENTS) do g[i] = { name = name, rank = i == 1 and 1 or 4 } end
BUS.setGuild(g)
for _, name in ipairs(CLIENTS) do
    C(name, [[STUB.rankFlags = { [1] = { [22] = true } }
        STUB.officer = STUB.player == "Vulo Sturmwind"
        STUB.leader = STUB.officer
        for _, m in ipairs(STUB.roster) do if m.name == "Vulo Sturmwind" then m.rank = 2 end end
        for i = 1, 40 do STUB.item(900000 + i, "Stueck " .. i, 4) end
        STUB.fire("GUILD_ROSTER_UPDATE"); STUB.fire("PLAYER_LOGIN"); STUB.fire("GROUP_ROSTER_UPDATE")]])
end
BUS.tick(20)
assert(C(HOST, "return NS.SRRound.Start({ key = 'barrow', max = 2 })") == true)
BUS.tick(15)
local function asks()
    return BUS.count(function(m) return m.kind == "SW" and m.text:find("\t?\t", 1, true) ~= nil end)
end
local askedBefore = asks()
local seed = 7
local function rnd(k) seed = (seed * 1103515245 + 12345) % 2147483648; return math.floor(seed / 65536) % k + 1 end
local plan = {}
for i = 2, #CLIENTS do
    local t0, a, b, c = rnd(100) / 10, rnd(8), 8 + rnd(12), 20 + rnd(20)
    for k, step in ipairs({ { "+", a }, { "+", b }, { "-", a }, { "+", c } }) do
        plan[#plan + 1] = { t = t0 + (k - 1) * 2.5, k = k, who = CLIENTS[i], op = step[1], item = 900000 + step[2] }
    end
end
table.sort(plan, function(x, y) if x.t ~= y.t then return x.t < y.t end if x.who ~= y.who then return x.who < y.who end return x.k < y.k end)
local t, at, wait, lat = 0, 1, {}, {}
while (at <= #plan or #wait > 0) and t < 60 do
    while plan[at] and plan[at].t <= t do
        local x = plan[at]
        at = at + 1
        local ok, why = C(x.who, ("return NS.SRRound.Request(%q, %d)"):format(x.op, x.item))
        assert(ok == true, x.who .. " " .. x.op .. ": " .. tostring(why))
        local n = C(x.who, ("return NS.SRRound.MineCount(NS.SRRound.View(), %d)"):format(x.item))
        assert(n == (x.op == "+" and 1 or 0), "shown at once")
        x.from = t
        wait[#wait + 1] = x
    end
    BUS.tick(0.5)
    t = t + 0.5
    for i = #wait, 1, -1 do
        if C(wait[i].who, ("return NS.SRRound.View().pending[%d] == nil"):format(wait[i].item)) then
            lat[#lat + 1] = t - wait[i].from
            table.remove(wait, i)
        end
    end
end
table.sort(lat)
assert(#wait == 0 and #lat == #plan, "all answered")
assert(lat[math.ceil(#lat / 2)] <= 6 and lat[#lat] <= 15, ("median %.1f s, longest %.1f s"):format(lat[math.ceil(#lat / 2)], lat[#lat]))
BUS.tick(20)
assert(asks() == askedBefore, "nobody had to ask for the whole list: " .. asks() - askedBefore)
local function all(name)
    return C(name, [[local out = {} for id, l in pairs(NS.SRRound.View().items) do local c = {} for i, n in ipairs(l) do c[i] = n end table.sort(c); out[#out + 1] = id .. "=" .. table.concat(c, ",") end
        table.sort(out) return table.concat(out, " ")]])
end
local want = all(HOST)
assert(select(2, want:gsub("Raider", "")) == 2 * (#CLIENTS - 1), "two each")
for i = 2, #CLIENTS do assert(all(CLIENTS[i]) == want, CLIENTS[i] .. " has the lead's list") end

-- a list the whole raid lost: it goes to the raid once, not to each of them
for i = 2, #CLIENTS do
    C(CLIENTS[i], "local v = NS.SRRound.View(); for id in pairs(v.items) do v.items[id] = nil end")
end
local before = BUS.count({ kind = "SI", chan = "WHISPER" })
C(HOST, "NS.SRRound.SetExtra({ 900040 })")
BUS.tick(45)
for i = 2, #CLIENTS do assert(all(CLIENTS[i]) == want, CLIENTS[i] .. " has it again") end
assert(BUS.count({ kind = "SI", chan = "WHISPER" }) - before <= 12, "not by whisper to each: " .. BUS.count({ kind = "SI", chan = "WHISPER" }) - before)
print("sr round full raid ok")
