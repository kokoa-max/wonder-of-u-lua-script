# TEST WORLD for Yoru: 60 drawn pictures a second, 40 body steps, 75 chip ticks; a walking block with gravity, livings with the real skeleton,
# blocks and sabers made on demand, a panel. Usage (from SP): exec(open('yoru/world.py').read())
import sys, re, math, os, json, random
from melon_lua import MelonScriptRunner, WorldContext
exec(open('drag_pre.py').read())
DPRE = DPRE.replace('"LIGHTNING|20|b1", "STORM|20|b2", "BITE|20|b3", "AUTO|20|b4", "RESET|20|b5", "MOVE|22|joy1"',
                    '"SLASH|20|b1", "DASH|20|b2", "DRAW|20|b3", "STORM|20|b4", "JUMP|20|b5", "AUTO|20|b6", "RUN|20|b7", "WHITE CUT|20|b8", "RAMPAGE|20|b9", "AIR CUTS|20|b10", "MOVE|22|joy1"')
DPRE = DPRE.replace("    e.delete = function(self) __DEL[self._id] = true; return true end",
 """    e.delete = function(self) __DEL[self._id] = true; return true end
    local iv = e.isValid
    e.isValid = function(self) if __DEL[self._id] then return false end return iv(self) end
    e.getAngle = function(self) return __ANG[self._id] or 0 end
    e.setAngle = function(self, a) __ANG[self._id] = a end
    e.freeze = function(self, v) __FRZ[self._id] = v end
    e.setGravityScale = function(self, v) __GRAV[self._id] = v end
    e.setCollisionEnabled = function(self, v) __SOL[self._id] = v end
    e.setScale = function(self, a, b) __SCL[self._id] = {a, b} end
    e.getScale = function(self) local q = __SCL[self._id]; if q then return q[1], q[2] end return 1, 1 end
    e.activate = function(self, v) __ACTV[#__ACTV + 1] = {self._id, v} end
    e.isOnFire = function(self) return __BURN[self._id] == true end
    e.extinguish = function(self) __BURN[self._id] = nil; return true end
    e.setTemperature = function(self, t) __TEMP[self._id] = t; return true end
    e.getTemperature = function(self) return __TEMP[self._id] or 22 end""", 1)
DPRE = DPRE.replace("__VIS = {}", "__VIS = {}; __ANG = {}; __FRZ = {}; __GRAV = {}; __SOL = {}; __SCL = {}; __ACTV = {}; __CREATES = {}; __BURN = {}; __TEMP = {}; __LAY = {}; __HP0 = %s" % os.environ.get("HP0", "100"), 1)
DPRE = DPRE.replace("setActivation = function(id, on) ", "setActivation = function(id, on) __SWITCH[id] = on; ", 1).replace("__ACTV = {};", "__ACTV = {}; __SWITCH = {};", 1); assert "__SWITCH[id] = on" in DPRE and "__SWITCH = {}" in DPRE
DPRE = DPRE.replace("return __HP[self._id] or 100 end", "return __HP[self._id] or __HP0 end")
DPRE = DPRE.replace("create = function(alias, x, y) __SPAWN = __SPAWN + 1; return __SPAWN end", "create = function(alias, x, y) __SPAWN = __SPAWN + 1; __CREATES[#__CREATES + 1] = {__SPAWN, alias, x, y}; return __SPAWN end", 1)
# the camera as the game has it (zoom = half the height it shows; isFollowing gives the number 0 or 1); ZMIN, ZMAX: how near and how far this game lets it go; FOLLOW=1: it follows something
a_ = DPRE.index('camera = {'); b_ = DPRE.index('\n', a_)
DPRE = DPRE[:a_] + """__ZOOM = 2.6; __ZN = 0; __FOL = %s; __SLN = {}
camera = { getPosition = function() return __CAM[1], __CAM[2] end, setPosition = function(x, y) if __FOL == 1 then return end __CAMN = __CAMN + 1; __CAM[1], __CAM[2] = x, y end,
  getZoom = function() return __ZOOM end, setZoom = function(z) __ZN = __ZN + 1; __ZOOM = math.max(%s, math.min(%s, z)) end, isFollowing = function() return __FOL end }""" % (os.environ.get("FOLLOW", "0"), os.environ.get("ZMIN", "0.01"), os.environ.get("ZMAX", "99")) + DPRE[b_:]
DPRE = DPRE.replace("e.setSortingLayer = function(self, l, o) __SL[self._id] = o end", "e.setSortingLayer = function(self, l, o) __SL[self._id] = o; __SLN[self._id] = l end\n    e.isVisible = function(self) if __VIS[self._id] == 0 then return 0 end return 1 end", 1)
DPRE = DPRE.replace('return "Default", __ORD[self._id] or 5 end', 'return __SLN[self._id] or "Default", __SL[self._id] or __ORD[self._id] or 5 end', 1)
DPRE = DPRE.replace("if c then return c[1], c[2], c[3] end return 1, 1, 1 end", "if c then return c[1], c[2], c[3], c[4] end return 1, 1, 1, 1 end", 1)
DPRE = DPRE.replace('if el == "joy1" and gate == "Joystick Direction" then return __JX, __JY end', 'if el == "joy1" and gate == "Joystick Direction" then return __JX, __JY end\n    if el == "joy1" and gate == "Joystick Activation" then return __JA end', 1); assert "__JA end" in DPRE
DPRE = "__JA = 0; __TC = 0; __TUI = 0; __PD = 0\n" + DPRE + "\nif type(input) ~= 'table' then input = {} end\ninput.touchCount = function() return __TC end; input.touchStartedOverUI = function(i) return __TUI end; input.pointerDown = function() return __PD end\n"
# what else the game can tell: is it a chip (and what is it called), does it have a mechanism, is it frozen, and buttons only on a panel. __CHIPS[id] = its name, __MECH[id], __PADS[id]; __CHSW = what was switched
DPRE = DPRE.replace("getElements = function(id) return {", "getElements = function(id) if id ~= 999 and not __PADS[id] then return {} end return {", 1); assert "not __PADS[id]" in DPRE
DPRE = "__CHIPS = {}; __MECH = {}; __PADS = {}; __CHSW = {}\n" + DPRE.replace("    e.freeze = function(self, v) __FRZ[self._id] = v end", "    e.freeze = function(self, v) __FRZ[self._id] = v end\n    e.isFrozen = function(self) return __FRZ[self._id] == 1 and 1 or 0 end", 1) + """
chip = %s
if type(mechanic) == "table" then mechanic.has = function(id) return __MECH[id] and 1 or 0 end end
""" % ("nil" if os.environ.get("CHIPLIB") == "none" else "{ has = function(id) return __CHIPS[id] and 1 or 0 end, getName = function(id) return __CHIPS[id] end, setActivation = function(id, v) __CHSW[id] = v end }")
assert "e.isFrozen" in DPRE
exec(open('hh_raw.py').read())
LUA = os.environ.get("CHIP", "/home/user/yoru/yoru.lua")
SRC = open(LUA, encoding="utf-8").read().replace("EXPOSE_STATE = false", "EXPOSE_STATE = true")
for kv in [q for q in os.environ.get("SET", "").split(";") if q]:
    k_, v_ = kv.split("=", 1); H_ = SRC.index("local CONFIG = {"); HEAD_, SRC = SRC[:H_], SRC[H_:]; SRC, n_ = re.subn(r"\b%s(\s*)=\s*(\{[^}]*\}|[-\d.]+|true|false)" % k_, lambda m_: "%s%s= %s" % (k_, m_.group(1), v_), SRC, count=1); assert n_ == 1, k_; SRC = HEAD_ + SRC
TPS = int(re.search(r"\bTICKS\s*=\s*(\d+)", SRC).group(1)); FPS, PHYS = float(os.environ.get("FPS", "60")), 40.0; FDT = 1 / FPS
SK = {"LowerBody": (0, .072), "MiddleBody": (0, .248), "UpperBody": (0, .424), "Head": (0, .622), "ArmF": (0, .344), "HandF": (.01, .086), "ArmB": (0, .344),
      "HandB": (.01, .086), "LegF": (0, -.13), "LowerLegF": (0, -.39), "FootF": (.03, -.55), "LegB": (0, -.13), "LowerLegB": (0, -.39), "FootB": (.03, -.55)}
ORDER0 = {"Head": 1, "UpperBody": 1, "MiddleBody": 1, "LowerBody": 1, "LegF": 1, "LowerLegF": 1, "FootF": 1, "LegB": -1, "LowerLegB": -1, "FootB": -1, "ArmF": 2, "HandF": 2, "ArmB": -2, "HandB": -2}
SHAPES = json.load(open(os.environ.get('SHAPES') or '/home/user/yoru/textures/shapes.json'))
# the hidden pictures, from the script's own lists
sec = lambda n: re.search(r"\n    %s\s*= \{(.*?)\n    \}," % n, SRC, re.S).group(1)
PICS = [(int(o), t) for k, t, o in re.findall(r'\{ "(\w+)", "(\w+)", (\d+) \}', sec("PIECES"))]
for k, l, o in re.findall(r'\{ "(\w+)", (\d), (\d+) \}', sec("WORN")):
    n, m = SHAPES[k]["strips"], SHAPES[k]["links"]; PICS += [(int(o) + (i * m + j) * 10, "%s_%d%d" % (k, i + 1, j + 1)) for i in range(n) for j in range(m)]
for k, t, o, n in re.findall(r'\{ "(\w+)",\s*"(\w+)",\s*(\d+), (\d+) \}', sec("FX")): PICS += [(int(o) + i * 10, t) for i in range(int(n))]
assert len({o for o, t in PICS}) == len(PICS), "two pictures with one order"
w = WorldContext(); w.spawn_entity("ground", 0, -0.5, dynamic=False, scale_x=400.0)
cars, TEXOF = {}, {}
for o_, t_ in PICS:
    c = w.spawn_entity("living_melon", -30 + (o_ % 300) * .02, 60, dynamic=False); c.name = "Head"; cars[c.entity_id] = o_; TEXOF[c.entity_id] = t_
LIVINGS, ORD0, CRATES, MADE, SABERS = [], [], [], [], []
class Living:
    def __init__(s, x, hip=0.61, size=1.0, own=1, name="Living melon", vx=0.0):
        s.size, s.own, s.v, s.goal, s.x0 = size, own, [vx, 0.0], None, x
        s.root = w.spawn_entity("living_melon", x, hip * size, dynamic=False); s.root.name = name; s.p = {}
        for n in SK:
            e = w.spawn_entity("living_melon", x + own * size * SK[n][0], hip * size + size * SK[n][1], dynamic=False, scale_x=own * size, scale_y=size); e.name = n
            e.parent_id = s.root.entity_id; s.root.children_ids.append(e.entity_id); s.p[n] = e; ORD0.append((e.entity_id, ORDER0[n]))
        LIVINGS.append(s); s.walk = 0.0
    def frozen(s): return sum(1 for e in s.p.values() if G["__FRZ"][e.entity_id] == 1)
    def hp(s): return min((G["__HP"][e.entity_id] if G["__HP"][e.entity_id] is not None else 100) for e in s.p.values())
    def x(s): return s.p["UpperBody"].position_x
    def y(s): return s.p["UpperBody"].position_y
walker = w.spawn_entity("crate", 0, 0.5, dynamic=False, scale_x=1, scale_y=1); walker.name = "Plastic Plate"
hbs = [w.spawn_entity("crate", -3 + 0.5 * i, 3, dynamic=False, scale_x=1, scale_y=1) for i in range(2)]
for h in hbs: h.name = "Plastic Plate"
spare = w.spawn_entity("crate", -3, 50, dynamic=False); spare.name = "Metal Plate"
chip = w.spawn_entity("crate", -6, 2.0, dynamic=False); chip.name = "Lua Chip"
lampE = w.spawn_entity("crate", -4, 34, dynamic=False); lampE.name = "Edison Lamp"          # (the light of his aura; the worst case: his triggers can feel it)
ENT = {"lamp": lampE.entity_id, "pad": 999, "walker": walker.entity_id, "spare": spare.entity_id, "self_chip": chip.entity_id, "living_trigger": 993, "all_trigger": 994, "hb1": hbs[0].entity_id, "hb2": hbs[1].entity_id, "cnt1": 1101, "cnt2": 1102}
for i in range(20): ENT["synth" + (str(i + 1) if i else "")] = 1000 + i
NUM = {"dmg1": 0.0, "dmg2": 0.0, "hits1": 0.0, "hits2": 0.0}
INS = {"num": NUM, "entity": ENT, "array_entity": {"living": [], "inside": []}}
def crate_at(x, y=0.25, name="Wooden Box"):
    c = w.spawn_entity("crate", x, y, dynamic=False, scale_x=0.5, scale_y=0.5); c.name = name; CRATES.append(c); return c
FLOOR = lambda x: 0.0
CLK = dict(f=0, k=-1, ticks=0.0); CALLS, KIND = [], []; seen_create = seen_clone = 0; T0 = 7.3137
def start(src=None):
    global r, G
    r = MelonScriptRunner(tps=TPS, world=w); assert r.compile("math.randomseed(%s)\n" % os.environ.get("SEED", "3") + DPRE + RAWPRE + (src or SRC)), r._last_error
    G = r._g; mk_, si_ = r._lua.eval("function() return { num = {}, string = {}, entity = {}, vec = {} } end"), r.set_inputs
    def fresh_(q): si_(q); r._g["outputs"] = mk_()       # (new, empty outputs each tick; the engine's own table needs rawset, which the game does not have)
    r.set_inputs = fresh_
    for cid, o in cars.items(): G["__ORD"][cid] = o
    for cid, o in ORD0: G["__ORD"][cid] = o
    for b in [walker, spare] + hbs: G["__SCL"][b.entity_id] = r._lua.table(1, 1)
    r.call_on_init()
def valid(e): return e.entity_id in w.entities and not G["__DEL"][e.entity_id]
def St(): return G["__yoru_state"]
def inside():
    A = St()["A"] if St() is not None else None; ax = A["x"] if A is not None and A["x"] is not None else 0; L, I = [], []
    for b in LIVINGS:
        for e in b.p.values():
            if valid(e) and abs(e.position_x - ax) < 20: L.append(e.entity_id)
            if valid(e) and abs(e.position_x - ax) < 7: I.append(e.entity_id)
    return L, I + [c.entity_id for c in CRATES + SABERS if valid(c) and abs(c.position_x - ax) < 7] + [walker.entity_id] + [h.entity_id for h in hbs] + ([lampE.entity_id] if abs(lampE.position_x - ax) < 7 and lampE.position_y < 7 else [])
def created():
    global seen_create, seen_clone
    cr = G["__CREATES"]
    while cr[seen_create + 1] is not None:
        m = cr[seen_create + 1]; seen_create += 1; nm = m[2].lower()
        if "plate" in nm: q = w.spawn_entity("crate", m[3], m[4], dynamic=False); q.name = {"plastic_plate": "Plastic Plate", "metal_plate": "Metal Plate"}[nm]; MADE.append(q); G["__SCL"][q.entity_id] = r._lua.table(1, 1)
        elif nm == "energy_saber": q = w.spawn_entity("crate", m[3], m[4], dynamic=False, scale_x=1, scale_y=1); q.name = "Energy Saber"; SABERS.append(q)
        else: G["OnSpawned"](m[1], r._lua.table(), "unknown alias"); continue
        G["OnSpawned"](m[1], r._lua.table(G["Entity"](q.entity_id)), "create")
    cl = G["__CLONES"]
    while cl[seen_clone + 1] is not None:
        m = cl[seen_clone + 1]; seen_clone += 1
        q = w.spawn_entity("crate", m[3], m[4], dynamic=False); q.name = "Plastic Plate"; MADE.append(q); G["__SCL"][q.entity_id] = r._lua.table(1, 1); G["OnSpawned"](m[1], r._lua.table(G["Entity"](q.entity_id)), "clone")
def body_step(dt):
    """one step of the game's bodies"""
    S = St(); W = S["walker"] if S is not None else None; e = w.entities.get(int(W["e"]["_id"])) if W is not None else walker; h = (W["h"] if W is not None else .26) / 2
    if e is not None and G["__FRZ"][e.entity_id] != 1:
        V = G["__VEL"][e.entity_id]; vx, vy = (V[1], V[2]) if V is not None else (0.0, 0.0); vy -= 9.8 * dt
        if RUB and vy <= 0 and e.position_y <= FLOOR(e.position_x) + h + .004: vx = 0.0 if abs(vx) <= RUB * dt else vx - math.copysign(RUB * dt, vx)       # (first the friction, then the way: like the game's bodies)
        x, y = e.position_x + vx * dt, e.position_y + vy * dt
        fl = FLOOR(x) + h
        if y < fl and e.position_y >= fl - .3:
            y, vy = fl, 0.0
        if vx and WALL and any(a < x + (.21 if vx > 0 else -.21) < b for a, b in WALL): x, vx = e.position_x, 0.0
        e.position_x, e.position_y = x, y; G["__VEL"][e.entity_id] = r._lua.table(vx, vy)
    for b in LIVINGS:
        fr = [e for e in b.p.values() if valid(e) and G["__FRZ"][e.entity_id] != 1]
        if len(fr) < len(b.p): b.v = [0.0, 0.0]
        vs = [(G["__VEL"][e.entity_id][1], G["__VEL"][e.entity_id][2]) for e in fr if G["__VEL"][e.entity_id] is not None]
        if vs: b.v = [sum(v[0] for v in vs) / len(vs), sum(v[1] for v in vs) / len(vs)]
        if b.goal is not None: b.v[0] = b.goal
        g = [e for e in fr if G["__GRAV"][e.entity_id] is None or G["__GRAV"][e.entity_id] > 0]
        low = min([e.position_y for e in fr] or [9]) - .06 * b.size
        if g and (low > 0.002 or b.v[1] > 0): b.v[1] -= 9.8 * dt * len(g) / max(1, len(b.p))
        elif low <= 0.002 and b.v[1] <= 0: b.v[1] = 0.0; b.v[0] *= .8 if b.goal is None else 1
        for e in fr:
            e.position_x += b.v[0] * dt; e.position_y = e.position_y + b.v[1] * dt; e.velocity_x, e.velocity_y = b.v
            if G["__VEL"][e.entity_id] is not None: G["__VEL"][e.entity_id] = r._lua.table(b.v[0], b.v[1])
        low = min([e.position_y for e in fr] or [9]) - .06 * b.size
        if low < 0:
            for e in fr: e.position_y -= low
        if fr: b.root.position_x, b.root.position_y = b.p["UpperBody"].position_x, b.p["UpperBody"].position_y
    for c in CRATES + SABERS:
        if not valid(c) or G["__FRZ"][c.entity_id] == 1: continue
        v = G["__VEL"][c.entity_id]; vx, vy = (v[1], v[2]) if v is not None else (0.0, 0.0)
        if not (G["__GRAV"][c.entity_id] == 0): vy -= 9.8 * dt
        c.position_x += vx * dt; c.position_y += vy * dt
        if c in CRATES and c.position_y < .25: c.position_y = .25; vy = 0; vx *= .9
        c.velocity_x, c.velocity_y = vx, vy; G["__VEL"][c.entity_id] = r._lua.table(vx, vy)
WALL = []; HOOKS = []
def frame():
    CLK["f"] += 1; t = T0 + CLK["f"] * FDT; k = int(t * PHYS + 1e-7)
    if k != CLK["k"]:
        # (fewer pictures than body steps: several steps between two pictures, as in the game)
        for _ in range(1 if CLK["k"] < 0 else min(4, k - CLK["k"])): body_step(1 / PHYS)
        CLK["k"] = k
        if k % 6 == 0: INS["array_entity"]["living"], INS["array_entity"]["inside"] = inside()
    for h in HOOKS: h(t - T0)
    w.elapsed_time = t; CLK["ticks"] += TPS * FDT; n = int(CLK["ticks"] + 1e-6); CLK["ticks"] -= n
    for _ in range(n): r.run_tick(INS); created()
    b = G["__yoru_bud"]
    if b is not None: CALLS.append(b["n"]); S = St(); KIND.append((S["act"]["kind"] if S["act"] is not None else "-"))
def frames(n):
    for _ in range(int(n)): frame()
def secs(t): frames(round(t * FPS))
def press(el, hold=5):
    G["__BTN"][el] = True; frames(hold); G["__BTN"][el] = False
KEEPS = os.environ.get("KEEPS", "0") == "1"; RUB = float(os.environ.get("RUB", "0"))      # (KEEPS=1: the stick keeps its last direction when it is let go, as in the real game)
def stick(x, y=0):
    on = x != 0 or y != 0
    if on or not KEEPS: G["__JX"], G["__JY"] = x, y
    if G["__JA"] is not None: G["__JA"] = 1 if on else 0
    G["__TC"], G["__TUI"] = (1, 1) if on else (0, 0)
def shot(d, part=0, n=1): NUM["dmg%d" % (part + 1)] += d; NUM["hits%d" % (part + 1)] += n
# (an order over 100000: the picture is in the layer in front of the ground)
def snap():
    out = []
    for b in LIVINGS:
        for n, e in b.p.items():
            k = G["__COL"][e.entity_id]; k = 1 if k is None else tuple(round(k[i], 3) for i in (1, 2, 3))
            if valid(e) and G["__VIS"][e.entity_id] != 0: out.append(["melon:" + n, round(e.position_x, 4), round(e.position_y, 4), round(G["__ANG"][e.entity_id] or 0, 2), b.size * b.own, b.size, k, 1, G["__SL"][e.entity_id] or ORDER0[n]])
    for c in CRATES:
        if valid(c) and G["__VIS"][c.entity_id] != 0: k = G["__COL"][c.entity_id]; out.append(["box", round(c.position_x, 4), round(c.position_y, 4), round(G["__ANG"][c.entity_id] or 0, 2), round((c.scale_x or .5) / .5, 3), round((c.scale_y or .5) / .5, 3), 1 if k is None else tuple(round(k[i], 3) for i in (1, 2, 3)), 1, G["__SL"][c.entity_id] or 0])
    for cid, o in cars.items():
        if G["__VIS"][cid] != 1: continue
        e = w.entities[cid]; q = G["__SCL"][cid]; k = G["__COL"][cid]
        if q is None: continue
        o = (G["__SL"][cid] or o) + (100000 if G["__SLN"][cid] == "FrontGroundItem" else 0); col = tuple(round(k[i], 3) for i in (1, 2, 3)) if k is not None else (1, 1, 1)
        out.append([TEXOF[cid], round(e.position_x, 4), round(e.position_y, 4), round(G["__ANG"][cid] or 0, 2), round(q[1], 4), round(q[2], 4), col, k[4] if k is not None else 1, o])
    return out
def logs(): return [str(l)[9:-2] if str(l).startswith("(") else str(l) for l in r.logs]
def errors(): return [l for l in logs() if "error" in l]
RES = []
def check(name, ok, info=""): RES.append((name, bool(ok))); print(("  ok   " if ok else "  FAIL ") + name + ("  | " + str(info) if info != "" else ""))
def finish(tag):
    e = errors(); check("no errors in the log", not e, e[:3] if e else ""); bad = [n for n, o in RES if not o]; C = CALLS[60:] or [0]
    print("%s: %d checks, %d failed %s | calls a picture: mean %.1f, highest %d" % (tag, len(RES), len(bad), bad, sum(C) / len(C), max(C)))
