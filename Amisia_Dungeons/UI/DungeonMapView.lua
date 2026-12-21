-- The instance map (F-146, F-270, F-291): a view any frame can hold, in as many places at once as wanted (the
-- part Karte of the pages Dungeons and Raids, the small dungeon map). It shows the client's own map art of the
-- instance's floors, else the tile map of Data/DungeonMaps.lua with the bosses' spots and the entrance (D-202), else
-- a text; the wheel zooms at the cursor, a drag moves it, the arrows change the floor. A boss stands there with its
-- round portrait (W.Portrait, D-193; the setting dungeonmap.portraits off: the client's skull), grey once killed in
-- the run, the next open one of the order in a gold glow; a click opens it on its page (ns.ShowDungeonBoss), a right
-- click marks it as one to kill (Gear/BossMarks.lua, F-294: the game's skull at its corner). Each boss carries its
-- number in the game's order on a bubble at its lower right corner, its level ("St. 25", Dungeons.BossLevel) above it
-- in the colour against the own level, and once killed in the run the green check at its lower left corner (F-351).
-- Under the marks runs the
-- way through the dungeon (F-308, D-232; the setting dungeonmap.way): faint as a whole, gold with arrows where it leads to
-- the next boss; a passage to another floor is a door, a click on it opens that floor where one comes out.
-- A floor the client has no picture of shows its bosses and the way on the plain ground. The raids' floors have a drawn
-- map (F-320, D-240): a picture of Media/Maps with the title and the rooms' names written over it in the player's
-- language, or the game's own drawn map; the old dungeons have the game's drawn maps as a second set of floors (F-321,
-- D-241). The setting dungeonmap.style "game" shows the tiles instead. Sizes: T.DMAP,
-- the floor row's T.DPART.MAP.
--
--   V.New(parent, opts) -> view   a frame the caller anchors and shows. opts.bar: the floor row above the map;
--                                 opts.small: smaller marks, the floor row as wide as the view, the status line under
--                                 the map; opts.chips: the status line under the map too, so the row has room for chips
--   V.Show(view, dkey, floor)     fills it (floor nil: the one it stands on, a new key's first one)
--   V.Layout(view)                places everything anew at view.zoom, view.ox, view.oy
--
-- For the own position (F-290), all in pixels of the floor shown (view.tileMap.floors[view.floor], which carries
-- the place in the world of Gear/PosFloor.lua: s, fx, fy, z0, z1, a); nothing here measures or asks for a position:
--   V.SetPlayer(view, p)          the point: p = { x, y, r (the circle's radius), live (false: pale), color, turn (the
--                                 wedge's way, radians against the clock from the map's top; nil: no wedge) }, or nil
--                                 for none. Cheap enough for every frame. The caller clears it on another floor.
--                                 view.me is its frame (nil before the first point), for a tooltip; clicks go through
--   V.Center(view, px, py)        brings that place to the middle, as far as the map's edges allow; the zoom stays
--                                 (nothing is placed anew for less than half a pixel)
--   V.SetStatus(view, text)       the status line in place of the hint (nil: the hint again)
--   V.SetFollow(view, on)         view.follow; a drag or a floor arrow turns it off. view.OnFollow(view, on) hears
--                                 of every change (the chip "Folgen"). While on, V.Show to another floor keeps the zoom
--   view.OnShowFloor(view)        called after every fill (another key or floor)
--   view.tools                    where the chips go: the free right end of the floor row (opts.small: of the
--                                 status line), anchored at its right edge, for the owner to size
--
-- V.Has(key): whether there is a map to show · V.HasPlace(view): whether the one shown lies in the world ·
-- V.StandsIn(key): whether the character stands in its instance · V.NextBoss(key): the next one as the dungeon bar says
local ADDON, ns = ...
ns.Load(function()
local L = ns.L
local W, T = ns.W, ns.Theme
local D, S = T.DPART, T.DMAP
local GREY, GOLD = T.GREY, T.GOLD

local V = {}
ns.DungeonMapView = V
-- the views made, for what changes outside the pages' refresh
local views = {}

local MTEXT = {
    none = L["Für diese Instanz hat das Spiel keine Karte."],
    unknown = L["Amisia kennt die Karte dieser Instanz noch nicht."],
    floor = L["Ebene %d von %d"],
    hint = L["Mausrad: zoomen · Ziehen: verschieben"],
    hidden = L["Das Spiel zeigt deine Position hier nicht."],
    prev = L["Ebene darüber"], next = L["Ebene darunter"],
    entrance = L["Eingang"],
    entranceTip = L["Ungefährer Ort des Eingangs"],
    spot = L["Ort nach Classic-Daten, in Forever kann er abweichen."],
    seen = L["Hier begann der Kampf bei anderen Spielern in Forever."],
    told = L["Ort nach Berichten anderer Spieler in Forever."],
    guess = L["Nur ungefähr: Der genaue Ort ist noch nicht bekannt."],
    to = L["Andere Ebene: %s"], lead = L["Hier geht es zum nächsten Boss."],
    passage = L["Klick: zu dieser Ebene"],
    bare = L["Von dieser Ebene hat das Spiel kein Bild. Bosse und Weg stehen trotzdem da."],
    killed = L["In diesem Lauf getötet"],
    nextBoss = L["Nächster Boss"],
    level = L["Stufe %s"],
    boss = L["Boss"],
    marked = L["Markiert: diesen Boss willst du töten"],
    markTip = L["Rechtsklick: als Ziel markieren"],
    unmarkTip = L["Rechtsklick: Markierung entfernen"],
    goal = L["Markierte Bosse: %d/%d · als Nächstes %s"],
    goalDone = L["Alle markierten Bosse besiegt (%d)"],
}
-- the own point's direction: an arrowhead at the top of a square the point sits in the middle of (tools/make_ui_icons.py)
local WEDGE = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\map_wedge"
local MAP_ARROW = "Interface\\Minimap\\MinimapArrow"
-- the passages to another floor (tools/make_ui_icons.py)
local DOOR = "Interface\\AddOns\\Amisia\\Media\\Icons\\ui\\map_door"
-- the drawn maps (tools/make_raid_maps.py); the clients that lack the game's own drawn maps of the old instances
local MAPS = "Interface\\AddOns\\Amisia_Dungeons\\Media\\Maps\\"
local PIECE = 256     -- pixels of a piece of them
local NO_CLIENT_MAPS = { ruRU = true, esMX = true, itIT = true }
-- where a boss's spot comes from (Data/DungeonMaps.lua), else Classic data
local SPOT_TIP = { f = MTEXT.seen, g = MTEXT.told, ["?"] = MTEXT.guess }
-- a boss's spot without portraits: the client's skull; the entrance: the map legend's dungeon mark
local SKULL = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local ENTRANCE_ATLAS = "Dungeon"
local ENTRANCE_FILE = D.ACCESS.MAP

---------------------------------------------------------------------------
-- The maps: the client's art, the tile map
---------------------------------------------------------------------------
-- The art of a floor (uiMapID): { w, h, tileW, tileH, files }, or nil when the client has none.
local function floorArt(uiMap)
    local M = C_Map
    if not (M and M.GetMapArtLayers and M.GetMapArtLayerTextures) then return nil end
    local ok, layers = pcall(M.GetMapArtLayers, uiMap)
    local info = ok and type(layers) == "table" and layers[1] or nil
    if type(info) ~= "table" then return nil end
    local ok2, files = pcall(M.GetMapArtLayerTextures, uiMap, 1)
    if not ok2 or type(files) ~= "table" or #files == 0 then return nil end
    local w, h = tonumber(info.layerWidth), tonumber(info.layerHeight)
    local tw, th = tonumber(info.tileWidth), tonumber(info.tileHeight)
    if not (w and h and tw and th) or w <= 0 or h <= 0 or tw <= 0 or th <= 0 then return nil end
    return { w = w, h = h, tileW = tw, tileH = th, files = files }
end

-- The tile map (F-270, D-202). ForeverDB's legend gives each tile q "quarter turns": where the texture's top edge
-- points on the map, 0 right (as stored), 1 down, 2 left, 3 up, that is q quarter turns clockwise. The corners of the
-- tile on screen show the texture's point turned back: one turn takes the screen corner (sx, sy) to the texture's
-- (sy, 1 - sx), so with q = 1 the texture's top-left corner lands top right and its top edge runs down the right side.
-- Always a turn, never a mirror (tests/test_dungeon_tile_map.lua checks it). As SetTexCoord's eight numbers: ULx,
-- ULy, LLx, LLy, URx, URy, LRx, LRy, for the part (u0..u1, v0..v1 of the tile on screen) that is drawn.
local function turnCoords(q, u0, u1, v0, v1)
    local c = {}
    for i, s in ipairs({ { u0, v0 }, { u0, v1 }, { u1, v0 }, { u1, v1 } }) do
        local u, v = s[1], s[2]
        for _ = 1, q % 4 do u, v = v, 1 - u end
        c[2 * i - 1], c[2 * i] = u, v
    end
    return c
end
local TURN = { [0] = turnCoords(0, 0, 1, 0, 1), turnCoords(1, 0, 1, 0, 1), turnCoords(2, 0, 1, 0, 1), turnCoords(3, 0, 1, 0, 1) }
V.TURN = TURN

-- A tile cut to its floor (fw x fh pixels): { fdid, x, y, w, h, coords } of the part inside, nil when none is. Some
-- tiles reach far past the floor (the Deadmines' land above); cut here, they never draw outside the map.
local function cutTile(fd, x, y, w, h, q, fw, fh)
    local x0, y0 = math.max(x, 0), math.max(y, 0)
    local x1, y1 = math.min(x + w, fw), math.min(y + h, fh)
    if x1 <= x0 or y1 <= y0 then return nil end
    return { fd, x0, y0, x1 - x0, y1 - y0, turnCoords(q, (x0 - x) / w, (x1 - x) / w, (y0 - y) / h, (y1 - y) / h) }
end
V.CutTile = cutTile

-- The tile map of a dungeon or raid key from Data/DungeonMaps.lua (lazy, ns.Data): { inst, floors = { { name, w, h,
-- tiles = { { fdid, x, y, w, h, texture coords } }, drawn (drawnMap), s, fx, fy, z0, z1, a } } (cut to the floor; bare: no tile, but something to show), spots = { { floor, x, y, key, n, src (SPOT_TIP) } },
-- ent = { floor, x, y }, ways = { { key, n (the boss's place in the order, 0 none), floor, pts = { x, y, ... } floor pixels, leg (the same for the pieces of one stretch, nil: one piece) } } in
-- their order, links = { { floor, x, y, to } } }, or nil.
-- One instance may hold several keys (the wings of the Scarlet Monastery): they share it.
local tileCache = {}

-- Whether this client has the game's own drawn maps of the old instances.
function V.ClientMaps() return not NO_CLIENT_MAPS[GetLocale and GetLocale() or ""] end

-- The drawn map of a floor's record fl (p, r; F-320) as an art for V.Show, or nil: its picture as the one tile of a list,
-- or the client's own pieces; names = { { text, x, y (floor pixels) } } of its rooms, in the player's language (the
-- client's name of an area first). titled: the picture has an empty banner for the title.
local function drawnMap(fl, w, h)
    if type(fl.p) ~= "string" then return nil end
    local art = { w = w, h = h, drawn = true, names = {} }
    if fl.p:find("^%d") then
        if not V.ClientMaps() then return nil end
        -- four across and three down, the last column and row cut to what shows of them
        art.list = {}
        local n = 0
        for id in fl.p:gmatch("%d+") do
            art.list[#art.list + 1] = cutTile(tonumber(id), n % 4 * PIECE, math.floor(n / 4) * PIECE, PIECE, PIECE, 0, w, h)
            n = n + 1
        end
    else
        art.list, art.titled = { { MAPS .. fl.p, 0, 0, w, h, TURN[0] } }, true
    end
    for _, r in ipairs(type(fl.r) == "table" and fl.r or {}) do
        local text = ns.GERMAN and r.de or r[3]
        if r.a and C_Map and C_Map.GetAreaInfo then
            local ok, name = pcall(C_Map.GetAreaInfo, r.a)
            name = ok and ns.Plain(name) or nil
            if type(name) == "string" and name ~= "" then text = name end
        end
        art.names[#art.names + 1] = { text, r[1] / 100 * w, r[2] / 100 * h }
    end
    return art
end

function V.TileMap(dkey)
    local f = dkey and ns.Runs.Fact(dkey)
    local inst = f and tonumber(f.inst)
    if not inst or not ns.HasData("DUNGEON_MAPS") then return nil end
    local all = ns.Data("DUNGEON_MAPS")
    if tileCache.src ~= all then tileCache = { src = all } end
    local r = type(all) == "table" and all[inst] or nil
    -- the second set of floors: the game's drawn maps
    if type(r) == "table" and type(r.d) == "table" and ns.Get("dungeonmap.style") ~= "game" and V.ClientMaps() then r = r.d end
    if type(r) ~= "table" or type(r.f) ~= "table" or #r.f == 0 then return nil end
    local m = tileCache[r]
    if m then return m end
    m = { inst = inst, floors = {}, spots = {} }
    for i, fl in ipairs(r.f) do
        local fw, fh = math.max(1, tonumber(fl[2]) or 1), math.max(1, tonumber(fl[3]) or 1)
        local tiles = {}
        for fd, x, y, w, h, q in tostring(fl[4] or ""):gmatch("(%d+):(%-?%d+):(%-?%d+):(%d+):(%d+):(%d)") do
            w, h = tonumber(w), tonumber(h)
            if w > 0 and h > 0 then
                tiles[#tiles + 1] = cutTile(tonumber(fd), tonumber(x), tonumber(y), w, h, tonumber(q), fw, fh)
            end
        end
        local name = ns.GERMAN and fl.de or fl[1]
        m.floors[i] = { name = type(name) == "string" and name or "", w = fw, h = fh, tiles = tiles, drawn = drawnMap(fl, fw, fh) }
        -- its place in the world, where the data has it (F-290): s, fx, fy, z0, z1, a
        if ns.PosFloor then ns.PosFloor.Frame(m.floors[i], fl) end
    end
    for _, b in ipairs(type(r.b) == "table" and r.b or {}) do
        if m.floors[b[1]] then m.spots[#m.spots + 1] = { floor = b[1], x = b[2], y = b[3], key = b[4], n = b[5], src = b[6] } end
    end
    m.ways, m.links = {}, {}
    for _, w in ipairs(type(r.w) == "table" and r.w or {}) do
        if m.floors[w[3]] then
            local pts = {}
            for n in tostring(w[4]):gmatch("%-?%d+") do pts[#pts + 1] = tonumber(n) end
            if #pts >= 4 then m.ways[#m.ways + 1] = { key = w[1], n = w[2], floor = w[3], pts = pts, leg = w[5] } end
        end
    end
    for _, k in ipairs(type(r.l) == "table" and r.l or {}) do
        if m.floors[k[1]] and m.floors[k[4]] then m.links[#m.links + 1] = { floor = k[1], x = k[2], y = k[3], to = k[4] } end
    end
    for _, list in ipairs({ m.spots, m.ways }) do
        for _, x in ipairs(list) do
            local fl = m.floors[x.floor]
            if #fl.tiles == 0 then fl.bare = true end
        end
    end
    -- the game's drawn maps have no tiles that tell where their halls are: their ways (a point every few yards) and bosses do
    if r.f[1].p and not m.floors[1].tiles[1] then
        for _, fl in ipairs(m.floors) do fl.trail = {} end
        for _, s in ipairs(m.spots) do
            local fl = m.floors[s.floor]
            fl.trail[#fl.trail + 1], fl.trail[#fl.trail + 2] = s.x / 100 * fl.w, s.y / 100 * fl.h
        end
        for _, w in ipairs(m.ways) do
            local t, p = m.floors[w.floor].trail, w.pts
            for i = 1, #p - 3, 2 do
                local dx, dy = p[i + 2] - p[i], p[i + 3] - p[i + 1]
                local n = math.max(1, math.ceil(math.sqrt(dx * dx + dy * dy) / S.TRAIL_STEP))
                for k = 0, n do t[#t + 1], t[#t + 2] = p[i] + dx * k / n, p[i + 1] + dy * k / n end
            end
        end
    end
    if type(r.e) == "table" and m.floors[r.e[1]] then m.ent = { floor = r.e[1], x = r.e[2], y = r.e[3] } end
    tileCache[r] = m
    return m
end

-- The floor a key's map opens on: the one of its first boss (a wing of a shared instance), else the first.
local function startFloor(tm, dkey)
    local best
    for _, s in ipairs(tm.spots) do
        if s.key == dkey and (not best or s.n < best.n) then best = s end
    end
    return best and best.floor or 1
end

-- The room the map has (its clip's size; before the first layout the page's).
local function roomOf(v)
    local w, h = v.clip:GetWidth() or 0, v.clip:GetHeight() or 0
    if w <= 0 then w = T.PAGE_W_NOW or T.PAGE_W end
    if h <= 0 then h = 300 end
    return w, h
end

---------------------------------------------------------------------------
-- Placing: the map at its zoom, the marks over it
---------------------------------------------------------------------------
-- The map's tiles at scale s.
local function placeTiles(v, art, s)
    if art.list then
        -- the tile map: each tile at its place and size in floor pixels (cut to the floor)
        for i, t in ipairs(v.tiles) do
            local d = art.list[i]
            if d then
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", v.canvas, "TOPLEFT", d[2] * s, -d[3] * s)
                t:SetSize(math.max(1, d[4] * s), math.max(1, d[5] * s))
            end
        end
        return
    end
    local cols = math.ceil(art.w / art.tileW)
    for i, t in ipairs(v.tiles) do
        if i <= #art.files then
            local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", v.canvas, "TOPLEFT", c * art.tileW * s, -r * art.tileH * s)
            t:SetSize(art.tileW * s, art.tileH * s)
        end
    end
end

-- The title and the rooms' names of a drawn map at scale s (v.art.names, v.art.title). They grow with the map between
-- their least and largest size; the rooms' wait until the map is large enough to hold them.
local function placeNames(v, s)
    local n, art = 0, v.art
    local function write(text, x, y, size, width, color, flags)
        n = n + 1
        local t = v.names[n]
        if not t then
            t = v.canvas:CreateFontString(nil, "OVERLAY", T.FONT.dim)
            t:SetDrawLayer("OVERLAY", 4)
            t:SetJustifyH("CENTER")
            v.names[n] = t
        end
        if t.SetFont then t:SetFont(S.MAP_FONT, size, flags) end
        if t.SetShadowOffset then t:SetShadowOffset(0, 0) end
        t:SetTextColor(color[1], color[2], color[3])
        t:SetWidth(width)
        t:SetText(text)
        t:ClearAllPoints()
        t:SetPoint("CENTER", v.canvas, "TOPLEFT", x * s, -y * s)
        t:Show()
    end
    local title = math.floor(S.TITLE * s + 0.5)
    if art and art.title and title >= S.TITLE_MIN then
        write(art.title, art.w / 2, S.TITLE_Y, title, S.TITLE_W * s, S.TITLE_COLOR, "")
    end
    if art and art.names and s >= S.NAMES_FROM then
        local size = math.max(S.NAME_MIN, math.min(S.NAME_MAX, math.floor(S.NAME * s + 0.5)))
        for _, r in ipairs(art.names) do write(r[1], r[2], r[3], size, S.NAME_W / S.NAME * size, S.NAME_COLOR, "OUTLINE") end
    end
    for i = n + 1, #v.names do v.names[i]:Hide() end
end

-- The way of the floor shown at scale s: v.way = { { pts, next } } (fillWay), a line per piece, the next boss's over a dark
-- one and with an arrow in its middle.
local function placeWay(v, s)
    local n, a = 0, 0
    local function line(x0, y0, x1, y1, thick, c, level)
        n = n + 1
        local l = v.lines[n]
        if not l then
            l = v.canvas:CreateLine(nil, "OVERLAY")
            v.lines[n] = l
        end
        l:SetDrawLayer("OVERLAY", level)
        l:SetColorTexture(c[1], c[2], c[3], c[4])
        l:SetThickness(thick)
        l:SetStartPoint("TOPLEFT", v.canvas, x0 * s, -y0 * s)
        l:SetEndPoint("TOPLEFT", v.canvas, x1 * s, -y1 * s)
        l:Show()
    end
    for _, w in ipairs(v.way or {}) do
        local p, long = w.pts, 0
        for i = 1, #p - 3, 2 do
            if w.next then
                line(p[i], p[i + 1], p[i + 2], p[i + 3], S.WAY_NEXT + 2 * S.WAY_RIM, S.WAY_RIM_COLOR, 1)
                line(p[i], p[i + 1], p[i + 2], p[i + 3], S.WAY_NEXT, S.WAY_NEXT_COLOR, 2)
                long = long + math.sqrt((p[i + 2] - p[i]) ^ 2 + (p[i + 3] - p[i + 1]) ^ 2)
            else
                line(p[i], p[i + 1], p[i + 2], p[i + 3], S.WAY, v.art.drawn and S.WAY_INK or S.WAY_COLOR, 0)
            end
        end
        -- which way it goes: an arrow every S.WAY_ARROW_EVERY on the screen, at least one in the middle
        if w.next and long > 0 then
            local count = math.max(1, math.min(S.WAY_ARROWS, math.floor(long * s / S.WAY_ARROW_EVERY)))
            local k, gone = 1, 0
            for i = 1, #p - 3, 2 do
                local dx, dy = p[i + 2] - p[i], p[i + 3] - p[i + 1]
                local d = math.sqrt(dx * dx + dy * dy)
                while k <= count and d > 0 and long * (k - 0.5) / count <= gone + d do
                    local t = (long * (k - 0.5) / count - gone) / d
                    a = a + 1
                    local r = v.arrows[a]
                    if not r then
                        r = v.canvas:CreateTexture(nil, "OVERLAY", nil, 3)
                        r:SetTexture(MAP_ARROW)
                        r:SetSize(S.WAY_ARROW, S.WAY_ARROW)
                        v.arrows[a] = r
                    end
                    r:ClearAllPoints()
                    r:SetPoint("CENTER", v.canvas, "TOPLEFT", (p[i] + dx * t) * s, -(p[i + 1] + dy * t) * s)
                    if r.SetRotation then r:SetRotation(math.atan2(-dx, -dy)) end
                    r:Show()
                    k = k + 1
                end
                gone = gone + d
            end
        end
    end
    for i = n + 1, #v.lines do v.lines[i]:Hide() end
    for i = a + 1, #v.arrows do v.arrows[i]:Hide() end
end

-- The marks' places (p.mx, p.my, from the map's upper left corner) on a map mw x mh: their own, marks too near to
-- each other pushed apart so none hides another; never further than S.SHIFT of its size from its own place.
local function spreadMarks(v, mw, mh)
    local list = {}
    for _, p in ipairs(v.spots) do
        if p.x then
            p.mx, p.my = p.x / 100 * mw, p.y / 100 * mh
            list[#list + 1] = p
        end
    end
    for _ = 1, S.ROUNDS do
        local moved = false
        for i = 1, #list - 1 do
            local a = list[i]
            for j = i + 1, #list do
                local b = list[j]
                local dx, dy = b.mx - a.mx, b.my - a.my
                local dist, want = math.sqrt(dx * dx + dy * dy), (a.size + b.size) / 2 * S.SPREAD
                if dist < want - 0.5 then
                    local push = (want - dist) / 2
                    if dist < 0.01 then
                        dx, dy = push, 0   -- at one place: side by side
                    else
                        dx, dy = dx / dist * push, dy / dist * push
                    end
                    a.mx, a.my, b.mx, b.my = a.mx - dx, a.my - dy, b.mx + dx, b.my + dy
                    moved = true
                end
            end
        end
        for _, p in ipairs(list) do
            local x, y = p.x / 100 * mw, p.y / 100 * mh
            local dx, dy = p.mx - x, p.my - y
            local far, most = math.sqrt(dx * dx + dy * dy), p.size * S.SHIFT
            if far > most then p.mx, p.my = x + dx / far * most, y + dy / far * most end
        end
        if not moved then break end
    end
end

-- The entrance's word beside its mark p (at x, y in the room rw wide): right of it, left where the room ends or a boss
-- stands.
local function placeWord(v, p, x, y, rw)
    local half, w = p.size / 2, p.word:GetStringWidth() + S.LABEL_GAP + 2 * S.PLATE_PAD
    local function free(from, to)
        if from < 0 or to > rw then return false end
        for _, o in ipairs(v.spots) do
            if o ~= p and o.x then
                local ox, oy = o.mx + v.ox, o.my + v.oy
                if math.abs(oy - y) < o.size / 2 + 6 and ox + o.size / 2 > from and ox - o.size / 2 < to then return false end
            end
        end
        return true
    end
    local left = not free(x + half, x + half + w) and free(x - half - w, x - half)
    p.word:ClearAllPoints()
    if left then
        p.word:SetPoint("RIGHT", p, "LEFT", -S.LABEL_GAP, 0)
    else
        p.word:SetPoint("LEFT", p, "RIGHT", S.LABEL_GAP, 0)
    end
end

local function placeMarks(v, rw, rh)
    for _, p in ipairs(v.spots) do
        if p.x then
            local x, y, half = p.mx + v.ox, p.my + v.oy, p.size / 2
            -- a mark in sight stands whole in the room, one out of sight leaves with the map
            if x >= 0 and x <= rw and half * 2 < rw then x = math.max(half, math.min(rw - half, x)) end
            if y >= 0 and y <= rh and half * 2 < rh then y = math.max(half, math.min(rh - half, y)) end
            p:ClearAllPoints()
            p:SetPoint("CENTER", v.marks, "TOPLEFT", x - v.ox, v.oy - y)
            if p.kind == "entrance" then placeWord(v, p, x, y, rw) end
        end
    end
end

local function placePlayer(v)
    local me, p = v.me, v.player
    if not me then return end
    if not (p and v.art and v.scale) then return me:Hide() end
    me:ClearAllPoints()
    me:SetPoint("CENTER", v.marks, "TOPLEFT", p.x * v.scale, -p.y * v.scale)
    local d = math.max(S.DOT + 2 * S.DOT_RIM, 2 * (p.r or 0) * v.scale)
    me.circle:SetSize(d, d)
    me:Show()
end

-- The offset o of a map size long in a room so long: never past the map's edge, a smaller one centred.
local function clamp(o, size, room)
    if size <= room then return (room - size) / 2 end
    return math.max(room - size, math.min(0, o))
end

-- Places the map at its zoom and offset (kept inside the map's edges) and the marks over it.
function V.Layout(v)
    local art = v.art
    if not art then
        placeWay(v, 1)   -- none (fillWay): the last map's lines go
        placeNames(v, 1)
        return placePlayer(v)
    end
    local rw, rh = roomOf(v)
    local fit = math.min(rw / art.w, rh / art.h)
    local s = fit * v.zoom
    local mw, mh = art.w * s, art.h * s
    v.ox, v.oy = clamp(v.ox, mw, rw), clamp(v.oy, mh, rh)
    v.canvas:ClearAllPoints()
    v.canvas:SetPoint("TOPLEFT", v.clip, "TOPLEFT", v.ox, -v.oy)
    v.canvas:SetSize(mw, mh)
    -- a drag only moves the canvas; the tiles and the marks' spread change with the scale
    if v.scale ~= s or v.dirty then
        placeTiles(v, art, s)
        placeWay(v, s)
        placeNames(v, s)
        spreadMarks(v, mw, mh)
        v.dirty = nil
    end
    v.scale = s
    if v.pin.x then
        v.pin:ClearAllPoints()
        v.pin:SetPoint("CENTER", v.canvas, "TOPLEFT", v.pin.x * mw, -v.pin.y * mh)
    end
    placeMarks(v, rw, rh)
    placePlayer(v)
end

---------------------------------------------------------------------------
-- The marks: bosses and the entrance
---------------------------------------------------------------------------
local function sizeOf(v, what) return v.opts.small and S.SMALL[what] or S[what] end

-- The cursor from the map room's upper left corner.
local function cursor(v)
    local x, y = GetCursorPosition()
    local sc = v.clip:GetEffectiveScale()
    sc = sc > 0 and sc or 1
    local left, top = v.clip:GetLeft() or 0, v.clip:GetTop() or 0
    return (x or 0) / sc - left, top - (y or 0) / sc
end

-- A drag moves the map, also one that begins on a mark (v.moved: further than a click).
local function startDrag(v, button)
    if button ~= "LeftButton" or not v.art then return end
    local sx, sy = cursor(v)
    local ox, oy = v.ox, v.oy
    v.moved = false
    v.clip:SetScript("OnUpdate", ns.Perf.Wrap("OnUpdate Journal map drag", function()
        local x, y = cursor(v)
        if not v.moved and math.abs(x - sx) < S.CLICK and math.abs(y - sy) < S.CLICK then return end
        if not v.moved then
            v.moved = true
            V.SetFollow(v, false)
        end
        v.ox, v.oy = ox + (x - sx), oy + (y - sy)
        V.Layout(v)
    end))
end
local function stopDrag(v) v.clip:SetScript("OnUpdate", nil) end

-- The ring of the boss mark p: gold, bright for the next boss and under the mouse, grey once killed (W.DimPortrait).
local function paintRing(p, over)
    if not p.port then return end
    W.DimPortrait(p.port, p.killed)
    local c = over and S.OVER or p.isNext and S.NEXT_COLOR or nil
    if c then p.port.ring:SetVertexColor(c[1], c[2], c[3], 1) end
end

-- The mark i of view v (a boss or the entrance), made on first use. A frame, not a button: it hands a drag on.
local function markOf(v, i)
    local p = v.spots[i]
    if p then return p end
    p = CreateFrame("Frame", nil, v.marks)
    p.back = p:CreateTexture(nil, "BACKGROUND")   -- the dark rim, the next boss's gold glow
    p.back:SetPoint("CENTER")
    p.back:SetTexture(W.DISC)
    p.back:Hide()
    p.icon = p:CreateTexture(nil, "OVERLAY")
    p.icon:SetAllPoints()
    p:EnableMouse(true)
    p:SetScript("OnMouseDown", function(_, button) startDrag(v, button) end)
    p:SetScript("OnMouseUp", function(_, button)
        stopDrag(v)
        if button == "LeftButton" and not v.moved and p.to then
            GameTooltip:Hide()
            V.Pass(v, p)
        elseif button == "LeftButton" and not v.moved and p.boss and ns.ShowDungeonBoss then
            GameTooltip:Hide()
            ns.ShowDungeonBoss(p.boss[1], p.boss[2])
        elseif button == "RightButton" and p.boss then
            GameTooltip:Hide()
            ns.BossMarks.Toggle(p.boss[1], p.boss[2])
        end
    end)
    p.SetOver = paintRing   -- W.Tooltip tells it
    v.spots[i] = p
    return p
end

-- The mark p over the others: level (its portrait's frames with it).
local function raise(v, p, level)
    local l = v.marks:GetFrameLevel() + level
    p:SetFrameLevel(l)
    if p.port then
        p.port:SetFrameLevel(l + 1)
        p.port.top:SetFrameLevel(l + 3)
    end
end

-- The game's skull mark at the upper right corner of the boss mark p, over its portrait; gone without a mark.
local function markWanted(p, on)
    p.wanted = on
    if not (on or p.skull) then return end
    if not p.skull then
        p.skull = CreateFrame("Frame", nil, p)
        p.skull.tex = p.skull:CreateTexture(nil, "OVERLAY")
        p.skull.tex:SetAllPoints()
        p.skull.tex:SetTexture(ns.BossMarks.FILE)
        p.skull:SetPoint("CENTER", p, "TOPRIGHT", -S.WANTED_IN, -S.WANTED_IN)
    end
    p.skull:SetShown(on)
    if not on then return end
    local size = math.floor(p.size * S.WANTED + 0.5)
    p.skull:SetSize(size, size)
    p.skull:SetFrameLevel(p:GetFrameLevel() + 5)
    p.skull.tex:SetDesaturated(p.killed)
end

-- The boss mark p's own marks (F-351), over its portrait (under the skull of a mark to kill, at another corner): its
-- number n in the game's order on a bubble at the lower right corner (nil: none), its level lv above it (St. 25, the
-- colour against the own level; nil: none) and the green check at the lower left corner once killed. Called after
-- raise(): the marks stand a few levels above p.
local function fillBadges(v, p, n, lv)
    local o = p.over
    if not o then
        o = CreateFrame("Frame", nil, p)
        o:SetAllPoints()
        o.edge = o:CreateTexture(nil, "BORDER")
        o.edge:SetTexture(W.DISC)
        o.edge:SetVertexColor(S.BADGE_EDGE[1], S.BADGE_EDGE[2], S.BADGE_EDGE[3], 1)
        o.bg = o:CreateTexture(nil, "ARTWORK")
        o.bg:SetTexture(W.DISC)
        o.bg:SetVertexColor(S.BADGE_BG[1], S.BADGE_BG[2], S.BADGE_BG[3], S.BADGE_BG[4])
        o.bg:SetPoint("CENTER", p, "BOTTOMRIGHT", -S.BADGE_IN, S.BADGE_IN)
        o.edge:SetPoint("CENTER", o.bg, "CENTER")
        o.num = W.Text(o, S.NUM_FONT)
        o.num:SetJustifyH("CENTER")
        o.num:SetPoint("CENTER", o.bg, "CENTER")
        o.level = W.Text(o, S.NUM_FONT)
        o.level:SetJustifyH("CENTER")
        o.level:SetPoint("BOTTOM", p, "TOP", 0, S.LEVEL_GAP)
        o.plate = o:CreateTexture(nil, "BACKGROUND")
        o.plate:SetColorTexture(S.PLATE[1], S.PLATE[2], S.PLATE[3], S.PLATE[4])
        o.plate:SetPoint("TOPLEFT", o.level, "TOPLEFT", -S.LEVEL_PAD, S.LEVEL_PAD)
        o.plate:SetPoint("BOTTOMRIGHT", o.level, "BOTTOMRIGHT", S.LEVEL_PAD, -S.LEVEL_PAD)
        o.done = o:CreateTexture(nil, "OVERLAY")
        o.done:SetTexture(S.DONE_TEX)
        o.done:SetPoint("CENTER", p, "BOTTOMLEFT", S.DONE_IN, S.DONE_IN)
        p.over = o
    end
    o:SetFrameLevel(p:GetFrameLevel() + 4)
    o.n, o.lv = n, lv
    if n then
        local h = sizeOf(v, "BADGE")
        o.num:SetText(tostring(n))
        local w = math.max(h, math.ceil(o.num:GetStringWidth() or 0) + 2 * S.BADGE_PAD)
        o.bg:SetSize(w, h)
        o.edge:SetSize(w + 2 * S.BADGE_RIM, h + 2 * S.BADGE_RIM)
    end
    o.num:SetShown(n ~= nil)
    o.bg:SetShown(n ~= nil)
    o.edge:SetShown(n ~= nil)
    local text, c = ns.Dungeons.BossLevelText(lv)
    if text then
        o.level:SetText(text)
        o.level:SetTextColor(c[1], c[2], c[3])
    end
    o.level:SetShown(text ~= nil)
    o.plate:SetShown(text ~= nil)
    local size = math.floor(p.size * S.DONE + 0.5)
    o.done:SetSize(size, size)
    o.done:SetShown(p.killed and true or false)
    o:Show()
end

-- The mark p as a boss's portrait (npc nil: the skull in the ring): killed grey, the next one larger in a gold glow.
local function fillPortrait(v, p, npc)
    p.size = sizeOf(v, p.isNext and "NEXT" or "BOSS")
    if not p.port then
        p.port = W.Portrait(p, p.size)
        p.port:SetPoint("CENTER")
    end
    p.port:SetSize(p.size, p.size)
    p.port.skull:SetSize(math.floor(p.size / 2), math.floor(p.size / 2))
    p.port:Show()   -- shown first: a hidden model frame loses its creature (W.Portrait)
    W.SetPortrait(p.port, npc)
    paintRing(p)
    local c, rim = p.isNext and S.NEXT_COLOR or S.RIM_COLOR, p.isNext and S.GLOW or S.RIM
    p.back:SetVertexColor(c[1], c[2], c[3], p.isNext and S.GLOW_A or c[4])
    p.back:SetSize(p.size + 2 * rim, p.size + 2 * rim)
    p.back:Show()
    p.icon:Hide()
end

-- The mark p as a plain picture.
local function fillIcon(p, size)
    p.size = size
    if p.port then p.port:Hide() end
    p.back:Hide()
    p.icon:Show()
end

-- The next boss of dkey's order, { i, name }, as the dungeon bar's list says it: the first one alive (with marks the
-- first marked one), with or without a spot on the map. Nil without a known run order or with all (marked) ones killed.
function V.NextBoss(dkey)
    if not (dkey and ns.Runs.Encounters(dkey)) then return nil end
    for _, b in ipairs((ns.DungeonBar.Bosses(dkey)) or {}) do
        if b.next then return b end
    end
end

-- The pieces of key dkey's way that lead to boss n: from the last one before it in the way's order that is dead, or from
-- where the way begins (a gap of more than S.WAY_GAP yards: another wing); { [piece] = true }. The way's order need not be
-- the boss list's, so a piece may pass a boss who is still alive.
local function wayTo(tm, dkey, n)
    local list, last = {}, nil
    for _, w in ipairs(tm.ways) do
        if w.key == dkey then
            list[#list + 1] = w
            if w.n == n then last = #list end
        end
    end
    local function apart(a, b)
        local ax, ay = ns.PosFloor.ToWorld(tm.floors[a.floor], a.pts[#a.pts - 1], a.pts[#a.pts])
        local bx, by = ns.PosFloor.ToWorld(tm.floors[b.floor], b.pts[1], b.pts[2])
        return ax and bx and (ax - bx) ^ 2 + (ay - by) ^ 2 > S.WAY_GAP ^ 2
    end
    -- by stretches: one may lie in pieces on several maps (w.leg), in a row in the list
    local out, after = {}, nil
    local i = last or 0
    while i >= 1 do
        local leg = { list[i] }
        while list[i].leg and list[i - 1] and list[i - 1].leg == list[i].leg do
            i = i - 1
            leg[#leg + 1] = list[i]
        end
        local w = leg[1]
        -- only as far as the stretches hang together; its own in a row always
        if after and not (w.n == n and after[1].n == n) then
            local joined = false
            for _, a in ipairs(leg) do
                for _, b in ipairs(after) do joined = joined or not apart(a, b) end
            end
            if not joined or w.n ~= n and w.n > 0 and ns.Runs.Killed(dkey, w.n) then break end
        end
        for _, p in ipairs(leg) do out[p] = true end
        after, i = leg, i - 1
    end
    return out
end

-- The way on floor fi for key dkey (the setting dungeonmap.way): all of it, the pieces to the next boss for the last ones
-- drawn (v.way, placed by placeWay).
local function fillWay(v, tm, fi, dkey)
    v.way = {}
    local mode = ns.Get("dungeonmap.way")
    if not tm or mode == "off" or not v.canvas.CreateLine then return end
    local first = V.NextBoss(dkey)
    local to, gold = first and wayTo(tm, dkey, first.i) or {}, {}
    for _, w in ipairs(tm.ways) do
        if w.floor == fi and w.key == dkey then
            if to[w] then
                gold[#gold + 1] = { pts = w.pts, next = true }
            elseif mode ~= "next" then
                v.way[#v.way + 1] = { pts = w.pts }
            end
        end
    end
    for _, w in ipairs(gold) do v.way[#v.way + 1] = w end
end

-- The marks of floor fi of the tile map tm for key dkey: the bosses (those of a sibling wing say whose they are), the
-- entrance and the passages to other floors.
local function fillSpots(v, tm, fi, dkey)
    local n = 0
    local portraits = ns.Get("dungeonmap.portraits") ~= false
    local first = tm and V.NextBoss(dkey)
    for _, s in ipairs(tm and tm.spots or {}) do
        if s.floor == fi then
            n = n + 1
            local p = markOf(v, n)
            local fact = s.key and ns.Runs.Fact(s.key)
            local name = fact and type(fact.order) == "table" and fact.order[s.n] or nil
            local killed = fact and ns.Runs.Killed(s.key, s.n) or false
            p.x, p.y, p.kind, p.title = s.x, s.y, "boss", name or MTEXT.boss
            p.killed, p.isNext = killed, first ~= nil and s.key == dkey and s.n == first.i
            p.boss, p.to = name and { s.key, s.n } or nil, nil
            if portraits then
                fillPortrait(v, p, name and ns.Dungeons.BossNpc(s.key, name) or nil)
            else
                fillIcon(p, D.MAP.SPOT)
                p.icon:SetTexture(SKULL)
                p.icon:SetTexCoord(0, 1, 0, 1)   -- the mark may have been the entrance, an atlas
                p.icon:SetDesaturated(killed)
                p.icon:SetAlpha(killed and T.DBOSS.DIM_ALPHA or 1)
            end
            raise(v, p, killed and 1 or p.isNext and 11 or 6)
            local wanted = p.boss ~= nil and ns.BossMarks.Has(s.key, s.n)
            markWanted(p, wanted)
            local lv = s.key and s.n and ns.Dungeons.BossLevel(s.key, s.n) or nil
            fillBadges(v, p, s.key and s.n or nil, lv)
            local lines = {}
            if fact and s.key ~= dkey and ns.Dungeons and ns.Dungeons.Name then lines[#lines + 1] = ns.Dungeons.Name(fact) end
            if lv then lines[#lines + 1] = MTEXT.level:format(lv < 0 and "??" or tostring(lv)) end
            if killed then lines[#lines + 1] = MTEXT.killed end
            if p.isNext then lines[#lines + 1] = MTEXT.nextBoss end
            if wanted then lines[#lines + 1] = MTEXT.marked end
            lines[#lines + 1] = SPOT_TIP[s.src] or MTEXT.spot
            if p.boss then lines[#lines + 1] = wanted and MTEXT.unmarkTip or MTEXT.markTip end
            p.tip = table.concat(lines, "\n")
            W.Tooltip(p, p.title, p.tip)
            if p.word then p.word:Hide() p.plate:Hide() end
            p:SetSize(p.size, p.size)
            p:Show()
        end
    end
    local e = tm and tm.ent
    if e and e.floor == fi then
        n = n + 1
        local p = markOf(v, n)
        p.x, p.y, p.kind, p.title, p.tip = e.x, e.y, "entrance", MTEXT.entrance, MTEXT.entranceTip
        p.killed, p.isNext, p.boss, p.to = false, false, nil, nil
        markWanted(p, false)
        if p.over then p.over:Hide() end
        fillIcon(p, sizeOf(v, "ENTRANCE"))
        if W.HasAtlas(ENTRANCE_ATLAS) then
            p.icon:SetAtlas(ENTRANCE_ATLAS)
        else
            p.icon:SetTexture(ENTRANCE_FILE)
            p.icon:SetTexCoord(0, 1, 0, 1)
        end
        p.icon:SetDesaturated(false)
        p.icon:SetAlpha(1)
        if not p.word then
            p.word = W.Text(p, T.FONT.title)
            p.word:SetText(MTEXT.entrance)
            p.plate = p:CreateTexture(nil, "BACKGROUND")
            p.plate:SetColorTexture(S.PLATE[1], S.PLATE[2], S.PLATE[3], S.PLATE[4])
            p.plate:SetPoint("TOPLEFT", p.word, "TOPLEFT", -S.PLATE_PAD, S.PLATE_PAD)
            p.plate:SetPoint("BOTTOMRIGHT", p.word, "BOTTOMRIGHT", S.PLATE_PAD, -S.PLATE_PAD)
        end
        p.word:Show()
        p.plate:Show()
        raise(v, p, 5)
        W.Tooltip(p, p.title, p.tip)
        p:SetSize(p.size, p.size)
        p:Show()
    end
    -- the floor the next boss is on, when it is another one: its door glows
    local goal
    for _, x in ipairs(tm and first and tm.spots or {}) do
        if x.key == dkey and x.n == first.i and x.floor ~= fi then goal = x.floor end
    end
    for _, k in ipairs(tm and tm.links or {}) do
        if k.floor == fi then
            n = n + 1
            local p = markOf(v, n)
            local name = tm.floors[k.to].name
            if name == "" then name = MTEXT.floor:format(k.to, #tm.floors) end
            p.x, p.y, p.kind, p.to, p.title = k.x, k.y, "passage", k.to, MTEXT.to:format(name)
            p.lead = goal == k.to
            p.tip = (p.lead and MTEXT.lead .. "\n" or "") .. MTEXT.passage
            p.killed, p.isNext, p.boss = false, false, nil
            markWanted(p, false)
            if p.over then p.over:Hide() end
            fillIcon(p, sizeOf(v, "PASSAGE"))
            p.icon:SetTexture(DOOR)
            p.icon:SetTexCoord(0, 1, 0, 1)
            p.icon:SetDesaturated(false)
            p.icon:SetAlpha(1)
            local c, rim = p.lead and S.NEXT_COLOR or S.PLATE, p.lead and S.GLOW or S.RIM
            p.back:SetVertexColor(c[1], c[2], c[3], p.lead and S.GLOW_A or c[4])
            p.back:SetSize(p.size + 2 * rim, p.size + 2 * rim)
            p.back:Show()
            if p.word then p.word:Hide() p.plate:Hide() end
            raise(v, p, 4)
            W.Tooltip(p, p.title, p.tip)
            p:SetSize(p.size, p.size)
            p:Show()
        end
    end
    for i = n + 1, #v.spots do
        v.spots[i].x = nil
        v.spots[i]:Hide()
    end
end

---------------------------------------------------------------------------
-- The view
---------------------------------------------------------------------------
-- The ground of a tile map on the room: the client's parchment, shaded; plain dark brown where the client lacks it.
local function buildGround(v)
    v.ground = v.clip:CreateTexture(nil, "BACKGROUND")
    v.ground:SetAllPoints()
    if GetFileIDFromPath and GetFileIDFromPath(S.GROUND) == nil then
        v.ground:SetColorTexture(S.GROUND_BG[1], S.GROUND_BG[2], S.GROUND_BG[3], 1)
    else
        v.ground:SetTexture(S.GROUND)
        v.ground:SetVertexColor(S.GROUND_TINT[1], S.GROUND_TINT[2], S.GROUND_TINT[3], 1)
    end
    -- behind a drawn map: the dark its torn parchment ends in
    v.desk = v.clip:CreateTexture(nil, "BACKGROUND", nil, 1)
    v.desk:SetAllPoints()
    v.desk:SetColorTexture(S.DESK[1], S.DESK[2], S.DESK[3], 1)
    -- the border darkens towards the edge, over the tiles and under the marks
    v.shade = CreateFrame("Frame", nil, v.clip)
    v.shade:SetAllPoints()
    v.shade:SetFrameLevel(v.canvas:GetFrameLevel() + 1)
    if not CreateColor then return end
    local dark, clear = CreateColor(0, 0, 0, S.SHADE_A), CreateColor(0, 0, 0, 0)
    local function edge(a, b, across, from, to)
        local t = v.shade:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(1, 1, 1, 1)
        t:SetPoint(a)
        t:SetPoint(b)
        if across then t:SetWidth(S.SHADE) else t:SetHeight(S.SHADE) end
        if not (t.SetGradient and pcall(t.SetGradient, t, across and "HORIZONTAL" or "VERTICAL", from, to)) then t:Hide() end
    end
    edge("TOPLEFT", "BOTTOMLEFT", true, dark, clear)
    edge("TOPRIGHT", "BOTTOMRIGHT", true, clear, dark)
    edge("TOPLEFT", "TOPRIGHT", false, clear, dark)       -- VERTICAL runs upwards
    edge("BOTTOMLEFT", "BOTTOMRIGHT", false, dark, clear)
end

-- The floor row: the arrows and the floor's name after them (opts.small: between them), the hint at its right end
-- (low: under the map).
local function buildBar(v, low)
    local M = D.MAP
    local function step(by)
        return function()
            V.SetFollow(v, false)
            V.Show(v, v.key, v.floor + by)
        end
    end
    v.prev = W.ArrowButton(v, "left", M.ARROW, step(-1))
    v.prev:SetPoint("TOPLEFT", 0, -(M.BAR_H - M.ARROW) / 2)
    W.Tooltip(v.prev, MTEXT.prev)
    v.label = W.Text(v, T.FONT.title, not v.opts.small and S.LABEL_W or nil)
    v.next = W.ArrowButton(v, "right", M.ARROW, step(1))
    W.Tooltip(v.next, MTEXT.next)
    if v.opts.small then
        v.next:SetPoint("TOPRIGHT", 0, -(M.BAR_H - M.ARROW) / 2)
        v.label:SetPoint("LEFT", v.prev, "RIGHT", M.GAP, 0)
        v.label:SetPoint("RIGHT", v.next, "LEFT", -M.GAP, 0)
        v.label:SetJustifyH("CENTER")
    else
        v.next:SetPoint("LEFT", v.prev, "RIGHT", M.GAP, 0)
    end
    v.hint = W.Text(v, T.FONT.hint, not low and M.HINT_W or nil)
    v.hint:SetText(MTEXT.hint)
    v.tools = CreateFrame("Frame", nil, v)
    v.tools:SetSize(1, low and v.opts.small and S.STATUS_H or M.BAR_H)
    if low then
        v.hint:SetPoint("BOTTOMLEFT", T.LAYOUT.TEXT_X, 2)
        v.hint:SetPoint("RIGHT", v, "BOTTOMRIGHT", -T.LAYOUT.TEXT_X, 8)
    else
        v.hint:SetPoint("TOPRIGHT", -T.LAYOUT.TEXT_X, -(M.BAR_H - 12) / 2)
        v.hint:SetJustifyH("RIGHT")
    end
    v.tools:SetPoint(v.opts.small and "BOTTOMRIGHT" or "TOPRIGHT", 0, 0)
    if not v.opts.bar then
        v.prev:Hide()
        v.next:Hide()
        v.label:Hide()
    end
end

-- A new map view on parent (the caller anchors and shows it); opts: see the top of the file.
function V.New(parent, opts)
    local M = D.MAP
    local v = CreateFrame("Frame", nil, parent)
    v.opts = opts or {}
    local low = v.opts.small or v.opts.chips or not v.opts.bar
    buildBar(v, low)
    v.inset = W.Inset(v)
    v.inset:SetPoint("TOPLEFT", 0, v.opts.bar and -(M.BAR_H + M.GAP) or 0)
    v.inset:SetPoint("BOTTOMRIGHT", 0, low and S.STATUS_H or 0)
    v.clip = CreateFrame("Frame", nil, v.inset)
    v.clip:SetPoint("TOPLEFT", 3, -3)
    v.clip:SetPoint("BOTTOMRIGHT", -3, 3)
    if v.clip.SetClipsChildren then v.clip:SetClipsChildren(true) end
    v.canvas = CreateFrame("Frame", nil, v.clip)
    -- the last column and row of tiles reach past the map's edge
    if v.canvas.SetClipsChildren then v.canvas:SetClipsChildren(true) end
    buildGround(v)
    -- the marks' layer lies on the canvas but does not cut them at the map's edge
    v.marks = CreateFrame("Frame", nil, v.clip)
    v.marks:SetAllPoints(v.canvas)
    v.marks:SetFrameLevel(v.canvas:GetFrameLevel() + 2)
    v.tiles = {}
    v.spots = {}
    v.lines, v.arrows = {}, {}   -- the way (placeWay)
    v.names = {}                 -- the words on a drawn map (placeNames)
    v.pin = v.canvas:CreateTexture(nil, "OVERLAY")
    v.pin:SetTexture(MAP_ARROW)
    v.pin:SetSize(M.PIN, M.PIN)
    v.pin:Hide()
    v.none = W.Text(v.clip, T.FONT.dim, not v.opts.small and 400 or nil, true)
    v.none:SetPoint("CENTER")
    if v.opts.small then
        v.none:SetPoint("LEFT", T.LAYOUT.TEXT_X, 0)
        v.none:SetPoint("RIGHT", -T.LAYOUT.TEXT_X, 0)
    end
    v.none:SetJustifyH("CENTER")
    v.none:SetText(MTEXT.none)
    v.floor, v.zoom, v.ox, v.oy, v.follow = 1, 1, 0, 0, false
    -- the wheel zooms at the cursor, a drag moves the map
    v.clip:EnableMouse(true)
    v.clip:EnableMouseWheel(true)
    v.clip:SetScript("OnMouseWheel", function(_, delta)
        if not v.art then return end
        local old = v.zoom
        v.zoom = math.max(1, math.min(M.ZOOM_MAX, v.zoom * (delta > 0 and M.WHEEL or 1 / M.WHEEL)))
        local cx, cy = cursor(v)
        local k = v.zoom / old
        v.ox, v.oy = cx - (cx - v.ox) * k, cy - (cy - v.oy) * k
        V.Layout(v)
    end)
    v.clip:SetScript("OnMouseDown", function(_, button) startDrag(v, button) end)
    v.clip:SetScript("OnMouseUp", function() stopDrag(v) end)
    v.clip:SetScript("OnHide", function() stopDrag(v) end)
    v.clip:SetScript("OnSizeChanged", function() V.Layout(v) end)
    views[#views + 1] = v
    return v
end

-- The marked bosses of dkey in a line (F-294): how many are dead and which one is next; nil without marks.
local function goalText(dkey)
    if not dkey then return nil end
    local dead, n = ns.BossMarks.Count(dkey)
    if n == 0 then return nil end
    if dead == n then return MTEXT.goalDone:format(n) end
    for _, b in ipairs((ns.DungeonBar.Bosses(dkey)) or {}) do
        if b.next then return MTEXT.goal:format(dead, n, b.name) end
    end
end

-- The line of v: the position's status, the marked bosses, the hint.
local function showStatus(v)
    v.hint:SetText(v.status or goalText(v.key) or v.hintText or MTEXT.hint)
end

function V.SetStatus(v, text)
    v.status = text
    showStatus(v)
end

function V.SetFollow(v, on)
    on = on and true or false
    if v.follow == on then return end
    v.follow = on
    if v.OnFollow then v.OnFollow(v, on) end
end

function V.Center(v, px, py)
    if not (v.art and v.scale) then return end
    local rw, rh = roomOf(v)
    local mw, mh = v.art.w * v.scale, v.art.h * v.scale
    local ox, oy = clamp(rw / 2 - px * v.scale, mw, rw), clamp(rh / 2 - py * v.scale, mh, rh)
    if math.abs(ox - v.ox) < 0.5 and math.abs(oy - v.oy) < 0.5 then return end
    v.ox, v.oy = ox, oy
    V.Layout(v)
end

-- Through the door p (a mark): the map opens at its floor, zoomed as it was, with the place one comes out in its middle:
-- the door back that lies nearest to p in the world, else p's own place.
function V.Pass(v, p)
    local tm, from, to, zoom = v.tileMap, v.floor, p.to, v.zoom
    if not tm or not tm.floors[to] then return end
    local F, a, b = ns.PosFloor, tm.floors[from], tm.floors[to]
    local wx, wy = F.ToWorld(a, p.x / 100 * a.w, p.y / 100 * a.h)
    V.SetFollow(v, false)
    V.Show(v, v.key, to)
    if v.floor ~= to or not v.art then return end
    v.zoom = zoom
    V.Layout(v)
    local px, py, near
    for _, k in ipairs(tm.links) do
        if k.floor == to and k.to == from then
            local x, y = k.x / 100 * b.w, k.y / 100 * b.h
            local kx, ky = F.ToWorld(b, x, y)
            local d = wx and kx and (kx - wx) ^ 2 + (ky - wy) ^ 2 or 0
            if not near or d < near then px, py, near = x, y, d end
        end
    end
    if not px and wx then px, py = F.ToFloor(b, wx, wy) end
    if px then V.Center(v, px, py) end
end

-- The own point of v: a dot with a dark rim in a faint circle, the wedge around it, over the marks.
local function buildPlayer(v)
    local me = CreateFrame("Frame", nil, v.marks)
    me:SetSize(S.DOT, S.DOT)
    me:SetFrameLevel(v.marks:GetFrameLevel() + 20)
    local function disc(layer, size)
        local t = me:CreateTexture(nil, layer)
        t:SetTexture(W.DISC)
        t:SetPoint("CENTER")
        t:SetSize(size, size)
        return t
    end
    me.circle = disc("BACKGROUND", S.DOT)
    me.rim = disc("ARTWORK", S.DOT + 2 * S.DOT_RIM)
    me.rim:SetVertexColor(0, 0, 0, 0.8)
    me.dot = disc("OVERLAY", S.DOT)
    me.wedge = me:CreateTexture(nil, "ARTWORK")
    me.wedge:SetTexture(WEDGE)
    me.wedge:SetPoint("CENTER")
    me.wedge:SetSize(S.WEDGE, S.WEDGE)
    me.wedge:Hide()
    -- the mouse finds it for the tooltip; a click or a drag goes to what lies under it
    if me.SetMouseClickEnabled then
        me:EnableMouse(true)
        me:SetMouseClickEnabled(false)
    end
    v.me = me
    return me
end

function V.SetPlayer(v, p)
    v.player = p
    if p then
        local me = v.me or buildPlayer(v)
        local c = p.color or GOLD
        local r, g, b = c.r or c[1], c.g or c[2], c.b or c[3]
        me.dot:SetVertexColor(r, g, b, 1)
        me.circle:SetVertexColor(r, g, b, S.CIRCLE)
        me:SetAlpha(p.live == false and S.PALE or 1)
        local turn = me.wedge.SetRotation and p.turn
        me.wedge:SetShown(turn and true or false)
        if turn then
            me.wedge:SetVertexColor(r, g, b, 1)
            me.wedge:SetRotation(turn)
        end
    end
    placePlayer(v)
end

-- The floors of a dungeon or raid key: the facts' maps, else the ones learned inside (Runs.lua), or
-- an empty list.
function V.Floors(dkey)
    local f = dkey and ns.Runs.Fact(dkey)
    if f and type(f.maps) == "table" and #f.maps > 0 then return f.maps end
    return f and ns.Runs.Floors(f.inst) or {}
end

-- Whether the client keeps the map from addons now (Enum.AddOnRestrictionType.Map, 4; on in instances since
-- the game update of 2026-12-05, self-test 2026-12-09; D-210).
local function mapLocked()
    local E = _G.Enum and Enum.AddOnRestrictionType
    return ns.AddOnRestricted(E and E.Map or 4)
end

-- Whether the character stands in the instance of key (one of the keys of its map, D-106).
function V.StandsIn(key)
    if not (key and ns.Runs and ns.Runs.Here) then return false end
    local k, _, keys = ns.Runs.Here()
    if k == key then return true end
    for _, x in ipairs(keys or {}) do
        if x == key then return true end
    end
    return false
end

-- Whether the client has the art of any of these floors (uiMap ids).
local function anyArt(floors)
    for _, id in ipairs(floors) do
        if floorArt(id) then return true end
    end
    return false
end

function V.Has(key)
    return V.TileMap(key) ~= nil or anyArt(V.Floors(key))
end

-- Whether a floor of the map v shows has its place in the world.
function V.HasPlace(v)
    for _, fl in ipairs(v.tileMap and v.tileMap.floors or {}) do
        if fl.s then return true end
    end
    return false
end

-- Fills view v with key's floor (nil: the one it stands on; another instance starts on its first floor, zoomed out; a tile map on
-- the floor of the key's first boss). The client's own art of the floors wins; without it the tile map of
-- Data/DungeonMaps.lua (F-270, D-202); without both the texts "no map" or "not known yet".
function V.Show(v, key, floor)
    local floors = V.Floors(key)
    local tm = not anyArt(floors) and V.TileMap(key) or nil
    if v.key ~= key then v.key, v.floor, v.zoom, v.ox, v.oy = key, tm and startFloor(tm, key) or 1, 1, 0, 0 end
    if floor then v.floor = floor end
    -- the other set of floors (dungeonmap.style): it opens anew
    if tm and v.tileMap and v.tileMap ~= tm and v.tileMap.inst == tm.inst and not floor then v.floor = startFloor(tm, key) end
    local count = tm and #tm.floors or #floors
    v.floor = math.max(1, math.min(count, v.floor))
    v.tileMap = tm
    local uiMap = not tm and floors[v.floor] or nil
    local place = tm and ("tiles:" .. tm.inst .. ":" .. v.floor) or uiMap
    -- another floor starts zoomed out; a map that follows the player keeps its zoom on the way
    if v.place ~= place and not v.follow then v.zoom, v.ox, v.oy = 1, 0, 0 end
    v.place, v.uiMap = place, uiMap
    local art
    local name = ""
    if tm then
        local fl = tm.floors[v.floor]
        name = fl.name
        -- the drawn map; with the setting "game" only where there are no tiles
        if fl.drawn and (#fl.tiles == 0 or ns.Get("dungeonmap.style") ~= "game") then
            art = fl.drawn
            if art.titled then
                local fact = ns.Runs.Fact(key)
                art.title = name ~= "" and name or fact and ns.Dungeons and ns.Dungeons.Name and ns.Dungeons.Name(fact) or ""
            end
        else
            art = (#fl.tiles > 0 or fl.bare) and { w = fl.w, h = fl.h, list = fl.tiles, bare = fl.bare } or nil
        end
    else
        art = uiMap and floorArt(uiMap) or nil
        if uiMap and C_Map and C_Map.GetMapInfo then
            local ok, info = pcall(C_Map.GetMapInfo, uiMap)
            name = ok and type(info) == "table" and ns.Plain(info.name) or ""
        end
    end
    v.art = art
    -- the number first: a long name (all the floor's bosses) is cut at its end
    v.label:SetText(count > 1 and (GREY .. MTEXT.floor .. "|r  %s"):format(v.floor, count, name or "") or (name or ""))
    local arrows = count > 1 and v.opts.bar and true or false
    v.prev:SetShown(arrows)
    v.next:SetShown(arrows)
    if v.opts.small then
        -- one floor without a name: no row for it, the map takes its place
        local row = v.opts.bar and (arrows or name ~= nil and name ~= "")
        v.inset:SetPoint("TOPLEFT", 0, row and -(D.MAP.BAR_H + D.MAP.GAP) or 0)
    else
        -- one floor: its name from the row's left end
        v.label:ClearAllPoints()
        if arrows then
            v.label:SetPoint("LEFT", v.next, "RIGHT", D.MAP.GAP, 0)
        else
            v.label:SetPoint("LEFT", v.prev, "LEFT", T.LAYOUT.TEXT_X, 0)
        end
    end
    v.prev:SetEnabled(v.floor > 1)
    v.next:SetEnabled(v.floor < count)
    v.none:SetText(count == 0 and MTEXT.unknown or MTEXT.none)
    v.none:SetShown(art == nil)
    v.hint:SetShown(art ~= nil)
    local files = art and (art.list or art.files) or {}
    for i = #v.tiles + 1, #files do v.tiles[i] = v.canvas:CreateTexture(nil, "ARTWORK") end
    for i, t in ipairs(v.tiles) do
        local f = files[i]
        if f then
            local c = art.list and f[6] or TURN[0]
            t:SetTexture(art.list and f[1] or f)
            t:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
            t:Show()
        else
            t:Hide()
        end
    end
    local drawn = art ~= nil and art.drawn == true
    v.ground:SetShown(art ~= nil and tm ~= nil and not drawn)
    v.shade:SetShown(art ~= nil and tm ~= nil and not drawn)
    v.desk:SetShown(drawn)
    fillSpots(v, art and tm or nil, v.floor, key)
    fillWay(v, art and tm or nil, v.floor, key)
    -- the player on this floor (inside the instance; since the game update of 2026-12-05 the client's map
    -- restriction keeps the place, the map and the facing from addons in instances, D-210). Standing in this
    -- instance without a place while the restriction is on, or on this floor without a place, the hint says so
    -- instead of the zoom hint.
    v.pin.x, v.pin.y = nil, nil
    local onFloor = mapLocked() and V.StandsIn(key)
    if art and uiMap and C_Map then
        if C_Map.GetBestMapForUnit then
            local ok, m = pcall(C_Map.GetBestMapForUnit, "player")
            onFloor = onFloor or (ok and tonumber(ns.Plain(m)) == uiMap)
        end
        if C_Map.GetPlayerMapPosition then
            local ok, pos = pcall(C_Map.GetPlayerMapPosition, uiMap, "player")
            if ok and type(pos) == "table" then
                local x, y
                if type(pos.GetXY) == "function" then
                    local okXY, px, py = pcall(pos.GetXY, pos)
                    if okXY then x, y = px, py end
                else
                    x, y = pos.x, pos.y
                end
                x, y = tonumber(ns.Plain(x)), tonumber(ns.Plain(y))
                if x and y and x > 0 and y > 0 and x < 1 and y < 1 then v.pin.x, v.pin.y = x, y end
            end
        end
    end
    v.pin:SetShown(v.pin.x ~= nil)
    v.hintText = art and art.bare and MTEXT.bare or onFloor and v.pin.x == nil and art and MTEXT.hidden or MTEXT.hint
    showStatus(v)
    v.dirty = true
    V.Layout(v)
    if v.OnShowFloor then v.OnShowFloor(v) end
end

-- Fills the views on screen again; the pages do it themselves on a refresh, all: they too.
local function refill(all)
    for _, v in ipairs(views) do
        if v.key and v:IsVisible() and (all or v.opts.small) then V.Show(v, v.key) end
    end
end
ns.Listen("RUN", function() refill(false) end)
ns.Listen("BOSS_MARKS", function() refill(true) end)
ns.Listen("SETTING", function(path) if path == "dungeonmap.portraits" or path == "dungeonmap.way" or path == "dungeonmap.style" then refill(true) end end)
end)
