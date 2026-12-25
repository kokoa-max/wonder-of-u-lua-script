# names the script reads although nobody has ever set them (a typing mistake, or a local that is defined further down): globals.py <lua>
import sys, re
from lupa.lua52 import LuaRuntime
import struct
L = LuaRuntime(encoding=None); src = open(sys.argv[1], 'rb').read()
D = L.eval(b'function(s) return string.dump(assert(load(s))) end')(src)          # (the engine's own compiler; the names are read from its byte code)
p = [18]                                                    # (the head of a 5.2 file: 18 bytes)
SZI, SZT, SZINS, SZN = D[7], D[8], D[9], D[10]
def i_(): v = struct.unpack_from('<i', D, p[0])[0]; p[0] += 4; return v
def st(): n = struct.unpack_from('<Q' if SZT == 8 else '<I', D, p[0])[0]; p[0] += SZT; s = D[p[0]:p[0] + max(0, n - 1)].decode('utf8', 'replace') if n else ''; p[0] += n; return s
G, SET = {}, set()
def fn(up):
    i_(); i_(); p[0] += 3; n = i_(); code = struct.unpack_from('<%dI' % n, D, p[0]); p[0] += 4 * n; k = []
    for _ in range(i_()):
        t = D[p[0]]; p[0] += 1
        if t == 1: k.append(D[p[0]]); p[0] += 1
        elif t == 3: k.append(struct.unpack_from('<d', D, p[0])[0]); p[0] += 8
        elif t == 4: k.append(st())
        else: k.append(None)
    save = p[0]; np_ = i_(); subs = []
    for _ in range(np_): subs.append(fn(None))
    nu = i_(); U = [(D[p[0] + 2 * j], D[p[0] + 2 * j + 1]) for j in range(nu)]; p[0] += 2 * nu
    st(); ln = i_(); lines = struct.unpack_from('<%di' % ln, D, p[0]); p[0] += 4 * ln
    for _ in range(i_()): st(); i_(); i_()
    names = [st() for _ in range(i_())]
    for pc, c in enumerate(code):
        op, a, C, B = c & 63, (c >> 6) & 255, (c >> 14) & 511, (c >> 23) & 511
        if op == 6 and B < len(names) and names[B] == '_ENV' and C >= 256: G.setdefault(k[C - 256], []).append(lines[pc])       # GETTABUP
        if op == 8 and a < len(names) and names[a] == '_ENV' and B >= 256: SET.add(k[B - 256])                                  # SETTABUP
fn(None)
KNOWN = set('type pairs ipairs pcall tostring tonumber print math string table os next select error assert unpack setmetatable getmetatable inputs outputs entity spawn mechanic env input camera uicontrol shared vec2 __entity_raw OnInit OnTick OnStart OnSpawned OnUpdate log'.split())
bad = {g: v for g, v in G.items() if g not in KNOWN and g not in SET}
print('globals read:', len(G), '| set by the script:', sorted(SET)[:12], '| UNKNOWN:', {g: v[:6] for g, v in bad.items()} if bad else 'none')
