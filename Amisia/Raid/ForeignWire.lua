-- Amisia foreign wire: the addon-message formats of the other loot addons, rebuilt from their
-- format descriptions (no foreign code, D-19): message parts of 255 bytes, the addon-channel byte
-- escape, raw DEFLATE, a binary serializer and the "^1 ... ^^" text serializer. Pure Lua 5.1 without
-- the bit library. Every public entry point is protected and answers nil on bad input.
-- Caps: 16384 bytes per joined message, parts expire after 30 s, 65536 bytes inflated, tables
-- 12 deep with 500 entries in all.
local ADDON, ns = ...
ns.Load(function()

local Wire = {}
ns.Wire = Wire

local byte, char, sub, find, gsub, format = string.byte, string.char, string.sub, string.find, string.gsub, string.format
local concat, sort = table.concat, table.sort
local floor, huge = math.floor, math.huge
local type, pairs, pcall, select, tostring, tonumber, error, unpack = type, pairs, pcall, select, tostring, tonumber, error, unpack

local MAX_JOINED = 16384
local PART_TTL = 30
local MAX_INFLATED = 65536
local MAX_DEPTH = 12
local MAX_ENTRIES = 500

Wire.MAX_DEPTH, Wire.MAX_ENTRIES = MAX_DEPTH, MAX_ENTRIES

local POW2 = {}
for i = 0, 31 do POW2[i] = 2 ^ i end

local frexp = math.frexp
local ldexp = math.ldexp or function(m, e) return m * 2 ^ e end

-- the values of a pcall without its flag, nil when it failed
local function guarded(ok, ...)
    if ok then return ... end
    return nil
end

-- numbers used by the serializers: integral and finite
local function isInt(n)
    return n == n and n > -huge and n < huge and floor(n) == n
end

-- -0 (by its text: some clients refuse a division by zero)
local function negZero(n)
    return n == 0 and sub(tostring(n), 1, 1) == "-"
end

-- keys in a fixed order: strings, then numbers, then booleans
local RANK = { string = 1, number = 2, boolean = 3 }
local function keyLess(a, b)
    local ra, rb = RANK[type(a)] or 4, RANK[type(b)] or 4
    if ra ~= rb then return ra < rb end
    if ra == 3 then return (a and 1 or 0) < (b and 1 or 0) end
    if ra == 4 then return tostring(a) < tostring(b) end
    return a < b
end

-- the length of the array part (1..n without a hole) and the other keys, sorted
local function splitTable(t)
    local n = 0
    while t[n + 1] ~= nil do n = n + 1 end
    local keys = {}
    for k in pairs(t) do
        if not (type(k) == "number" and k >= 1 and k <= n and floor(k) == k) then keys[#keys + 1] = k end
    end
    sort(keys, keyLess)
    return n, keys
end

-------------------------------------------------------------------------------------------------
-- Message parts (255 bytes per addon message; \001 first, \002 middle, \003 last, \004 escape)
-------------------------------------------------------------------------------------------------

local MAX_PART = 255

local function clearState(state)
    state.parts, state.size, state.t = nil, nil, nil
end

-- state: a table the caller keeps per prefix and sender. Returns the whole message once complete.
function Wire.Join(state, text)
    if type(state) ~= "table" or type(text) ~= "string" then return nil end
    return guarded(pcall(function()
        local now = GetTime and GetTime() or 0
        if state.parts and state.t and now - state.t > PART_TTL then clearState(state) end
        local c = byte(text, 1)
        if c == 1 then
            local rest = sub(text, 2)
            clearState(state)
            if #rest > MAX_JOINED then return nil end
            state.parts, state.size, state.t = { rest }, #rest, now
            return nil
        elseif c == 2 or c == 3 then
            if not state.parts then return nil end
            local rest = sub(text, 2)
            local size = state.size + #rest
            if size > MAX_JOINED then clearState(state); return nil end
            state.parts[#state.parts + 1] = rest
            state.size, state.t = size, now
            if c == 2 then return nil end
            local whole = concat(state.parts)
            clearState(state)
            return whole
        elseif c == 4 then
            local rest = sub(text, 2)
            if #rest > MAX_JOINED then return nil end
            return rest
        elseif c and c >= 5 and c <= 9 then
            return nil -- an unknown control byte: ignored, as the senders' own receivers do
        end
        if #text > MAX_JOINED then return nil end
        return text
    end))
end

-- The same for the senders of one prefix: joins holds a state per key only while its message is
-- unfinished, n of them; more than max at once begin anew. Returns the whole message or nil, and n.
function Wire.JoinFrom(joins, n, max, key, text)
    local state = joins[key]
    local had = state ~= nil
    state = state or {}
    local whole = Wire.Join(state, text)
    if state.parts and not had then
        if n >= max then
            for k in pairs(joins) do joins[k] = nil end
            n = 0
        end
        joins[key], n = state, n + 1
    elseif had and not state.parts then
        joins[key], n = nil, n - 1
    end
    return whole, n
end

-- The parts exactly as the other loot addons send text: one message when it fits, a leading byte
-- \001-\009 escaped with \004 (or split when the escape would not fit), else 254-byte parts.
function Wire.Split(text)
    if type(text) ~= "string" then return nil end
    return guarded(pcall(function()
        local len = #text
        local control = find(text, "^[\001-\009]") ~= nil
        if control and len + 1 <= MAX_PART then return { "\004" .. text } end
        if not control and len <= MAX_PART then return { text } end
        local step = MAX_PART - 1
        local out = { "\001" .. sub(text, 1, step) }
        local pos = step + 1
        while pos + step <= len do
            out[#out + 1] = "\002" .. sub(text, pos, pos + step - 1)
            pos = pos + step
        end
        out[#out + 1] = "\003" .. sub(text, pos)
        return out
    end))
end

-------------------------------------------------------------------------------------------------
-- Addon-channel escape: \000 -> \001\002, \001 -> \001\003
-------------------------------------------------------------------------------------------------

local ENC = { ["\000"] = "\001\002", ["\001"] = "\001\003" }
local DEC = { ["\002"] = "\000", ["\003"] = "\001" }

function Wire.EncodeChannel(s)
    if type(s) ~= "string" then return nil end
    return (gsub(s, "[%z\001]", ENC))
end

-- nil when the text holds a raw \000; an \001 before any other byte stays as it is
function Wire.DecodeChannel(s)
    if type(s) ~= "string" or find(s, "%z") then return nil end
    return (gsub(s, "\001([\002\003])", DEC))
end

-------------------------------------------------------------------------------------------------
-- Raw DEFLATE (RFC 1951)
-------------------------------------------------------------------------------------------------

local LEN_BASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115,
                   131, 163, 195, 227, 258 }
local LEN_EXTRA = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DIST_BASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537,
                    2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DIST_EXTRA = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local CL_ORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

-- A canonical Huffman code from its code lengths (lengths[0..n-1]): counts per length and the
-- symbols ordered by length, then value. Over-subscribed sets fail; incomplete ones decode until
-- an unused code comes.
local function buildHuffman(lengths, n)
    local counts = {}
    for len = 0, 15 do counts[len] = 0 end
    for sym = 0, n - 1 do
        local len = lengths[sym] or 0
        counts[len] = counts[len] + 1
    end
    local left = 1
    for len = 1, 15 do
        left = left * 2 - counts[len]
        if left < 0 then error("over-subscribed code") end
    end
    local offs = { [1] = 0 }
    for len = 1, 14 do offs[len + 1] = offs[len] + counts[len] end
    local symbols = {}
    for sym = 0, n - 1 do
        local len = lengths[sym] or 0
        if len ~= 0 then
            symbols[offs[len]] = sym
            offs[len] = offs[len] + 1
        end
    end
    return { counts = counts, symbols = symbols }
end

local FIXED_LIT, FIXED_DIST
do
    local l = {}
    for i = 0, 143 do l[i] = 8 end
    for i = 144, 255 do l[i] = 9 end
    for i = 256, 279 do l[i] = 7 end
    for i = 280, 287 do l[i] = 8 end
    FIXED_LIT = buildHuffman(l, 288)
    local d = {}
    for i = 0, 29 do d[i] = 5 end
    FIXED_DIST = buildHuffman(d, 30)
end

local function inflate(input)
    local pos, inLen = 1, #input
    local bitbuf, bitcnt = 0, 0
    local out, n = {}, 0

    local function bit()
        if bitcnt == 0 then
            if pos > inLen then error("truncated") end
            bitbuf, bitcnt = byte(input, pos), 8
            pos = pos + 1
        end
        local b = bitbuf % 2
        bitbuf, bitcnt = (bitbuf - b) / 2, bitcnt - 1
        return b
    end
    local function bits(count)
        local v = 0
        for i = 0, count - 1 do v = v + bit() * POW2[i] end
        return v
    end
    -- Huffman codes come most significant bit first
    local function decode(h)
        local counts, code, first, index = h.counts, 0, 0, 0
        for len = 1, 15 do
            code = code + bit()
            local count = counts[len]
            if code - first < count then return h.symbols[index + code - first] end
            index, first = index + count, (first + count) * 2
            code = code * 2
        end
        error("bad code")
    end
    local function codes(lit, dist)
        while true do
            local sym = decode(lit)
            if sym < 256 then
                if n >= MAX_INFLATED then error("too big") end
                n = n + 1
                out[n] = sym
            elseif sym == 256 then
                return
            else
                sym = sym - 256
                if sym > 29 then error("bad length") end
                local len = LEN_BASE[sym] + bits(LEN_EXTRA[sym])
                local d = decode(dist)
                if d > 29 then error("bad distance") end
                local back = DIST_BASE[d + 1] + bits(DIST_EXTRA[d + 1])
                if back > n then error("distance too far") end
                if n + len > MAX_INFLATED then error("too big") end
                for _ = 1, len do
                    out[n + 1] = out[n + 1 - back]
                    n = n + 1
                end
            end
        end
    end

    repeat
        local last = bit()
        local btype = bits(2)
        if btype == 0 then
            bitbuf, bitcnt = 0, 0
            if pos + 3 > inLen then error("truncated") end
            local b1, b2, b3, b4 = byte(input, pos, pos + 3)
            pos = pos + 4
            local len = b1 + b2 * 256
            if len + b3 + b4 * 256 ~= 65535 then error("bad stored length") end
            if pos + len - 1 > inLen then error("truncated") end
            if n + len > MAX_INFLATED then error("too big") end
            for i = pos, pos + len - 1 do
                n = n + 1
                out[n] = byte(input, i)
            end
            pos = pos + len
        elseif btype == 1 then
            codes(FIXED_LIT, FIXED_DIST)
        elseif btype == 2 then
            local nlen, ndist, ncode = bits(5) + 257, bits(5) + 1, bits(4) + 4
            if nlen > 286 or ndist > 30 then error("bad counts") end
            local cl = {}
            for i = 1, 19 do cl[CL_ORDER[i]] = 0 end
            for i = 1, ncode do cl[CL_ORDER[i]] = bits(3) end
            local clh = buildHuffman(cl, 19)
            local lengths, idx = {}, 0
            while idx < nlen + ndist do
                local sym = decode(clh)
                if sym < 16 then
                    lengths[idx] = sym
                    idx = idx + 1
                else
                    local rep, val
                    if sym == 16 then
                        if idx == 0 then error("repeat without length") end
                        val, rep = lengths[idx - 1], 3 + bits(2)
                    elseif sym == 17 then
                        val, rep = 0, 3 + bits(3)
                    else
                        val, rep = 0, 11 + bits(7)
                    end
                    if idx + rep > nlen + ndist then error("too many lengths") end
                    for _ = 1, rep do
                        lengths[idx] = val
                        idx = idx + 1
                    end
                end
            end
            if (lengths[256] or 0) == 0 then error("no end code") end
            local litLen, distLen = {}, {}
            for i = 0, nlen - 1 do litLen[i] = lengths[i] end
            for i = 0, ndist - 1 do distLen[i] = lengths[nlen + i] end
            codes(buildHuffman(litLen, nlen), buildHuffman(distLen, ndist))
        else
            error("bad block type")
        end
    until last == 1

    local parts, chunk = {}, 4000
    for i = 1, n, chunk do
        parts[#parts + 1] = char(unpack(out, i, i + chunk - 1 < n and i + chunk - 1 or n))
    end
    return concat(parts)
end

-- string, or nil and the reason
function Wire.Inflate(s)
    if type(s) ~= "string" then return nil, "not a string" end
    local ok, res = pcall(inflate, s)
    if ok then return res end
    return nil, tostring(res)
end

-- stored blocks (BTYPE 00) of at most 65535 bytes each
function Wire.Deflate(s)
    if type(s) ~= "string" then return nil end
    local out, len, pos = {}, #s, 1
    repeat
        local size = len - pos + 1
        if size > 65535 then size = 65535 end
        local final = pos + size > len
        local nsize = 65535 - size
        out[#out + 1] = char(final and 1 or 0, size % 256, floor(size / 256), nsize % 256, floor(nsize / 256))
        out[#out + 1] = sub(s, pos, pos + size - 1)
        pos = pos + size
    until final
    return concat(out)
end

-------------------------------------------------------------------------------------------------
-- Binary serializer (version byte 1; read up to version 2)
-- Type byte: NNNNNNN1 a 7-bit int; CCCCTT10 a short string/map/array/mixed with its count;
-- NNNNS100 a 12-bit int (one more byte follows); TTTTT000 a type index, its payload after it.
-------------------------------------------------------------------------------------------------

local T_NIL, T_NUM16, T_NUM24, T_NUM32, T_NUM64, T_FLOAT, T_FLOATSTR = 0, 1, 3, 5, 7, 9, 10
local T_TRUE, T_FALSE, T_STR8, T_TABLE8, T_ARRAY8, T_MIXED8, T_STRREF8, T_TABREF8 = 12, 13, 14, 17, 20, 23, 26, 29

local function bytesToInt(s, i, count)
    local v = 0
    for k = i, i + count - 1 do v = v * 256 + byte(s, k) end
    return v
end

local function intToBytes(v, count)
    local t = {}
    for k = count, 1, -1 do
        t[k] = v % 256
        v = floor(v / 256)
    end
    return char(unpack(t, 1, count))
end

local function floatFromBytes(s, i)
    local b1, b2 = byte(s, i, i + 1)
    local sign = b1 > 127 and -1 or 1
    local expo = (b1 % 128) * 16 + floor(b2 / 16)
    local mant = (b2 % 16)
    for k = i + 2, i + 7 do mant = mant * 256 + byte(s, k) end
    if expo == 0 then
        if mant == 0 then return sign * 0.0 end
        return sign * ldexp(mant / 4503599627370496, -1022)
    elseif expo == 2047 then
        if mant == 0 then return sign * huge end
        return huge - huge
    end
    return sign * ldexp(1 + mant / 4503599627370496, expo - 1023)
end

local function floatToBytes(n)
    if n ~= n then error("NaN") end
    local sign = 0
    if n < 0 or negZero(n) then sign, n = 128, -n end
    if n == huge then return char(sign + 127, 240, 0, 0, 0, 0, 0, 0) end
    if n == 0 then return char(sign, 0, 0, 0, 0, 0, 0, 0) end
    local m, e = frexp(n)
    local expo = e + 1022
    local mant
    if expo <= 0 then
        mant, expo = floor(ldexp(m, e + 1074) + 0.5), 0
    else
        mant = (m * 2 - 1) * 4503599627370496
    end
    local top = floor(mant / 281474976710656)
    return char(sign + floor(expo / 16), (expo % 16) * 16 + top) .. intToBytes(mant % 281474976710656, 6)
end

local function lsRead(s)
    if type(s) ~= "string" or #s < 1 then error("empty") end
    if byte(s, 1) > 2 then error("unknown version") end
    local pos, len = 2, #s
    local strRefs, tabRefs, open = {}, {}, {}
    local entries = 0

    local function need(count)
        if pos + count - 1 > len then error("truncated") end
    end
    local function readInt(count)
        need(count)
        local v = bytesToInt(s, pos, count)
        pos = pos + count
        return v
    end
    local function readStr(count)
        need(count)
        local v = sub(s, pos, pos + count - 1)
        pos = pos + count
        if count > 2 then strRefs[#strRefs + 1] = v end
        return v
    end
    local readObject
    local function newTable(depth)
        if depth > MAX_DEPTH then error("too deep") end
        local t = {}
        tabRefs[#tabRefs + 1] = t
        open[t] = true
        return t
    end
    local function count(c)
        entries = entries + c
        if entries > MAX_ENTRIES then error("too many entries") end
    end
    local function readArray(t, c, depth)
        for i = 1, c do
            count(1)
            t[i] = readObject(depth)
        end
    end
    local function readMap(t, c, depth)
        for _ = 1, c do
            count(1)
            local k = readObject(depth)
            local v = readObject(depth)
            if k == nil or k ~= k then error("bad key") end
            t[k] = v
        end
    end
    local function tableRef(i)
        local t = tabRefs[i]
        if t == nil or open[t] then error("bad table reference") end
        return t
    end
    local function finish(t)
        open[t] = nil
        return t
    end

    readObject = function(depth)
        local v = readInt(1)
        if v % 2 == 1 then return (v - 1) / 2 end
        if v % 4 == 2 then
            local typ = (v - 2) / 4
            local c = floor(typ / 4)
            typ = typ % 4
            if typ == 0 then return readStr(c) end
            local t = newTable(depth + 1)
            if typ == 1 then
                readMap(t, c, depth + 1)
            elseif typ == 2 then
                readArray(t, c, depth + 1)
            else
                readArray(t, c % 4 + 1, depth + 1)
                readMap(t, floor(c / 4) + 1, depth + 1)
            end
            return finish(t)
        end
        if v % 8 == 4 then
            local packed = readInt(1) * 256 + v
            if v % 16 == 12 then return -(packed - 12) / 16 end
            return (packed - 4) / 16
        end
        local typ = v / 8
        if typ == T_NIL then return nil
        elseif typ >= T_NUM16 and typ <= T_NUM64 + 1 then
            local size = ({ 2, 3, 4, 7 })[floor((typ - 1) / 2) + 1]
            local num = readInt(size)
            if (typ - 1) % 2 == 1 then num = -num end
            return num
        elseif typ == T_FLOAT then
            need(8)
            local f = floatFromBytes(s, pos)
            pos = pos + 8
            return f
        elseif typ == T_FLOATSTR or typ == T_FLOATSTR + 1 then
            local c = readInt(1)
            need(c)
            local num = tonumber(sub(s, pos, pos + c - 1))
            pos = pos + c
            if not num then error("bad number") end
            return typ == T_FLOATSTR and num or -num
        elseif typ == T_TRUE then return true
        elseif typ == T_FALSE then return false
        elseif typ >= T_STR8 and typ <= T_STR8 + 2 then
            return readStr(readInt(typ - T_STR8 + 1))
        elseif typ >= T_TABLE8 and typ <= T_MIXED8 + 2 then
            local kind = floor((typ - T_TABLE8) / 3)
            local size = (typ - T_TABLE8) % 3 + 1
            local a = readInt(size)
            local b = kind == 2 and readInt(size) or nil
            local t = newTable(depth + 1)
            if kind == 0 then
                readMap(t, a, depth + 1)
            elseif kind == 1 then
                readArray(t, a, depth + 1)
            else
                readArray(t, a, depth + 1)
                readMap(t, b, depth + 1)
            end
            return finish(t)
        elseif typ >= T_STRREF8 and typ <= T_STRREF8 + 2 then
            local str = strRefs[readInt(typ - T_STRREF8 + 1)]
            if str == nil then error("bad string reference") end
            return str
        elseif typ >= T_TABREF8 and typ <= T_TABREF8 + 2 then
            return tableRef(readInt(typ - T_TABREF8 + 1))
        end
        error("bad type")
    end

    local values, nv = {}, 0
    while pos <= len do
        nv = nv + 1
        values[nv] = readObject(0)
    end
    return unpack(values, 1, nv)
end

local function sizeOf(v)
    if v < 256 then return 1 elseif v < 65536 then return 2 elseif v < 16777216 then return 3 end
    error("too big")
end

local function lsWrite(value)
    local out, refs, nrefs, open = {}, {}, 0, {}
    local function put(x) out[#out + 1] = x end
    local write
    local function writeNumber(num)
        if num ~= num then error("NaN") end
        local float = not isInt(num) or num >= 72057594037927936 or num <= -72057594037927936
        local nz = negZero(num)
        if nz then float = true end
        if float then
            local abs = num < 0 and -num or num
            local str = tostring(abs)
            if #str < 7 and tonumber(str) == abs and abs < huge and not nz then
                put(char((T_FLOATSTR + (num < 0 and 1 or 0)) * 8, #str))
                put(str)
            else
                put(char(T_FLOAT * 8))
                put(floatToBytes(num))
            end
        elseif num >= 0 and num < 128 then
            put(char(num * 2 + 1))
        elseif num > -4096 and num < 4096 then
            local packed = (num < 0 and -num or num) * 16 + (num < 0 and 8 or 0) + 4
            put(char(packed % 256, floor(packed / 256)))
        else
            local abs = num < 0 and -num or num
            local size = abs < 65536 and 2 or abs < 16777216 and 3 or abs < 4294967296 and 4 or 7
            local typ = ({ [2] = T_NUM16, [3] = T_NUM24, [4] = T_NUM32, [7] = T_NUM64 })[size]
            put(char((typ + (num < 0 and 1 or 0)) * 8))
            put(intToBytes(abs, size))
        end
    end
    local function withCount(embedded, typ, c, max)
        if c < max then
            put(char(embedded))
        else
            local size = sizeOf(c)
            put(char((typ + size - 1) * 8))
            put(intToBytes(c, size))
        end
    end
    write = function(v)
        local tv = type(v)
        if tv == "nil" then
            put(char(T_NIL * 8))
        elseif tv == "boolean" then
            put(char((v and T_TRUE or T_FALSE) * 8))
        elseif tv == "number" then
            writeNumber(v)
        elseif tv == "string" then
            local ref = refs[v]
            if ref then
                local size = sizeOf(ref)
                put(char((T_STRREF8 + size - 1) * 8))
                put(intToBytes(ref, size))
                return
            end
            withCount(#v * 16 + 2, T_STR8, #v, 16)
            put(v)
            if #v > 2 then
                nrefs = nrefs + 1
                refs[v] = nrefs
            end
        elseif tv == "table" then
            if open[v] then error("cycle") end
            open[v] = true
            local n, keys = splitTable(v)
            local m = #keys
            if m == 0 then
                withCount(n * 16 + 10, T_ARRAY8, n, 16)
            elseif n == 0 then
                withCount(m * 16 + 6, T_TABLE8, m, 16)
            elseif n < 5 and m < 5 then
                put(char(((m - 1) * 4 + n - 1) * 16 + 14))
            else
                local size = sizeOf(n > m and n or m)
                put(char((T_MIXED8 + size - 1) * 8))
                put(intToBytes(n, size))
                put(intToBytes(m, size))
            end
            for i = 1, n do write(v[i]) end
            for i = 1, m do
                write(keys[i])
                write(v[keys[i]])
            end
            open[v] = nil
        else
            error("cannot write " .. tv)
        end
    end
    put("\001")
    write(value)
    return concat(out)
end

-- the values, or nil on bad input
function Wire.LibSerializeRead(s)
    return guarded(pcall(lsRead, s))
end

function Wire.LibSerializeWrite(v)
    return guarded(pcall(lsWrite, v))
end

-------------------------------------------------------------------------------------------------
-- Text serializer: "^1" then ^S string, ^N number, ^F mantissa ^f exponent, ^B/^b, ^Z nil,
-- ^T ... ^t table, then "^^". Strings escape bytes <= 32, "^", "~" and DEL with "~".
-------------------------------------------------------------------------------------------------

local function escapeChar(c)
    local b = byte(c)
    if b == 30 then return "~z" end
    if b <= 32 then return "~" .. char(b + 64) end
    if b == 94 then return "~}" end
    if b == 126 then return "~|" end
    return "~{" -- 127
end

local function unescape(e)
    local b = byte(e, 2)
    if b < 122 then return char(b - 64) end
    if b == 122 then return "\030" end
    if b == 123 then return "\127" end
    if b == 124 then return "~" end
    if b == 125 then return "^" end
    error("bad escape")
end

local function aceWrite(out, v, depth)
    local tv = type(v)
    if tv == "string" then
        out[#out + 1] = "^S" .. gsub(v, "[%c \094\126\127]", escapeChar)
    elseif tv == "number" then
        if v ~= v then error("NaN") end
        local str = tostring(v)
        if tonumber(str) == v then
            out[#out + 1] = "^N" .. str
        elseif v == huge or v == -huge then
            out[#out + 1] = v == huge and "^N1.#INF" or "^N-1.#INF"
        else
            local m, e = frexp(v)
            out[#out + 1] = "^F" .. format("%.0f", m * 2 ^ 53) .. "^f" .. tostring(e - 53)
        end
    elseif tv == "boolean" then
        out[#out + 1] = v and "^B" or "^b"
    elseif tv == "nil" then
        out[#out + 1] = "^Z"
    elseif tv == "table" then
        if depth >= MAX_DEPTH then error("too deep") end
        out[#out + 1] = "^T"
        local n, keys = splitTable(v)
        for i = 1, n do
            aceWrite(out, i, depth + 1)
            aceWrite(out, v[i], depth + 1)
        end
        for i = 1, #keys do
            aceWrite(out, keys[i], depth + 1)
            aceWrite(out, v[keys[i]], depth + 1)
        end
        out[#out + 1] = "^t"
    else
        error("cannot write " .. tv)
    end
end

function Wire.AceSerialize(...)
    local args, count = { ... }, select("#", ...)
    return guarded(pcall(function()
        local out = { "^1" }
        for i = 1, count do aceWrite(out, args[i], 0) end
        out[#out + 1] = "^^"
        return concat(out)
    end))
end

local function aceNumber(str)
    if str == "1.#INF" or str == "inf" then return huge end
    if str == "-1.#INF" or str == "-inf" then return -huge end
    return tonumber(str)
end

local function aceRead(s)
    if type(s) ~= "string" then error("not a string") end
    s = gsub(s, "[%c ]", "")
    local tokens, nt = {}, 0
    for ctl, data in string.gmatch(s, "(^.)([^^]*)") do
        nt = nt + 1
        tokens[nt] = ctl
        nt = nt + 1
        tokens[nt] = data
    end
    if tokens[1] ~= "^1" then error("not serialized data") end
    local i, entries = 3, 0
    local function nextToken()
        local ctl, data = tokens[i], tokens[i + 1]
        i = i + 2
        return ctl, data
    end
    local function value(ctl, data, depth)
        if ctl == nil then error("missing end") end
        if ctl == "^S" then
            return (gsub(data, "~.", unescape))
        elseif ctl == "^N" then
            local num = aceNumber(data)
            if not num then error("bad number") end
            return num
        elseif ctl == "^F" then
            local ctl2, e = nextToken()
            if ctl2 ~= "^f" then error("bad float") end
            local m = tonumber(data)
            e = tonumber(e)
            if not (m and e) then error("bad float") end
            return m * 2 ^ e
        elseif ctl == "^B" then return true
        elseif ctl == "^b" then return false
        elseif ctl == "^Z" then return nil
        elseif ctl == "^T" then
            if depth >= MAX_DEPTH then error("too deep") end
            local t = {}
            while true do
                local c, d = nextToken()
                if c == "^t" then break end
                entries = entries + 1
                if entries > MAX_ENTRIES then error("too many entries") end
                local k = value(c, d, depth + 1)
                if k == nil or k ~= k then error("bad key") end
                local c2, d2 = nextToken()
                local v = value(c2, d2, depth + 1)
                if v == nil then error("nil value") end
                t[k] = v
            end
            return t
        end
        error("bad control " .. tostring(ctl))
    end
    local out, n = {}, 0
    while true do
        local ctl, data = nextToken()
        if ctl == nil then error("missing end") end
        if ctl == "^^" then break end
        n = n + 1
        if n > 50 then error("too many values") end
        out[n] = value(ctl, data, 0)
    end
    return n, out
end

-- true and the values, or false and the reason
function Wire.AceDeserialize(s)
    local res = { pcall(function()
        local n, out = aceRead(s)
        return unpack(out, 1, n)
    end) }
    if not res[1] then return false, tostring(res[2]) end
    return unpack(res)
end

-------------------------------------------------------------------------------------------------
-- The two chains
-------------------------------------------------------------------------------------------------

local function pack(raw)
    if not raw then return nil end
    local text = Wire.EncodeChannel(Wire.Deflate(raw))
    if not text or #text > MAX_JOINED then return nil end
    return Wire.Split(text)
end

local function unpackRaw(whole)
    if type(whole) ~= "string" or #whole > MAX_JOINED then return nil end
    local decoded = Wire.DecodeChannel(whole)
    if not decoded then return nil end
    return (Wire.Inflate(decoded))
end

function Wire.PackSerial(tbl)
    if type(tbl) ~= "table" then return nil end
    return pack(Wire.LibSerializeWrite(tbl))
end

function Wire.UnpackSerial(whole)
    local raw = unpackRaw(whole)
    if not raw then return nil end
    local v = Wire.LibSerializeRead(raw)
    if type(v) ~= "table" then return nil end
    return v
end

function Wire.PackAce(command, data)
    if type(command) ~= "string" then return nil end
    return pack(Wire.AceSerialize(command, data))
end

function Wire.UnpackAce(whole)
    local raw = unpackRaw(whole)
    if not raw then return nil end
    local ok, command, data = Wire.AceDeserialize(raw)
    if not ok or type(command) ~= "string" then return nil end
    return command, data
end

end)
