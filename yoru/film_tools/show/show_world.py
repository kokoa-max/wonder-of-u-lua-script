# for the showcase: exec this after yoru/world.py. Livings that go limp when he has cut them and come apart where the blade went through, a living with a gun,
# a recorder of everything the chip tells its synthesizers.
import random as _rnd
RN = _rnd.Random(int(os.environ.get("SEED", "3")))
# ---- 1. a living as sticks: every part is a stick between two points (in its own coordinates, the hip is 0, 0)
STICK = {"LowerBody": ((0, 0), (0, .16)), "MiddleBody": ((0, .16), (0, .336)), "UpperBody": ((0, .336), (0, .512)), "Head": ((0, .512), (0, .735)),
         "ArmF": ((0, .47), (0, .215)), "ArmB": ((0, .47), (0, .215)), "HandF": ((0, .215), (.01, -.045)), "HandB": ((0, .215), (.01, -.045)),
         "LegF": ((0, 0), (0, -.26)), "LegB": ((0, 0), (0, -.26)), "LowerLegF": ((0, -.26), (0, -.52)), "LowerLegB": ((0, -.26), (0, -.52)),
         "FootF": ((0, -.52), (.09, -.555)), "FootB": ((0, -.52), (.09, -.555))}
# joint: part, its end, the part it hangs on, where on that one (0 = first end, 1 = second end), how far it may bend (degrees, forwards is plus)
JOINT = [("MiddleBody", 0, "LowerBody", 1.0, -30, 30), ("UpperBody", 0, "MiddleBody", 1.0, -30, 30), ("Head", 0, "UpperBody", 1.0, -45, 45),
         ("ArmF", 0, "UpperBody", .76, -999, 999), ("ArmB", 0, "UpperBody", .76, -999, 999), ("HandF", 0, "ArmF", 1.0, -5, 135), ("HandB", 0, "ArmB", 1.0, -5, 135),
         ("LegF", 0, "LowerBody", 0.0, -40, 110), ("LegB", 0, "LowerBody", 0.0, -40, 110), ("LowerLegF", 0, "LegF", 1.0, -130, 4), ("LowerLegB", 0, "LegB", 1.0, -130, 4),
         ("FootF", 0, "LowerLegF", 1.0, -35, 35), ("FootB", 0, "LowerLegB", 1.0, -35, 35)]
WEIGHT = {"LowerBody": 2.2, "MiddleBody": 2.0, "UpperBody": 2.4, "Head": 1.5}
def wrap(a): return (a + 180) % 360 - 180
class Doll:
    def __init__(s, b):
        s.b, s.cut, s.cutT, L = b, set(), {}, b.size; s.P, s.V, s.last = {}, {}, {}
        for n, (A, B) in STICK.items():
            e = b.p[n]; a = math.radians(G["__ANG"][e.entity_id] or 0); c0 = SK[n]; pts = []
            for q in (A, B):
                dx, dy = b.own * (q[0] - c0[0]) * L, (q[1] - c0[1]) * L; pts.append([e.position_x + dx * math.cos(a) - dy * math.sin(a), e.position_y + dx * math.sin(a) + dy * math.cos(a)])
            v = G["__VEL"][e.entity_id]; vx, vy = (v[1], v[2]) if v is not None and G["__FRZ"][e.entity_id] != 1 else b.v
            s.P[n] = pts; s.V[n] = [[vx + RN.uniform(-.5, .5), vy + RN.uniform(-.3, .3)] for _ in pts]
            s.last[n] = (e.position_x, e.position_y, v and v[1], v and v[2])
        s.len = {n: math.dist(*p) for n, p in s.P.items()}; s.ang0 = {n: math.degrees(math.atan2(B[1] - A[1], b.own * (B[0] - A[0]))) for n, (A, B) in STICK.items()}
    def turn(s, n): A, B = s.P[n]; return math.degrees(math.atan2(B[1] - A[1], B[0] - A[0])) - s.ang0[n]
    def at(s, n, t): A, B = s.P[n]; return A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t
    def step(s, dt):
        b, SUB = s.b, 3; h = dt / SUB; pin = set()
        for n, e in b.p.items():
            if not valid(e): continue
            i = e.entity_id; lx, ly, lvx, lvy = s.last[n]; dx, dy = e.position_x - lx, e.position_y - ly
            if abs(dx) + abs(dy) > 1e-6:                      # the script has put it somewhere else
                for q in s.P[n]: q[0] += dx; q[1] += dy
            v = G["__VEL"][i]
            if v is not None and (v[1] != lvx or v[2] != lvy):   # the script has given it a speed
                for q in s.V[n]: q[0], q[1] = v[1] + RN.uniform(-.4, .4), v[2] + RN.uniform(-.4, .4)
            if G["__FRZ"][i] == 1: pin.add(n); s.V[n] = [[0, 0], [0, 0]]
        for _ in range(SUB):
            old = {n: [list(q) for q in p] for n, p in s.P.items()}
            for n, p in s.P.items():
                if n in pin: continue
                g = G["__GRAV"][b.p[n].entity_id]; g = 9.8 * (1 if g is None else g)
                for q, v in zip(p, s.V[n]): v[1] -= g * h; v[0] *= .9985; v[1] *= .9985; q[0] += v[0] * h; q[1] += v[1] * h
            for it in range(7):
                for n, p in s.P.items():
                    if n in pin: continue
                    A, B = p; dx, dy = B[0] - A[0], B[1] - A[1]; d = math.hypot(dx, dy) or 1e-6; k = (d - s.len[n]) / d * .5; A[0] += dx * k; A[1] += dy * k; B[0] -= dx * k; B[1] -= dy * k
                for j, (n, end, m, t, lo, hi) in enumerate(JOINT):
                    if j in s.cut: continue
                    wn, wm = (0 if n in pin else 1 / WEIGHT.get(n, 1)), (0 if m in pin else 1 / WEIGHT.get(m, 1))
                    if wn + wm == 0: continue
                    mx, my = s.at(m, t); q = s.P[n][end]; dx, dy = mx - q[0], my - q[1]; a, c = wn / (wn + wm), wm / (wn + wm); q[0] += dx * a; q[1] += dy * a
                    A, B = s.P[m]; u = t if t > .5 else 1 - t; o = (B, A) if t > .5 else (A, B); o[0][0] -= dx * c * u; o[0][1] -= dy * c * u; o[1][0] -= dx * c * (1 - u); o[1][1] -= dy * c * (1 - u)
                    if it % 2 == 0 and hi < 900:
                        f = wrap(s.turn(n) - s.turn(m)) * b.own; g_ = max(lo, min(hi, f)) - f
                        if g_ and wn:
                            w_ = math.radians(g_ * b.own * .35); c_, s_ = math.cos(w_), math.sin(w_); O, Q = s.P[n][end], s.P[n][1 - end]; dx, dy = Q[0] - O[0], Q[1] - O[1]; Q[0], Q[1] = O[0] + dx * c_ - dy * s_, O[1] + dx * s_ + dy * c_
                for n, p in s.P.items():
                    if n in pin: continue
                    low = (.075 if n in WEIGHT else .045) * b.size
                    for q in p:
                        if q[1] < low: q[1] = low
            for n, p in s.P.items():
                if n in pin: continue
                low = (.075 if n in WEIGHT else .045) * b.size
                for q, o, v in zip(p, old[n], s.V[n]):
                    v[0], v[1] = (q[0] - o[0]) / h, (q[1] - o[1]) / h
                    if q[1] <= low + 1e-4: v[0] *= .86; v[1] = max(v[1], 0) * .25
                    sp = math.hypot(*v)
                    if sp > 16: v[0] *= 16 / sp; v[1] *= 16 / sp
        for n, e in b.p.items():
            if not valid(e): continue
            i = e.entity_id; th = math.radians(s.turn(n)); A0, C0 = STICK[n][0], SK[n]; dx, dy = b.own * (C0[0] - A0[0]) * b.size, (C0[1] - A0[1]) * b.size; A = s.P[n][0]
            e.position_x, e.position_y = A[0] + dx * math.cos(th) - dy * math.sin(th), A[1] + dx * math.sin(th) + dy * math.cos(th); G["__ANG"][i] = wrap(math.degrees(th))
            vx, vy = (s.V[n][0][0] + s.V[n][1][0]) / 2, (s.V[n][0][1] + s.V[n][1][1]) / 2; e.velocity_x, e.velocity_y = vx, vy; G["__VEL"][i] = r._lua.table(vx, vy); s.last[n] = (e.position_x, e.position_y, vx, vy)
        u = b.p["UpperBody"]; b.root.position_x, b.root.position_y = u.position_x, u.position_y; b.v = [u.velocity_x, u.velocity_y]
    def blade(s, x, y, t, far=.42):
        """a blade is at (x, y): the joint nearest to it comes apart"""
        best = None
        for j, (n, end, m, k, lo, hi) in enumerate(JOINT):
            if j in s.cut: continue
            q = s.P[n][end]; d = math.hypot(q[0] - x, q[1] - y)
            if d < far and (best is None or d < best[0]): best = (d, j, n)
        if best:
            s.cut.add(best[1]); s.n = getattr(s, "n", 0) + 1; d = 1 if s.P[best[2]][0][0] > St()["A"]["x"] else -1
            for q in s.V[best[2]]: q[0] += d * RN.uniform(.6, 2.0); q[1] += RN.uniform(.8, 2.6)
        return best
_step0 = body_step
def body_step(dt):
    global LIVINGS
    A = LIVINGS; LIVINGS = [b for b in A if getattr(b, "doll", None) is None]; _step0(dt); LIVINGS = A
LIGHT = set()
def created():
    """what the script asks the game to make: plates, Energy Sabers and (new here) the game's Sword"""
    global seen_create, seen_clone
    cr = G["__CREATES"]
    while cr[seen_create + 1] is not None:
        m = cr[seen_create + 1]; seen_create += 1; nm = m[2].lower()
        if "plate" in nm: q = w.spawn_entity("crate", m[3], m[4], dynamic=False); q.name = {"plastic_plate": "Plastic Plate", "metal_plate": "Metal Plate"}[nm]; MADE.append(q); G["__SCL"][q.entity_id] = r._lua.table(1, 1)
        elif nm in ("energy_saber", "sword"):
            q = w.spawn_entity("crate", m[3], m[4], dynamic=False, scale_x=1, scale_y=1); q.name = "Energy Saber" if nm == "energy_saber" else "Sword"; SABERS.append(q)
            if nm == "sword": LIGHT.add(q.entity_id)
        else: G["OnSpawned"](m[1], r._lua.table(), "unknown alias"); continue
        G["OnSpawned"](m[1], r._lua.table(G["Entity"](q.entity_id)), "create")
    cl = G["__CLONES"]
    while cl[seen_clone + 1] is not None:
        m = cl[seen_clone + 1]; seen_clone += 1
        q = w.spawn_entity("crate", m[3], m[4], dynamic=False); q.name = "Plastic Plate"; MADE.append(q); G["__SCL"][q.entity_id] = r._lua.table(1, 1); G["OnSpawned"](m[1], r._lua.table(G["Entity"](q.entity_id)), "clone")
SAB = {}
def dolls(t):
    for c in SABERS:
        if not valid(c) or c.entity_id in LIGHT: continue      # (the light sword only wounds)
        x, y = c.position_x, c.position_y; ox, oy = SAB.get(c.entity_id, (x, y)); SAB[c.entity_id] = (x, y)
        if y > 14 or math.hypot(x - ox, y - oy) < 1e-3 and not getattr(c, "_new", False): continue
        far = math.hypot(x - ox, y - oy); n = max(1, min(8, int(far / .3)))
        for b in LIVINGS:
            if math.hypot(b.x() - x, b.y() - y) > 6 + far or t - getattr(b, "cutT", -9) < .10: continue
            for k in range(1, n + 1):
                px, py = ox + (x - ox) * k / n, oy + (y - oy) * k / n
                if abs(b.x() - px) < .55 and abs(b.y() - .2 - py) < .95:
                    if getattr(b, "doll", None) is None: b.doll = Doll(b)
                    if b.doll.blade(px, py, t): b.cutT = t
                    break
    for b in LIVINGS:
        if getattr(b, "doll", None) is None:
            if any(valid(e) for e in b.p.values()) and b.hp() <= 0: b.doll = Doll(b)
        if getattr(b, "doll", None) is not None: b.doll.step(FDT)
HOOKS.append(dolls)
# ---- 2. a living with a gun: its front arm is raised
GUNS, SHOTS = [], []
def gunner(b):
    G["__GUNS"] = 1; L = b.size; a, h = b.p["ArmF"], b.p["HandF"]; y0 = b.p["UpperBody"].position_y + (.47 - .424) * L; x0 = b.p["UpperBody"].position_x
    a.position_x, a.position_y = x0 + b.own * .125 * L, y0; h.position_x, h.position_y = x0 + b.own * .375 * L, y0
    for e in (a, h): G["__ANG"][e.entity_id] = b.own * 90
    GUNS.append(b)
def muzzle(b): h = b.p["HandF"]; a = math.radians((G["__ANG"][h.entity_id] or 0) - 90); return h.position_x + math.cos(a) * .42, h.position_y + math.sin(a) * .42 + .055
def fire(b, dmg, part=0, speed=.62):
    """it shoots at him: a bullet that flies, and when it is there the chip's Damage Sensor counts it"""
    x, y = muzzle(b); SHOTS.append(dict(x=x, y=y, d=1 if St()["A"]["x"] > x else -1, dmg=dmg, part=part, v=speed, hit=False, n=0))
def bullets(t):
    for q in SHOTS:
        q["n"] += 1; q["x"] += q["d"] * q["v"]
        if not q["hit"] and (q["x"] - St()["A"]["x"]) * q["d"] >= -.15: q["hit"] = True; shot(q["dmg"], q["part"]); q["n"] = 999 if St()["t"] < St()["cd"]["dodge"] else q["n"]      # (he cannot dodge now: it stays in him)
    SHOTS[:] = [q for q in SHOTS if q["n"] < 26]
HOOKS.append(bullets)
def extras():
    out = []
    for b in GUNS:
        h = b.p["HandF"]
        if valid(h): x, y = muzzle(b); a = (G["__ANG"][h.entity_id] or 0) - b.own * 90; out.append(["gun", round(x - math.cos(math.radians(a)) * b.own * .17, 4), round(y - .035 - math.sin(math.radians(a)) * b.own * .17, 4), round(a, 2), b.own, 1, 1, 1, 3])
    for q in SHOTS:
        if q["n"] <= 2: out.append(["flash", round(q["x"] - q["d"] * q["v"] * q["n"], 4), round(q["y"], 4), q["n"] * 37, 1, 1, 1, 1, 4])
        out.append(["bullet", round(q["x"], 4), round(q["y"], 4), 0, q["d"], 1, 1, 1, 9400])
    return out
# ---- 3. what the chip tells its eight synthesizers
VOI = {1000 + i: {"on": 0, "wave type": 0, "pitch": .5, "volume": 0} for i in range(8)}; SVN = [0]
def voices():
    sv = G["__SV"]
    while sv[SVN[0] + 1] is not None:
        SVN[0] += 1; i, q = str(sv[SVN[0]]).split(":", 1); k, v = q.split("=", 1)
        try: i = int(float(i))
        except ValueError: continue
        if i in VOI and k in VOI[i]: VOI[i][k] = float(v)
    for i, V in VOI.items(): V["on"] = 1 if G["__SWITCH"][i] in (1, True) else 0
    return [[V["on"], int(V["wave type"]), round(V["pitch"], 3), round(V["volume"], 1)] if V["on"] else 0 for V in VOI.values()]
