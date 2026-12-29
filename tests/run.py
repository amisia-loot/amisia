"""Runs every tests/test_*.lua under Lua 5.1 with the small client stub.

Each test file gets a fresh runtime: the stub, then the test's preload block, then every addon
file in TOC order, then ADDON_LOADED. A preload block is a comment at the very top of a test file,
"--[[preload" up to "]]", run before the addon loads (to take away globals a client lacks).
Inside a test `NS` is the addon namespace and `AmisiaDB` the saved table.

Multi-client tests: a file that starts with "--[[clients Vulo_Sturmwind Fraktur]]" ("_" stands for
the space) gets one runtime per name (stub, the shared preload block, STUB.player set to the name,
the addon, ADDON_LOADED). The test text itself runs in a director runtime of its own, with:

  C(name, code)        runs Lua code in the runtime of name and returns its values (numbers,
                       strings, booleans and tables, copied through STUB.dump); "return" may be
                       left out for a single expression
  CLIENTS              the client names
  BUS.raid, BUS.guild  lists of names: RAID (and PARTY) goes to everyone in BUS.raid (the sender
                       too, as the client echoes it), GUILD to everyone in BUS.guild, WHISPER to the runtime of
                       that player (a "-Realm" ending is dropped)
  BUS.realm            text appended to the sender of every delivered message (default "")
  BUS.whisperRealm     text appended only to a whisper's sender (another spelling than the group's; default "")
  BUS.setRaid(names)   BUS.raid and STUB.roster of every client (those not listed get none)
  BUS.setGuild(list)   BUS.guild and STUB.guild of every client; list of { name, rank, online }
  BUS.deliver()        hands every sent message to its receivers (CHAT_MSG_ADDON)
  BUS.tick(s)          runs all clocks in steps of 0.1 s and delivers after each step
  BUS.lock(on)         sets the chat lockdown everywhere and fires ADDON_RESTRICTION_STATE_CHANGED
  BUS.drop(fn)         drops sent messages for which fn(msg) is true (nil: drop none)
  BUS.reload(name)     a /reload of that client: a fresh runtime with its AmisiaDB and the world of
                       its STUB (clock, group, guild, ranks, loot method, lockdown)
  BUS.sent             every sent message: { sender, prefix, text, chan, target, t, proto, kind,
                       dropped }
  BUS.count(filter)    sent messages matching filter (prefix, kind, chan, sender, target, from, to
                       (stub clock), or a function)

Modules (F-202, D-130; F-228, D-158): a test file with a line "--[[without gear]]" (or dungeons, talents, quests, characters, professions, auras) in
its first lines runs without the files of that module (tools/modules.py), as a client where it is switched
off. In a multi-client test "--[[without gear for Kim_Eisherz Lia_Weide]]" takes it away from those clients
only.

Clients: a test file with a line "--[[game tbc]]" or "--[[game era]]" in its first lines runs as that
client: only the TOC files whose load condition lets it load them, WOW_PROJECT_ID of that client,
STUB.toc its interface number and STUB.classicTabs the classic tab template (D-57).

Locales: the client is German (deDE) unless "--locale enUS" (or the environment variable
AMISIA_LOCALE) names another; a test file with a line "--[[locale enUS]]" in its first lines always
runs in that locale. In a locale other than deDE the German texts the tests assert are not there, so
a run in such a locale counts a failed assertion as "text" (shown, not failed) and fails a test only
on a Lua runtime error (attempt to index nil, bad argument, a format without its value ...) or on a
text the addon asked for that Locales/enUS*.lua lacks. A test with its own locale line counts every
failure. "-v" lists the text assertions too.
"""
import base64
import glob
import os
import re
import sys
import zlib

from lupa.lua51 import LuaRuntime

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import textwidth  # noqa: E402 - the shared text width estimate
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tools'))
import modules  # noqa: E402 - which file belongs to which module (F-202, D-130)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, 'Amisia')


def addon_file(rel):
    """The absolute path of an addon file given relative to its folder ("Gear/Map.lua"), in whichever of
    the three folders holds it (the tests' ADDON_FILE, F-202)."""
    return modules.path_of(str(rel).replace('\\', '/'))


def measure(text, font):
    """The stub's GetStringWidth: the estimated width of text in font (a font object's name or None)."""
    return textwidth.text_width(text, font)


def toc_meta():
    """The core TOC's "## Field: value" lines as a dict (the stub's C_AddOns.GetAddOnMetadata answers from it)."""
    out = {}
    with open(os.path.join(ADDON, 'Amisia.toc'), encoding='utf-8') as fh:
        for line in fh:
            m = re.match(r'##\s*([^:]+?)\s*:\s*(.*?)\s*$', line)
            if m:
                out[m.group(1)] = m.group(2)
    return out


# The suffix of the TOC each classic client loads instead of <folder>.toc (D-57, written by tools/build.py
# tocs): the core there (without its Forever lines); the modules' list no file.
GAME_TOCS = {'tbc': '_TBC', 'era': '_Vanilla'}

# the parts whose folder has its TOC (a part of tools/modules.py not built yet has none), and the modules
PARTS = [m for m in modules.MODULES if os.path.isfile(os.path.join(modules.folder(m), modules.toc_name(m)))]
MODULE_PARTS = [m for m in PARTS if m != 'core']


def toc_files(game=None, module=None):
    """The files the TOCs load in order, as (part, path relative to its folder). game None: every file of
    the parts' TOCs (the Forever tests); "tbc" or "era": the files of that client's own TOCs, the core's
    without its Forever lines (D-57). module: only that part's."""
    out = []
    for name, _, part in modules.toc_entries(module or modules.MODULES, GAME_TOCS.get(game, '')):
        # XML files (templates) are for the client; a test reads them itself
        if name.lower().endswith('.xml'):
            continue
        out.append((part, name.replace('/', os.sep)))
    return out


_FIXTURES = None


def softres_fixtures():
    """(code, JSON text) of every tests/fixtures/softres_*.txt: Base64 of zlib-packed JSON, as
    softres.it writes its code (tools/tests/test_softres_samples.py checks them)."""
    global _FIXTURES
    if _FIXTURES is None:
        _FIXTURES = []
        for path in sorted(glob.glob(os.path.join(ROOT, 'tests', 'fixtures', 'softres_*.txt'))):
            with open(path, encoding='ascii') as fh:
                code = fh.read().strip()
            text = zlib.decompress(base64.b64decode(code)).decode('utf-8')
            _FIXTURES.append((code, text))
    return _FIXTURES


LOCALE = os.environ.get('AMISIA_LOCALE') or 'deDE'
LOCALE_LINE = re.compile(r'^--\[\[locale (\w+)\]\]\s*$', re.M)
# what a Lua runtime error (not a failed assertion of a test) says
RUNTIME_ERROR = re.compile(r"attempt to |bad argument|invalid option|invalid capture|malformed pattern|stack overflow|"
                           r"unfinished capture|invalid pattern capture|missing translation")
RUNTIMES = []   # every runtime fresh() made for the current test file


def file_locale(source):
    """The locale a test file runs in: its own "--[[locale X]]" line, else the run's."""
    m = LOCALE_LINE.search(source[:2000])
    return (m.group(1), True) if m else (LOCALE, False)


PRELOAD = re.compile(r'\A--\[\[preload\n(.*?)\n\]\]', re.S)
# "--[[game tbc]]" (or era) in the first lines: the client is TBC Anniversary or Classic Era, the
# runtime loads only the files that client loads and WOW_PROJECT_ID says so (D-57)
GAME_LINE = re.compile(r'^--\[\[game (tbc|era)\]\]\s*$', re.M)
PROJECT_IDS = {'tbc': 5, 'era': 2}


# What the classic clients lack of Forever's (the TBC 2.5.6 source: only Mainline files name these
# atlases; no loot history, no item tooltip data, no side tab or list header template).
CLASSIC_CLIENT = r'''
for name in pairs(STUB.atlases) do
    if name:find("^common%-dropdown%-a%-button") or name:find("^Profession") or name == "common-insideframe"
        or name:find("^talent%-background%-") or name == "auctionhouse-nav-button-secondary-highlight" then
        STUB.missingAtlases[name] = true
    end
end
STUB.missingTemplates = STUB.missingTemplates or {}
STUB.missingTemplates.LargeSideTabButtonTemplate = true
STUB.missingTemplates.ListHeaderVisualTemplate = true
C_LootHistory = nil
if C_PartyInfo then C_PartyInfo.ConvertToRaid = nil end
if C_TooltipInfo then C_TooltipInfo.GetBagItem, C_TooltipInfo.GetInventoryItem = nil, nil end
'''


def file_game(source):
    m = GAME_LINE.search(source[:2000])
    return m.group(1) if m else None


# "--[[without gear]]" (or dungeons, talents, quests, characters, professions, auras) in the first lines: the module is not installed or switched off
# (F-202, D-130); the runtime loads none of its files (tools/modules.py says which), nor those of the modules
# that need it (modules.DEPENDS, F-253: the client loads Quests only with Dungeons & Raids)
WITHOUT_LINE = re.compile(r'^--\[\[without (gear|dungeons|talents|quests|characters|professions|auras)\]\]\s*$', re.M)


def file_without(source):
    m = WITHOUT_LINE.search(source[:2000])
    return m.group(1) if m else None


# "--[[without gear for Kim_Eisherz]]": in a multi-client test, those clients only lack the module
WITHOUT_FOR_LINE = re.compile(r'^--\[\[without (gear|dungeons|talents|quests|characters|professions|auras) for ([^\]\n]+)\]\]\s*$', re.M)


def clients_without(source):
    """{client name: module} of the "--[[without <module> for <names>]]" lines."""
    out = {}
    for m in WITHOUT_FOR_LINE.finditer(source[:2000]):
        for name in m.group(2).split():
            out[name.replace('_', ' ')] = m.group(1)
    return out
CLIENTS = re.compile(r'\A--\[\[clients ([^\]\n]*)\]\]\n?')


def fresh(source='', player=None, setup=None, locale=None, without=None):
    lua = LuaRuntime(unpack_returned_tuples=True)
    RUNTIMES.append(lua)
    with open(os.path.join(ROOT, 'tests', 'wow_stub.lua'), encoding='utf-8') as fh:
        lua.execute(fh.read())
    lua.globals().STUB.locale = locale or file_locale(source)[0]
    game = file_game(source)
    if game:
        # the classic client: no WOW_PROJECT_CAMELOT, its own project id, its interface number
        lua.execute('WOW_PROJECT_CAMELOT = nil; WOW_PROJECT_ID = %d; STUB.toc = %d; STUB.classicTabs = true'
                    % (PROJECT_IDS[game], 20506 if game == 'tbc' else 11509))
        lua.execute(CLASSIC_CLIENT)
    # FontString:GetStringWidth estimates as the layout rules do (textwidth.py)
    lua.globals().STUB.measure = measure
    meta = lua.globals().STUB.tocMeta
    for k, v in toc_meta().items():
        meta[k] = v
    pre = PRELOAD.match(source)
    if pre:
        lua.execute(pre.group(1))
    if player is not None:
        lua.globals().STUB.player = player
    # the softres.it codes of tests/fixtures: the stub cannot inflate zlib, Python unpacks them
    for code, text in softres_fixtures():
        lua.globals().STUB.addInflate(code, text)
    # a client without C_EncodingUtil (STUB.noEncoding set in the preload)
    lua.execute('if STUB.noEncoding then C_EncodingUtil = nil end')
    if setup:
        setup(lua)
    # the core's folder, and the path of any addon file, for a test that reads or loads one file again
    lua.globals().ADDON_DIR = ADDON
    lua.globals().ADDON_FILE = addon_file
    # the TOCs of the core and its modules (the paths), in load order
    lua.globals().ADDON_TOCS = lua.table_from([os.path.join(modules.folder(m), modules.toc_name(m)) for m in PARTS])
    without = without or file_without(source)
    # the modules this client has (F-202): the stub's C_AddOns answers for them, and the core waits for
    # the ADDON_LOADED of those it will load (Locales/Locale.lua); every module is Forever's only
    gone = {without} if without else set()
    for m in MODULE_PARTS:
        if any(n in gone for n in modules.DEPENDS.get(m, ())):
            gone.add(m)
    present = [m for m in MODULE_PARTS if m not in gone and not game]
    for m in MODULE_PARTS:
        # switched off: its addon off; a module whose dependency is off: on but not loadable
        state = '{ loadable = true }' if m in present else (
            '{ loadable = false, enabled = false }' if m == without else
            '{ loadable = false }' if m in gone else 'nil')
        lua.execute('STUB.addons["%s"] = %s' % (modules.FOLDERS[m], state))
    loader = lua.eval('function(src, name) return assert(loadstring(src, "@" .. name)) end')

    def load(part, ns):
        for _, name in toc_files(game, part):
            path = os.path.join(modules.folder(part), name)
            if not os.path.exists(path):
                continue
            with open(path, encoding='utf-8') as fh:
                chunk = loader(fh.read(), name)
            chunk(modules.FOLDERS[part], ns)

    # each addon gets a namespace of its own, as in the client; a module's Module.lua points it at the core's
    ns = lua.eval('{}')
    load('core', ns)
    # The files' bodies wait for the ADDON_LOADED of the core and of every module it expects (Locales/
    # Locale.lua, D-128, D-130). Once they ran, and before the core's ADDON_LOADED handlers run, the
    # shipped scan names (Data/ScanNames.lua: the titles and names the user's client gave the quest and
    # NPC scans, which change with every scan and would replace the names tests make up) go: a test sees
    # none unless it sets STUB.scanNames (a table shaped as the file's) or STUB.shippedScanNames = true.
    lua.eval('''function(ns)
        local run, patched = ns.RunLoad, false
        ns.RunLoad = function()
            run()
            if patched then return end
            patched = true
            local real = ns.Data
            ns.Data = function(key, ...)
                if key == "SCAN_NAMES" and not STUB.shippedScanNames then return STUB.scanNames or { L = {} } end
                return real(key, ...)
            end
        end
        NS = ns
        STUB.fire("ADDON_LOADED", "Amisia")
    end''')(ns)
    # then each module the client has, in load order: its files (in a namespace of their own), its ADDON_LOADED
    for part in present:
        load(part, lua.eval('{}'))
        lua.globals().STUB.fire('ADDON_LOADED', modules.FOLDERS[part])
    return lua


# Strings cross between runtimes as hex, so no byte is ever decoded on the Python side.
CLIENT_PRELUDE = r'''
local function tohex(s) return (tostring(s or ""):gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end
local function fromhex(h) return (h:gsub("%x%x", function(x) return string.char(tonumber(x, 16)) end)) end
function BUS_SEND(sender, prefix, text, chan, target)
    BUS_PY(tohex(prefix), tohex(text), tohex(chan), tohex(target or ""), STUB.clock)
end
function BUS_RECV(prefix, text, chan, sender, target)
    STUB.fire("CHAT_MSG_ADDON", fromhex(prefix), fromhex(text), fromhex(chan), fromhex(sender), fromhex(target), 0, 0, "", 0)
end
function BUS_RUN(code)
    local fn = loadstring("return " .. code, "=C")
    if not fn then fn = assert(loadstring(code, "=C")) end
    local out = { n = 0 }
    local function pack(...) out.n = select("#", ...); for i = 1, out.n do out[i] = select(i, ...) end end
    pack(fn())
    local parts = {}
    for i = 1, out.n do parts[i] = STUB.dump(out[i]) end
    return tohex("return " .. (out.n > 0 and table.concat(parts, ",") or "nil"))
end
function BUS_SET(field, src)
    STUB[field] = assert(loadstring(src))()
end
function BUS_GLOBAL(name, hex)
    _G[name] = assert(loadstring(fromhex(hex)))()
end
function BUS_STUB(hex)
    for k, v in pairs(assert(loadstring(fromhex(hex)))()) do STUB[k] = v end
end
'''

# STUB fields a /reload keeps (the world around the client), copied into the new runtime.
RELOAD_STUB = ('now', 'clock', 'roster', 'guild', 'rankFlags', 'rankNames', 'officer', 'leader', 'lootMethod', 'mlPartyID',
               'mlRaidID', 'playerRaidIndex', 'instance', 'inGuild', 'chatLock', 'instanceGroup', 'battlefield')

DIRECTOR_PRELUDE = r'''
local function fromhex(h) return (h:gsub("%x%x", function(x) return string.char(tonumber(x, 16)) end)) end
BUS = { raid = {}, guild = {}, sent = {}, realm = "" }
function BUS_ADD(sender, prefix, text, chan, target, t)
    prefix, text, chan, target = fromhex(prefix), fromhex(text), fromhex(chan), fromhex(target)
    local m = { sender = sender, prefix = prefix, text = text, chan = chan, target = target ~= "" and target or nil, t = t,
                proto = tonumber(text:sub(1, 1)), kind = text:match("^%d(%u%u)") }
    BUS.sent[#BUS.sent + 1] = m
    if BUS._drop and BUS._drop(m) then m.dropped = true end
    return not m.dropped
end
function BUS_LOAD(hex) return assert(loadstring(fromhex(hex)))() end
function BUS.drop(fn) BUS._drop = fn end
function BUS.count(f)
    local n = 0
    for _, m in ipairs(BUS.sent) do
        local ok
        if type(f) == "function" then
            ok = f(m)
        else
            f = f or {}
            ok = (not f.prefix or m.prefix == f.prefix) and (not f.kind or m.kind == f.kind) and (not f.chan or m.chan == f.chan)
                and (not f.sender or m.sender == f.sender) and (not f.target or m.target == f.target)
                and (not f.from or m.t >= f.from) and (not f.to or m.t <= f.to)
        end
        if ok then n = n + 1 end
    end
    return n
end
'''


class Bus:
    def __init__(self, names, source):
        self.order = names
        self.pending = []
        self.director = LuaRuntime(unpack_returned_tuples=True)
        self.director.execute(DIRECTOR_PRELUDE)
        self.clients = {}
        self.without = clients_without(source)
        for name in names:
            def setup(lua, name=name):
                lua.execute(CLIENT_PRELUDE)
                lua.globals().BUS_PY = lambda p, t, c, tg, clock, name=name: self.sent(name, p, t, c, tg, clock)
            self.clients[name] = fresh(source, player=name, setup=setup, without=self.without.get(name))
        g = self.director.globals()
        bus = g.BUS
        g.C = self.run
        g.CLIENTS = self.director.table_from(names)
        g.ADDON_DIR = ADDON
        g.ADDON_FILE = addon_file
        bus.deliver = self.deliver
        bus.tick = self.tick
        bus.lock = self.lock
        bus.setRaid = self.set_raid
        bus.setGuild = self.set_guild
        bus.reload = self.reload
        self.source = source

    def client(self, name):
        name = str(name).replace('_', ' ')
        if name not in self.clients:
            raise KeyError('no client ' + name)
        return self.clients[name]

    def run(self, name, code):
        hexsrc = self.client(name).globals().BUS_RUN(code)
        return self.director.globals().BUS_LOAD(hexsrc)

    def sent(self, sender, prefix, text, chan, target, clock):
        if self.director.globals().BUS_ADD(sender, prefix, text, chan, target, clock):
            self.pending.append((sender, prefix, text, chan, target))

    def _names(self, field):
        tbl = self.director.globals().BUS[field]
        return [str(v) for v in tbl.values()] if tbl else []

    def _whisper_target(self, target_hex):
        target = bytes.fromhex(target_hex).decode('utf-8', 'replace')
        if target in self.clients:
            return target
        base = target.rsplit('-', 1)[0] if '-' in target else None
        return base if base in self.clients else None

    def deliver(self):
        rounds = 0
        while self.pending:
            rounds += 1
            if rounds > 10000:
                raise RuntimeError('the bus does not settle')
            sender, prefix, text, chan, target = self.pending.pop(0)
            kind = bytes.fromhex(chan).decode('ascii', 'replace')
            if kind in ('RAID', 'PARTY'):
                to = [n for n in self._names('raid') if n in self.clients]
                if sender not in self._names('raid'):
                    to = []
            elif kind == 'GUILD':
                to = [n for n in self._names('guild') if n in self.clients]
                if sender not in self._names('guild'):
                    to = []
            elif kind == 'WHISPER':
                t = self._whisper_target(target)
                to = [t] if t else []
            else:
                to = []
            g = self.director.globals().BUS
            # BUS.whisperRealm: a whisper's sender written another way than a group message's (the realm on it)
            extra = str(g.whisperRealm or '') if kind == 'WHISPER' else ''
            shown = (sender + str(g.realm or '') + extra).encode('utf-8').hex()
            for name in to:
                self.clients[name].globals().BUS_RECV(prefix, text, chan, shown, target)

    def tick(self, seconds):
        steps = int(round(float(seconds) / 0.1))
        for _ in range(steps):
            for name in self.order:
                self.clients[name].globals().STUB.tick(0.1)
            self.deliver()
        self.deliver()

    def lock(self, on):
        on = bool(on)
        for name in self.order:
            lua = self.clients[name]
            lua.globals().STUB.chatLock = on
            lua.globals().STUB.fire('ADDON_RESTRICTION_STATE_CHANGED', 5, 2 if on else 0)
        self.deliver()

    def reload(self, name):
        """A /reload of one client: a fresh runtime with the saved AmisiaDB and the world of the STUB
        (clock, group, guild, loot method, lockdown); timers, queues and memory are gone."""
        name = str(name).replace('_', ' ')
        old = self.client(name)
        saved = old.globals().BUS_RUN('AmisiaDB')
        fields = ','.join('%s = STUB.%s' % (f, f) for f in RELOAD_STUB)
        world = old.globals().BUS_RUN('{ ' + fields + ' }')

        def setup(lua, name=name):
            lua.execute(CLIENT_PRELUDE)
            lua.globals().BUS_PY = lambda p, t, c, tg, clock, name=name: self.sent(name, p, t, c, tg, clock)
            lua.globals().BUS_GLOBAL('AmisiaDB', saved)
            lua.globals().BUS_STUB(world)
        self.clients[name] = fresh(self.source, player=name, setup=setup, without=self.without.get(name))

    def set_raid(self, names):
        names = [str(v).replace('_', ' ') for v in names.values()] if names else []
        self.director.globals().BUS.raid = self.director.table_from(names)
        roster = 'return {' + ','.join('{name=%s,class="PRIEST"}' % lua_str(n) for n in names) + '}'
        for name in self.order:
            self.clients[name].globals().BUS_SET('roster', roster if name in names else 'return {}')

    def set_guild(self, members):
        rows = []
        for m in (members.values() if members else []):
            name = str(m['name'] if m['name'] is not None else m[1]).replace('_', ' ')
            rank = m['rank'] if m['rank'] is not None else (m[2] if m[2] is not None else 3)
            online = m['online'] if m['online'] is not None else (m[3] if m[3] is not None else True)
            rows.append((name, int(rank), bool(online)))
        self.director.globals().BUS.guild = self.director.table_from([r[0] for r in rows])
        src = 'return {' + ','.join('{name=%s,rank=%d,online=%s,class="PRIEST"}' % (lua_str(n), r, 'true' if o else 'false')
                                     for n, r, o in rows) + '}'
        for name in self.order:
            self.clients[name].globals().BUS_SET('guild', src)


def lua_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'


def run_file(source):
    head = CLIENTS.match(source)
    if not head:
        lua = fresh(source)
        lua.execute(source)
        return
    names = [n.replace('_', ' ') for n in head.group(1).split()]
    rest = source[head.end():]
    bus = Bus(names, rest)
    bus.director.execute(rest)


def missing_translations():
    """The keys the addon asked for in English without an entry, over every runtime of the file."""
    out = set()
    for lua in RUNTIMES:
        try:
            keys = lua.eval('(NS and NS.MissingTranslations and NS.MissingTranslations()) or {}')
            out.update(str(k) for k in keys.keys())
        except Exception:  # noqa: BLE001 - a runtime that never loaded the addon
            pass
    return sorted(out)


# A runtime's memory only goes back to the system when its process ends: one process for all files grew to several GB
# (D-302). So the files run in JOBS processes, each replaced after FILES_PER_PROCESS files.
JOBS = 2
FILES_PER_PROCESS = 8


def test_files(only=None):
    """The test files in order, or those whose name holds only."""
    return [p for p in sorted(glob.glob(os.path.join(ROOT, 'tests', 'test_*.lua'))) if not only or only in os.path.basename(p)]


def run_path(path, lang):
    """Runs one test file in the language lang. Returns ('ok' | 'text' | 'FAIL', the line below its name or None)."""
    global LOCALE
    LOCALE = lang
    with open(path, encoding='utf-8') as fh:
        source = fh.read()
    locale, own = file_locale(source)
    RUNTIMES.clear()
    err = None
    try:
        run_file(source)
    except Exception as exc:  # noqa: BLE001 - report every failure the same way
        err = str(exc).strip().splitlines()[0][:500] if str(exc).strip() else repr(exc)
    missing = missing_translations() if locale != 'deDE' else []
    if missing:
        return 'FAIL', ('missing translation: ' + '; '.join(repr(k) for k in missing[:8])
                        + (f' (+{len(missing) - 8})' if len(missing) > 8 else ''))
    if err is None:
        return 'ok', None
    if locale != 'deDE' and not own and not RUNTIME_ERROR.search(err):
        return 'text', err
    return 'FAIL', err


def run_part(paths, lang):
    """[(path, status, line)] of paths, all in one fresh process. When it dies, the files it still owed have failed."""
    import multiprocessing
    from concurrent.futures import ProcessPoolExecutor
    from concurrent.futures.process import BrokenProcessPool
    out = []
    with ProcessPoolExecutor(max_workers=1, mp_context=multiprocessing.get_context('spawn')) as pool:
        for path in paths:
            try:
                out.append((path, *pool.submit(run_path, path, lang).result()))
            except BrokenProcessPool:
                out.append((path, 'FAIL', 'not finished: its test process died (out of memory?)'))
    return out


def results(paths, lang, jobs):
    """(path, status, line) of every file in the order of paths, from up to jobs processes at once. One pool per part,
    not max_tasks_per_child: with that the pool stood still once its first processes were used up."""
    if jobs <= 1 or len(paths) <= 1:
        for path in paths:
            yield (path, *run_path(path, lang))
        return
    from concurrent.futures import ThreadPoolExecutor
    parts = [paths[i:i + FILES_PER_PROCESS] for i in range(0, len(paths), FILES_PER_PROCESS)]
    with ThreadPoolExecutor(max_workers=jobs) as threads:
        for part in threads.map(lambda p: run_part(p, lang), parts):
            yield from part


def main(argv):
    global LOCALE
    args = list(argv[1:])
    verbose = '-v' in args
    if verbose:
        args.remove('-v')
    if '--locale' in args:
        i = args.index('--locale')
        LOCALE = args[i + 1]
        del args[i:i + 2]
    jobs = JOBS
    if '--jobs' in args:
        i = args.index('--jobs')
        jobs = int(args[i + 1])
        del args[i:i + 2]
    failed = texts = 0
    for path, status, line in results(test_files(args[0] if args else None), LOCALE, jobs):
        failed += status == 'FAIL'
        texts += status == 'text'
        print(f'{status:<5}', os.path.basename(path), flush=True)
        if line and (status == 'FAIL' or verbose):
            print('      ' + line, flush=True)
    if LOCALE != 'deDE':
        print(f'locale {LOCALE}: {failed} failed, {texts} with German text assertions (not counted)')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
