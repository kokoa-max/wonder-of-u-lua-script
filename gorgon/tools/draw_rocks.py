"""Draws groups of fitted stones. A mod has its own body, bigger and differently built than the game's melon, so no picture of a finished statue can fit it. Instead the script measures each
part of its body and lays one of these groups over it, as wide and as long as that part is: a thin arm becomes a chain of stones, a thigh a pile of them, a head a few big ones.
Every stone is cut like the statues (see draw_stone.py): the same eight tones, the same light from the front and above, flat faces, a dark joint between two stones.
The groups differ in how big they are, so the stones are about as big on a slim body as on a huge one:
  rkc = a chain (thin arms and legs), rka = arms, rkl = thighs and shins, rkb = chest, belly, hips, rkh = heads, rks = small parts.
Usage: python draw_rocks.py <textures dir>      (needs Pillow and numpy)"""
import math, os, random, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import draw_stone as D
LX, LY, LZ = D.LIGHT; R2 = math.pi / 180
# name: width, height (dots), stones in each row from top to bottom, how round its corners are (dots), random number
GROUPS = {
    "rkc1": (10, 36, [1, 1, 1, 1, 1], 4, 3), "rkc2": (10, 36, [1, 1, 1, 1], 4, 14),
    "rka1": (16, 38, [1, 2, 1, 2, 1], 6, 5), "rka2": (16, 38, [2, 1, 2, 1], 6, 27),
    "rkl1": (30, 42, [2, 2, 3, 2], 9, 8), "rkl2": (30, 42, [2, 3, 2, 2], 9, 33),
    "rkb1": (27, 26, [2, 2, 2], 8, 12), "rkb2": (27, 26, [2, 3, 2], 8, 41),
    "rkh1": (27, 29, [2, 2, 2], 11, 9), "rks1": (14, 15, [1, 2], 5, 6)}
P = dict(bevel=2.8, gap=.55, jit=1.0, base=.55, gain=5.6, side=.9, own=1.0, corners=3, cutlo=.80, cuthi=.94, weight=.28, dent=1.5, crack=.45)
def seeds(w, h, rows, r):
    """where the stones sit: rows that are not straight, and stones of different sizes"""
    hs = [r.uniform(.75, 1.35) for _ in rows]; s = sum(hs); y = h / 2; S = []
    for k, n in enumerate(rows):
        q = hs[k] / s * h; ws = [r.uniform(.7, 1.4) for _ in range(n)]; t = sum(ws); x = -w / 2
        for a in ws: S.append([x + a / t * w / 2 + r.uniform(-1, 1) * P["jit"], y - q / 2 + r.uniform(-1.6, 1.6) * P["jit"] * (n > 1)]); x += a / t * w
        y -= q
    return S
def outline(w, h, c):
    """the line round the whole group: a box with round corners, as places with the direction that points outwards"""
    L = []; a, b = w / 2, h / 2
    for t in np.linspace(-1, 1, 9): L += [(a, t * (b - c), 1, 0), (-a, t * (b - c), -1, 0), (t * (a - c), b, 0, 1), (t * (a - c), -b, 0, -1)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            for g in (18, 36, 54, 72): nx, ny = sx * math.cos(g * R2), sy * math.sin(g * R2); L.append((sx * (a - c) + nx * c, sy * (b - c) + ny * c, nx, ny))
    return L
def group(name):
    w, h, rows, rc, sd = GROUPS[name]; r = random.Random(sd); S = seeds(w, h, rows, r); W8 = [r.uniform(-1, 1) * P["weight"] * w * h / len(S) for _ in S]; O = outline(w, h, rc)
    X_, Y_ = np.meshgrid(np.arange(w) + .5 - w / 2, h / 2 - np.arange(h) - .5)
    for _ in range(2):                                # (each stone moves to the middle of its own room)
        own = np.array([(X_ - x) ** 2 + (Y_ - y) ** 2 - q for (x, y), q in zip(S, W8)]).argmin(0); S = [[.5 * x + .5 * X_[own == k].mean(), .5 * y + .5 * Y_[own == k].mean()] if (own == k).any() else [x, y] for k, (x, y) in enumerate(S)]
    T = np.full((h + 2, w + 2), -1); U, V = np.meshgrid(np.arange(w + 2) + .5 - w / 2 - 1, h / 2 + 1 - np.arange(h + 2) - .5); solid = np.zeros(T.shape, bool); stones = []
    near_ = [min(range(len(S)), key=lambda k: (S[k][0] - q[0]) ** 2 + (S[k][1] - q[1]) ** 2 - W8[k]) for q in O]
    for k, (x, y) in enumerate(S):
        # the sides of a stone: between it and each neighbour, the line round the whole group (a bit further in for some of them), and a few corners knocked off
        E = []
        for m, (a, b) in enumerate(S):
            if m != k: dx, dy = a - x, b - y; q = math.hypot(dx, dy); E.append((dx / q, dy / q, (q * q + W8[k] - W8[m]) / (2 * q) - P["gap"]))
        dent = r.uniform(0, P["dent"]); E += [(nx, ny, (px - x) * nx + (py - y) * ny - dent) for (px, py, nx, ny), q in zip(O, near_) if q == k]; E += [(1, 0, w / 2 - x), (-1, 0, w / 2 + x), (0, 1, h / 2 - y), (0, -1, h / 2 + y)]
        def reach(a): c, s = math.cos(a), math.sin(a); return min(d / (nx * c + ny * s) for nx, ny, d in E if nx * c + ny * s > .05)
        cs = [(a, reach(a * R2)) for a in range(0, 360, 6)]; far = sorted((c for i, c in enumerate(cs) if c[1] >= cs[i - 1][1] and c[1] > cs[(i + 1) % 60][1]), key=lambda c: -c[1])[:int(P["corners"])]
        for a, q in far: a2 = a + r.uniform(-18, 18); E.append((math.cos(a2 * R2), math.sin(a2 * R2), q * r.uniform(P["cutlo"], P["cuthi"])))
        Z = np.array([d - (nx * (U - x) + ny * (V - y)) for nx, ny, d in E]); near = Z.min(0); side = Z.argmin(0); inn = near > 0
        if not inn.any(): continue
        bev = P["bevel"] * r.uniform(.75, 1.25) * min(1, math.sqrt(inn.sum()) / 9.5); tx, ty = r.uniform(-.28, .28), r.uniform(-.2, .3); t = np.zeros(T.shape)
        for i, (nx, ny, d) in enumerate(E): m = inn & (near < bev) & (side == i); f = 1.1 + .25 * math.sin(i * 2.4 + k); q = math.sqrt(1 + f * f); t[m] = (nx * f * LX + ny * f * LY + LZ) / q
        m = inn & (near >= bev); t[m] = (tx * LX + ty * LY + LZ) / math.sqrt(1 + tx * tx + ty * ty)
        tone = P["base"] + P["gain"] * t + r.uniform(-.5, .5) * P["own"] + P["side"] * (.6 * U / (w / 2) + .36 * V / (h / 2)); T[inn] = np.clip(np.round(tone[inn]), 1, 7).astype(int); solid |= inn; stones.append((inn, near))
    return T, solid, stones, r
def finish(T, solid, stones, r):
    """dark joints between the stones, a dark line round the whole group, some cracks, a bright corner on some of them"""
    h, w = T.shape; sh = lambda M, dx, dy: np.roll(np.roll(M, dx, 1), dy, 0); T = T.copy()
    for inn, near in stones:
        js, is_ = np.nonzero(inn); n = len(js)
        if n < 30: continue
        lit = max(zip(is_, js), key=lambda q: q[0] * LX - q[1] * LY)
        if r.random() < .6: T[lit[1], lit[0]] = 7
        if r.random() < P["crack"] and n > 55:        # a crack: from the edge inwards, in short bends
            i, j = r.choice([(a, b) for a, b in zip(is_, js) if near[b, a] < 1.0]); cx, cy = is_.mean(), js.mean(); z = 1
            for _ in range(r.randint(3, 6)):
                if 0 <= i < w and 0 <= j < h and inn[j, i]: T[j, i] = max(1, T[j, i] - 3)
                ang = math.atan2(cy - j, cx - i) + z * r.uniform(.2, .9); z = -z; i += int(round(math.cos(ang))); j += int(round(math.sin(ang)))
    edge = ~solid & (sh(solid, 1, 0) | sh(solid, -1, 0) | sh(solid, 0, 1) | sh(solid, 0, -1)); T[edge] = 0
    # what is enclosed by stones is dark, so the group is one solid piece; the line round it is lighter where the light falls on it
    free = np.pad(T < 0, 1, constant_values=True); seen = np.zeros(free.shape, bool); st = [(0, 0)]; seen[0, 0] = True
    while st:
        j, i = st.pop()
        for a, b in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if 0 <= a < free.shape[0] and 0 <= b < free.shape[1] and free[a, b] and not seen[a, b]: seen[a, b] = True; st.append((a, b))
    T[(T < 0) & ~seen[1:-1, 1:-1]] = 0
    for j, i in zip(*np.nonzero(edge)):
        if max([dx * LX + dy * LY for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)) if seen[j + 1 - dy, i + 1 + dx]] or [-9]) > .3: T[j, i] = 1
    return T
if __name__ == "__main__":
    OUT = sys.argv[1] if len(sys.argv) > 1 else "textures"
    for kv in sys.argv[2:]: k, v = kv.split("="); P[k] = float(v)
    for n in GROUPS: im = D.show(finish(*group(n))); im = im.crop(im.getbbox()); im.save(os.path.join(OUT, n + ".png")); print(n, im.size, end="  ")
    print()
