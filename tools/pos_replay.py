"""What the own position in instances measured in the game (F-290, D-218), counted again on the N100.

    python3 tools/pos_replay.py [--sv FILE] [--run N] [--held] [--capture N NAME]

Reads `AmisiaDB.posDiag` (Amisia_Dungeons/Gear/PosDiag.lua names every field) from Amisia's SavedVariables, by default
`~/addons/_SavedVariables/Amisia.lua`: Syncthing brings that file from the PC after every /reload and logout. No
pipeline keeps posDiag (D-122 joins only the scan and collector archives): the file holds the last 12 runs, so a run
worth keeping goes into the repo with --capture. The addon's own solver and analysis run here under Lua 5.1
(tests/run.py's runtime), so the numbers are those of the code that ships.

Prints per run, the newest first: the report line of the spec, the analysis with fine steps of the factor, and every
half second solved anew with and without the markers at the screen's edge, against the true place (outdoors).

--run N      only run N (1 the newest)
--held       every marker held at the edge: where it stood and where the solver's rule puts it (outdoors)
--capture N NAME   writes run N as test data, tests/pos_capture_NAME.lua

The file is data from another machine: it runs in the sandbox of the scan builds (build_scan.run_sv), its texts are
only handed over as strings, and a line that is not one of the documented forms is left out.
"""
import argparse
import datetime
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_SV = os.path.expanduser('~/addons/_SavedVariables/Amisia.lua')
LINE = re.compile(r'[GSFTPCK] -?\d+(?:\.\d+)?(?: [A-Za-z0-9.,\-]+)*|E -?\d+(?:\.\d+)?(?: [\x21-\x5a\x5c\x5e-\x7e]+)*')
NAME = re.compile(r'[a-z0-9_]{1,40}')
MAX_LINES = 5000

# counted in the addon's own runtime; every value of the run comes in as an argument
REPLAY = r'''
local D, S = NS.PosDiag, NS.PosSolve
local nodes = {}
for id, text in pairs(NS.Data("NAV_ANCHORS")) do
    local x, y, z = text:match("^([^:]+):([^:]+):([^:]+)")
    nodes[id] = { xw = tonumber(x), yw = tonumber(y), zw = tonumber(z) }
end
local KIND = { f = "free", t = "top", l = "low", s = "side" }
local function med(list, q)
    table.sort(list)
    return list[math.max(1, math.ceil(#list * (q or 0.5)))]
end

-- The true place at t, between the looks around it.
local function truth(T, t)
    for i = 2, #T do
        local a, b = T[i - 1], T[i]
        if a.t <= t and t <= b.t and b.t > a.t then
            local k = (t - a.t) / (b.t - a.t)
            return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k
        end
    end
end

local function solve(data, inst, edges)
    local G, hint = data.G[1], nil
    local g = G and S.Geometry(G[1], G[2], G[3], G[4])
    if not g then return nil end
    if #data.T > 0 then
        local x, y = data.T[1][1], data.T[1][2]
        hint = { minX = x - 200, maxX = x + 200, minY = y - 200, maxY = y + 200, x = x, y = y, z = data.T[1][3] }
    else
        local tm = NS.PosFloor.Map(inst)
        hint = tm and NS.PosFloor.Bounds(tm)
    end
    if not hint then return nil end
    local out = { tried = 0, solved = 0, why = {} }
    local errs, rests = {}, {}
    local K = NS.Theme.POS
    local i = 1
    while i <= #data.S do
        local from, list = data.S[i].t, {}
        while data.S[i] and data.S[i].t - from <= 0.5 do
            local s = data.S[i]
            local n = nodes[s[1]]
            if n and type(s[2]) == "number" and type(s[3]) == "number" then
                list[#list + 1] = { id = s[1], x = s[2], y = s[3], xw = n.xw, yw = n.yw, zw = n.zw, zoom = tonumber(s[4]) or 0,
                    kind = KIND[s[5]], t = s.t }
            end
            i = i + 1
        end
        if #list >= 6 then
            out.tried = out.tried + 1
            local fix, why = S.Solve(list, g, hint, nil, { edges = edges, minFree = K.MIN_FREE, minEdge = K.MIN_EDGE,
                maxRms = K.MAX_RMS, maxRmsEdge = K.MAX_RMS_EDGE, maxRadius = K.MAX_R })
            if fix then
                out.solved = out.solved + 1
                rests[#rests + 1] = fix.rms
                -- a walking player: the place of the middle of that half second
                local x, y = truth(data.T, (from + list[#list].t) / 2)
                if x then errs[#errs + 1] = math.sqrt((fix.x - x) ^ 2 + (fix.y - y) ^ 2) end
            else
                out.why[why or "?"] = (out.why[why or "?"] or 0) + 1
            end
        end
    end
    out.n, out.rest, out.med, out.max = #errs, med(rests), med(errs), med(errs, 1)
    return out
end

return function(lines, inst)
    local data = D.Parse(lines)
    local factors = {}
    for f = 0.50, 0.7001, 0.01 do factors[#factors + 1] = f end
    local held = {}
    local res = D.Analyse(data, { nodes = NS.Data("NAV_ANCHORS"), factors = factors, held = held })
    return { res = res, all = solve(data, inst, true), free = solve(data, inst, false), held = held,
        n = #data.S, fixes = #data.F }
end
'''


class Unreadable(ValueError):
    pass


def tool(name):
    tools = os.path.join(ROOT, 'tools')
    if tools not in sys.path:
        sys.path.insert(0, tools)
    return __import__(name)


def num(v, default=0.0):
    return float(v) if isinstance(v, (int, float)) and not isinstance(v, bool) and abs(v) < 1e15 else default


def word(v, limit=80):
    if isinstance(v, bytes):
        v = v.decode('utf-8', 'replace')
    return re.sub(r'[^\x20-\x7e\xa0-￿]', '?', str(v))[:limit]


def clean(lines):
    """Only the lines in one of the documented forms."""
    if isinstance(lines, bytes):
        lines = lines.decode('utf-8', 'replace')
    if not isinstance(lines, str):
        return ''
    lines = lines.replace('[', '(').replace(']', ')')     # an error's text; --capture writes them into [[ ]]
    return '\n'.join([ln for ln in lines.split('\n') if LINE.fullmatch(ln)][:MAX_LINES])


def load(path=DEFAULT_SV):
    """The saved runs, newest first. Raises Unreadable."""
    build_scan = tool('build_scan')
    try:
        db = build_scan.load_sv(path)
    except (SystemExit, OSError, ValueError) as e:
        raise Unreadable(str(e)) from None
    diag = db.get('posDiag') if isinstance(db, dict) else None
    runs = diag.get('runs') if isinstance(diag, dict) else None
    if isinstance(runs, dict):
        runs = [runs[k] for k in sorted(k for k in runs if isinstance(k, int))]
    return [r for r in reversed(runs or []) if isinstance(r, dict)]


def runtime():
    """The addon in tests/run.py's runtime, as the function REPLAY returns and its table-to-Python reader."""
    import importlib.util
    path = os.path.join(ROOT, 'tests', 'run.py')
    if os.path.dirname(path) not in sys.path:
        sys.path.insert(0, os.path.dirname(path))
    spec = importlib.util.spec_from_file_location('amisia_tests_run', path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    lua = mod.fresh()
    replay = lua.execute(REPLAY)
    to_py = tool('build_scan').lua_to_py
    return lambda run: to_py(replay(clean(run.get('lines')), int(num(run.get('inst')))))


def de(v, decimals=1):
    return '?' if v is None else f'{num(v):.{decimals}f}'.replace('.', ',')


def part(d, key):
    d = d.get(key) if isinstance(d, dict) else None
    return d if isinstance(d, dict) else {}


BACK = {'yes': 'ja', 'no': 'nein', 'none': 'es gab keins', 'open': 'noch nicht, eine Karte war offen'}
KINDS = {'test': 'Test', 'live': 'mitgelaufen', 'fight': 'Kampftest'}


def latency(run):
    lat = run.get('lat')
    if isinstance(lat, list):   # keys 1..n come over as a list
        lat = dict(enumerate(lat, 1))
    if not isinstance(lat, dict):
        return ''
    parts = [f'{k} Bilder: {int(num(v))}' for k, v in sorted(lat.items(), key=lambda x: str(x[0])) if k != 'none']
    if lat.get('none'):
        parts.append(f'nicht gesehen: {int(num(lat["none"]))}')
    return ', '.join(parts)


def run_lines(run, index, out, held=False):
    res, counts = part(out, 'res'), part(run, 'counts')
    rest, err = part(res, 'rest'), part(res, 'err')
    c = lambda k: int(num(counts.get(k)))
    at = num(run.get('at'))
    when = datetime.datetime.fromtimestamp(at).strftime('%Y-%m-%d %H:%M') if 0 < at < 1e11 else '?'
    where = 'draußen' if run.get('out') else f'Instanz {int(num(run.get("inst")))}'
    lines = [f'Lauf {index}: {when} · {KINDS.get(str(run.get("kind")), "?")} · {where} · Client {word(run.get("build"), 12)} · '
             f'Amisia {word(run.get("v"), 12)} · {de(run.get("dur"))} s, {int(num(run.get("fps")))} Bilder/s · '
             f'Bild {de(run.get("w"), 0)}x{de(run.get("h"), 0)}, cameraFov {de(run.get("fov"), 0)}'
             + (f' · beendet: {word(run["stopped"], 20)}' if run.get('stopped') else '')]
    say = lambda text: lines.append('  ' + text)
    blocked = run.get('blocked') if isinstance(run.get('blocked'), list) else []
    if run.get('kind') == 'fight':
        read = part(run, 'read')
        say(f'Im Kampf: {int(num(read.get("ok")))} Mal lesbar, {int(num(read.get("secret")))} geheim, {int(num(read.get("none")))} ohne Punkt')
    else:
        text = f'Position: {c("samples")} Marken ({c("free")} frei, {c("edge")} Rand), {c("fixes")} Lösungen'
        if err:
            text += (f', Fehler Median {de(err.get("med"))} m (90 % {de(err.get("p90"))}, max {de(err.get("max"))}), '
                     f'im Kreis {de(100 * num(err.get("inside")), 0)} %')
            if err.get('z') is not None:
                text += f', Höhe {de(err["z"])} m'
        if res.get('yaw') is not None:
            text += f', Blick {de(res["yaw"])}°'
        say(text + f', erster Ort nach {de(run.get("first"), 2)} s, abgelehnt {c("refused")}')
        if run.get('floor') or run.get('door') is not None:
            say(f'Ebene {int(num(run.get("floor")))}, Eingang {int(num(run.get("door")))} m entfernt')
        say(f'Wechsel {c("switches")}, losgelassen {c("cleared")}, fremde Wahl {c("foreign")}, Kamera verloren {c("turned")}; '
            f'Kartenpunkt vor Quest: {({"pin": "ja", "quest": "nein"}).get(str(run.get("over")), "nicht gesehen")}')
        if latency(run):
            say(f'Verzögerung der Marke: {latency(run)}')
    say(f'Verfolgung zurückgegeben: {BACK.get(str(run.get("back")), "unbekannt")}; geheim: {word(run.get("secret") or "nichts", 200)}; '
        f'blockiert: {", ".join(word(b) for b in blocked) or "nichts"}; Sperren: {word(run.get("locks") or "keine", 40)}')
    if run.get('err'):
        say(f'Fehler der Auswertung im Spiel: {word(run["err"], 200)}')
    if res.get('looks') is not None:
        names = (('free', 'frei'), ('top', 'oben'), ('low', 'unten'), ('side', 'seitlich'))
        say(f'Blicke {int(num(res["looks"]))}, brauchbar {int(num(res.get("good")))}; Rest in Pixeln (Median, 90 %): ' + (', '.join(
            f'{de_name} {de(part(rest, k).get("med"), 2)} / {de(part(rest, k).get("p90"), 2)} ({int(num(part(rest, k).get("n")))})'
            for k, de_name in names if part(rest, k)) or 'keine'))
        if res.get('factor') is not None:
            say(f'Blickwinkel: Faktor {de(res["factor"], 2)} passt am besten (der Löser nimmt 0,60)')
        if part(res, 'eye'):
            say(f'Augenhöhe: {de(res["eye"].get("med"), 2)} m (der Löser nimmt 2,00)')
    if part(res, 'axes'):
        say(f'Achsen von UnitPosition: Norden, Westen {de(res["axes"].get("ok"), 2)}; vertauscht {de(res["axes"].get("swap"), 2)} (1 passt)')
    for key, name in (('all', 'mit Randmarken'), ('free', 'nur freie')):
        s = part(out, key)
        if s.get('tried'):
            text = f'Nachgerechnet {name}: {int(num(s["solved"]))} von {int(num(s["tried"]))} halben Sekunden gelöst'
            if s.get('rest') is not None:
                text += f', Rest {de(s["rest"], 2)} px'
            if s.get('med') is not None:
                text += f', Fehler Median {de(s["med"])} m (max {de(s.get("max"))})'
            why = part(s, 'why')
            if why:
                text += '; sonst ' + ', '.join(f'{k} {int(num(v))}' for k, v in sorted(why.items()))
            say(text)
    if held and isinstance(out.get('held'), list):
        for h in out['held']:
            say(f'  {de(h.get("t"), 2):>6} s  Flugmeister {int(num(h.get("id"))):5d} {word(h.get("kind"), 1)}  stand '
                f'{de(h.get("x")):>7} {de(h.get("y")):>7}  erwartet {de(h.get("px")):>7} {de(h.get("py")):>7}')
    return lines


def report(path=DEFAULT_SV, only=None, held=False):
    """The text and the exit code."""
    if not os.path.exists(path):
        return f'Keine Datei: {path}', 0
    try:
        runs = load(path)
    except Unreadable as e:
        return f'Datei nicht lesbar: {e}', 1
    if not runs:
        return ('Noch keine Messung gespeichert (im Spiel Einstellungen, Dungeonkarte, "Position testen" oder '
                '/amisia selbsttest position, dann /reload).'), 0
    if only is not None and not 1 <= only <= len(runs):
        return f'Es gibt {len(runs)} Läufe, keinen Lauf {only}.', 1
    replay = runtime()
    out = []
    for i, run in enumerate(runs, 1):
        if only in (None, i):
            out += run_lines(run, i, replay(run), held) + ['']
    return '\n'.join(out).rstrip(), 0


def capture(path, index, name, folder=None):
    """Writes run index as test data: a Lua file returning { inst, w, h, fov, mark, side, out, lines }. Returns its path."""
    if not NAME.fullmatch(name):
        raise Unreadable('der Name darf nur a-z, 0-9 und _ haben')
    runs = load(path)
    if not 1 <= index <= len(runs):
        raise Unreadable(f'es gibt {len(runs)} Läufe')
    run = runs[index - 1]
    target = os.path.join(folder or os.path.join(ROOT, 'tests'), f'pos_capture_{name}.lua')
    fields = ', '.join(f'{k} = {num(run.get(k)):.10g}' for k in ('inst', 'w', 'h', 'fov', 'mark', 'side'))
    with open(target, 'w', encoding='utf-8') as fh:
        fh.write('-- A run of the position test in the game, written by tools/pos_replay.py --capture (F-290). The lines: the\n'
                 '-- head of Amisia_Dungeons/Gear/PosDiag.lua.\n'
                 f'return {{ {fields}, out = {"true" if run.get("out") else "false"},\nlines = [[\n{clean(run.get("lines"))}\n]] }}\n')
    return target


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('--sv', default=DEFAULT_SV, help='Amisia\'s SavedVariables (default ~/addons/_SavedVariables/Amisia.lua)')
    ap.add_argument('--run', type=int, help='only this run (1 the newest)')
    ap.add_argument('--held', action='store_true', help='every marker held at the edge, seen and expected')
    ap.add_argument('--capture', nargs=2, metavar=('N', 'NAME'), help='write run N as tests/pos_capture_NAME.lua')
    args = ap.parse_args(argv)
    if args.capture:
        try:
            print(capture(args.sv, int(args.capture[0]), args.capture[1]))
        except ValueError as e:
            print(f'Nicht geschrieben: {e}')
            return 1
        return 0
    text, code = report(args.sv, args.run, args.held)
    print(text)
    return code


if __name__ == '__main__':
    sys.exit(main())
