"""Draws the stone. A living that has looked into his eyes keeps its own body: the script freezes it in one of three poses of fright and darkens it, and these pictures lay the stone over
it, dot by dot, exactly inside the shape that all livings of the game share. What sticks out of that shape (the spikes of a cactus, a leaf, a stem) stays the living's own.
Drawn the way pixel artists draw stone (notes from tutorials, and from measuring the stone of three free games):
  * one block of stone for the whole figure, few tones, the shadows bluish violet, the light warm; about half of it lies in shadow, only a fifth is bright
  * one light (it comes from him, from the front and above): every limb has a lit side and a dark side, and throws a shadow on what is behind it
  * carved faces with ONE flat tone each instead of single specks; a light ridge here and there, a little bounced light on the dark side
  * few cracks: they begin at an edge, run in squiggles, fork like a Y, and the lip that looks into the light shines
Also: the pieces a statue breaks into, loose stone chips, dust. Writes where every body part is in each pose (poses.json).
Usage: python draw_stone.py <textures dir>      (needs Pillow and numpy)"""
import json, math, os, random, sys
import numpy as np
from PIL import Image
PX = 1 / 51.1; DOT = PX / 2; R2 = math.pi / 180
# lean: + = backwards. t, k = thigh forward, knee bent; a, e = arm forward, elbow bent; h = the head tilted back; f = the feet against the shins
POSES = [
    dict(name="shield", lean=13, h=10, tF=26, kF=34, tB=-16, kB=10, aF=88, eF=62, aB=104, eB=52, fF=8, fB=26),       # both hands up before his eyes
    dict(name="keepoff", lean=9, h=4, tF=34, kF=10, tB=-22, kB=22, aF=84, eF=6, aB=66, eB=88, fF=-24, fB=44),        # one hand stretched out: stay away
    dict(name="cower", lean=-12, h=-14, tF=86, kF=92, tB=6, kB=98, aF=122, eF=84, aB=150, eB=70, fF=6, fB=52)]           # down on one knee, arms over his head
SIZE = {"Head": (20, 20), "UpperBody": (16, 20), "MiddleBody": (16, 20), "LowerBody": (16, 18), "Leg": (8, 27), "LowerLeg": (8, 27), "Foot": (14, 6), "Arm": (8, 27), "Hand": (10, 26)}
ORDER = ["ArmB", "HandB", "LegB", "LowerLegB", "FootB", "LowerBody", "MiddleBody", "UpperBody", "Head", "LowerLegF", "FootF", "LegF", "ArmF", "HandF"]
GROUP = {"ArmB": 0, "HandB": 0, "LegB": 1, "LowerLegB": 1, "FootB": 1, "LowerBody": 2, "MiddleBody": 2, "UpperBody": 2, "Head": 3, "LowerLegF": 4, "FootF": 4, "LegF": 4, "ArmF": 5, "HandF": 5}
CELLS = {"Head": (10, 10), "UpperBody": (8, 10), "MiddleBody": (8, 10), "LowerBody": (8, 9), "Leg": (4, 13), "LowerLeg": (4, 13), "Foot": (7, 3), "Arm": (4, 13), "Hand": (5, 13)}
kind = lambda n: n if n in CELLS else n[:-1]
def rot(x, y, a): c, s = math.cos(a * R2), math.sin(a * R2); return x * c - y * s, x * s + y * c
def places(q):
    L = {}
    for n, h in (("LowerBody", .072), ("MiddleBody", .248), ("UpperBody", .424)): L[n] = rot(0, h, q["lean"]) + (q["lean"],)
    nx, ny = rot(0, .518, q["lean"]); X, Y = rot(0, .104, q["lean"] + q["h"]); L["Head"] = (nx + X, ny + Y, q["lean"] + q["h"])
    for c in "FB":
        a = q["t" + c]; dx, dy = math.sin(a * R2), -math.cos(a * R2); L["Leg" + c] = (dx * .13, dy * .13, a); kx, ky = dx * .26, dy * .26
        b = a - q["k" + c]; ex, ey = math.sin(b * R2), -math.cos(b * R2); L["LowerLeg" + c] = (kx + ex * .13, ky + ey * .13, b); ax, ay = kx + ex * .26, ky + ey * .26
        g = b + q["f" + c]; fx, fy = rot(.03, -.03, g); L["Foot" + c] = (ax + fx, ay + fy, g)
        sx, sy = rot(0, .47, q["lean"]); a = q["lean"] + q["a" + c]; dx, dy = math.sin(a * R2), -math.cos(a * R2); L["Arm" + c] = (sx + dx * .126, sy + dy * .126, a)
        b = a + q["e" + c]; gx, gy = math.sin(b * R2), -math.cos(b * R2); L["Hand" + c] = (sx + dx * .255 + gx * .129, sy + dy * .255 + gy * .129, b)
    return L
def lowest(L):
    lo = 9
    for n, (x, y, a) in L.items():
        w, h = SIZE[n] if n in SIZE else SIZE[n[:-1]]
        for i in (-1, 1):
            for j in (-1, 1): lo = min(lo, y + rot(i * w * DOT / 2, j * h * DOT / 2, a)[1])
    return lo
def solid(n, i, j):
    n = kind(n)
    if n == "Head": return not (i in (0, 9) and j in (0, 9))
    if n == "Hand": return i < 4 or j >= 9
    if n == "Foot": return i < 6 or j > 0
    return True
# seven tones: violet shadows, neutral middle, warm light
TONE = [(33, 30, 43), (56, 54, 70), (86, 85, 102), (118, 117, 126), (153, 150, 148), (190, 185, 170), (221, 214, 190), (246, 242, 224)]
LIGHT = np.array([.58, .62, .53]); LIGHT = LIGHT / np.linalg.norm(LIGHT); L2 = LIGHT[:2] / np.linalg.norm(LIGHT[:2])
# base, gain = how bright a face is (gain x how much it looks into the light); back = how much darker the limbs behind him are; cuts = how strongly the plates differ; shade = how dark a
# thrown shadow is; fall = how much darker he gets towards the feet; rough = borders between light and shadow wander (1) or are straight (0); streak = share of short flat streaks
P = dict(base=.95, gain=5.8, back=1.0, cuts=.55, shade=1.6, fall=1.3, rough=1, streak=.02)
TORSO = {"LowerBody": 0.0, "MiddleBody": 18.0, "UpperBody": 36.0}      # how far up on the one block of his body each part sits (dots)
def block(k, r):
    """a carved block. Returns a function (x, y) -> (a, b, which facet): (a, b, 1) is where the surface looks at that dot. Every block has four faces side by side (its front edge, the
    broad side, the side that turns away, its back edge) and is broken into plates from top to bottom; each plate is tilted a little, so its faces are a bit lighter or darker"""
    if k == "Head":
        hw, hh = 10, 10; pl = [(.16, .16, 5.0), (1.3, .1, 5 + 1.3 * (hw - 3.4)), (-.36, .05, 5 + .36 * -1.5), (-1.3, -.1, 5 + 1.3 * (hw - 3.4)), (.15, 1.3, 5 + 1.3 * (hh - 3.4)), (.1, -1.2, 5 + 1.2 * (hh - 2.6)), (-.9, .9, 5 + .9 * 11.6)]
        def f(x, y): z = [d - (a * x + b * y) for a, b, d in pl]; i = z.index(min(z)); return pl[i][0], pl[i][1], i
        return f
    hw, hh, cut, n, top, bot = {"Torso": (8, 29, (4.6, .4, -4.6), 6, 2.6, 3.0), "Foot": (7, 3, (4.2, 0, -4.6), 1, 1.4, 1.2), "Hand": (5, 13, (1.6, .2, -2.8), 2, 0, 2.4)}.get(k, (4, 13, (1.8, .2, -1.9), 2, 0, 0))
    ys, P1 = [], []                                   # the plates: where each one ends, how slanting, its tilt, how far its faces are shifted
    for i in range(n):
        ys.append((hh - 2 * hh * (i + r.uniform(.75, 1.2)) / n, r.choice((-1, 1)) * r.uniform(.3, .9)))
        P1.append((r.uniform(-.08, .08), (-1) ** (i + (r.random() < .25)) * r.uniform(.12, .30) * P["cuts"], r.randint(-1, 1) if hw > 5 else 0))
    ys[-1] = (-99, 0); rough = []
    for _ in range(3):
        o, v = [], 0
        while len(o) < 2 * hh + 12: v = max(-1, min(1, v + r.choice((-1, 1)))); o += [v] * r.randint(4, 9)
        rough.append(o)
    if P["rough"] == 0: rough = [[0] * 200] * 3
    def f(x, y):
        i = 0
        while y < ys[i][0] + ys[i][1] * x: i += 1
        g = [q[int(y + hh + 4)] for q in rough]; da, db, sh = P1[i]; c = 0 if x > cut[0] + sh + g[0] else 1 if x > cut[1] + sh + g[1] else 2 if x > cut[2] + sh + g[2] else 3; a = (1.25, .14, -.34, -1.15)[c]; b = 0.0
        if y > hh - top: return .2, 1.2, 90 + c
        if y < -hh + bot: return a * .4, -1.1, 95 + c
        return a + da, b + db, i * 4 + c
    return f
class Part:
    """one part of the body as a carved block: its dots, and for each dot which facet it lies on"""
    def __init__(s, n, place, r, pl):
        s.n, s.k = n, kind(n); s.x, s.y, s.a = place; w, h = CELLS[s.k]; s.w, s.h = w * 2, h * 2
        s.sol = np.array([[solid(n, i // 2, j // 2) for i in range(s.w)] for j in range(s.h)])
        s.u = (np.arange(s.w) + .5) - s.w / 2; s.v = s.h / 2 - (np.arange(s.h) + .5); U, V = np.meshgrid(s.u, s.v)      # dots from its middle, v = up
        off = TORSO.get(n); VV = V if off is None else V + off - 18.0 - 1; F = [[pl(x, y) for x, y in zip(ru, rv)] for ru, rv in zip(U, VV)]; A, C = np.array([[z[0] for z in w_] for w_ in F]), np.array([[z[1] for z in w_] for w_ in F]); s.f = np.array([[z[2] for z in w_] for w_ in F])
        c, q = math.cos(s.a * R2), math.sin(s.a * R2); s.c, s.q = c, q
        s.X, s.Y = s.x + (U * c - V * q) * DOT, s.y + (U * q + V * c) * DOT                                     # where every dot is
        nx, ny = A * c - C * q, A * q + C * c; s.lit = (nx * LIGHT[0] + ny * LIGHT[1] + LIGHT[2]) / np.sqrt(nx * nx + ny * ny + 1)
    def has(s, X, Y):
        """which of these places are on this part?"""
        dx, dy = (X - s.x) / DOT, (Y - s.y) / DOT; u, v = dx * s.c + dy * s.q, -dx * s.q + dy * s.c; i, j = np.floor(u + s.w / 2).astype(int), np.floor(s.h / 2 - v).astype(int)
        ok = (i >= 0) & (i < s.w) & (j >= 0) & (j < s.h); o = np.zeros(X.shape, bool); o[ok] = s.sol[j[ok], i[ok]]; return o
    def step(s, di, dj): c, q = s.c, s.q; return (di * c + dj * q) * DOT, (di * q - dj * c) * DOT               # one dot to the right / down on this part, in the world
def runs(r, n, on, off):
    """long and short pieces: a list of n yes/no in runs"""
    o, v = [], r.random() < .6
    while len(o) < n: o += [v] * r.randint(*(on if v else off)); v = not v
    return o[:n]
def carve(q, seed):
    """the tone of every dot of the statue: { part: (tones, or -1 = nothing) }"""
    r = random.Random(seed); L = places(q); tor = block("Torso", r); B = {n: Part(n, L[n], r, tor if n in TORSO else block(kind(n), r)) for n in ORDER}; T = {}; hi = max(p.Y.max() for p in B.values()); lo = min(p.Y.min() for p in B.values())
    for k, n in enumerate(ORDER):
        p = B[n]; g = GROUP[n]; back = n in ("ArmB", "HandB", "LegB", "LowerLegB", "FootB"); t = P["base"] + P["gain"] * p.lit - (P["back"] if back else 0) + P["fall"] * ((p.Y - lo) / (hi - lo) - .5)
        # what stands in front throws its shadow on it: close to its edge, on the side away from the light
        sh = np.zeros(p.X.shape, bool)
        for m in ORDER[k + 1:]:
            if GROUP[m] == g: continue
            if {GROUP[m], g} == {2, 3} : far = 3.0
            else: far = 2.6
            for d in (1.0, 1.8, far): sh |= B[m].has(p.X + L2[0] * d * DOT, p.Y + L2[1] * d * DOT)
        if n == "UpperBody": sh |= B["Head"].has(p.X + L2[0] * 3.6 * DOT, p.Y + L2[1] * 3.6 * DOT)
        t = np.where(sh, t - P["shade"], t); t = np.clip(np.round(t), 1, 6).astype(int); h, w = t.shape; flat = abs(p.c) > .7
        for _ in range(int(t.size * P["streak"] / 3)):
            i, j, m, up = r.randrange(w), r.randrange(h), r.randint(2, 5), r.choice((-1, -1, 1)); D = [(i + e, j) if flat else (i, j + e) for e in range(m)]
            D = [(a, b) for a, b in D if a < w and b < h and t[b, a] == t[min(j, h - 1), i]]
            if len(D) >= 2 and 2 <= t[j, i] <= 5:
                for a, b in D: t[b, a] += up
        T[n] = t
    # --- the outline of each limb, darker on the shadow side; a light ridge just inside it on the lit side, a little bounced light on the other
    for k, n in enumerate(ORDER):
        p = B[n]; g = GROUP[n]; same = [B[m] for m in ORDER if GROUP[m] == g]; t = T[n]; out = np.zeros(t.shape, bool); face = np.zeros(t.shape)
        inn = np.zeros(t.shape, bool); fi = np.zeros(t.shape)
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sx, sy = p.step(di, dj); f = (sx * L2[0] + sy * L2[1]) / DOT
            e = ~np.any([m.has(p.X + sx, p.Y + sy) for m in same], 0); out |= e; face = np.where(e, np.maximum(face, f + 2), face)
            e2 = ~np.any([m.has(p.X + 2 * sx, p.Y + 2 * sy) for m in same], 0); inn |= e2; fi = np.where(e2 & (np.abs(f + 2 - 0) > 0), np.maximum(fi, f + 2), fi)
        inn &= ~out; keep = runs(r, max(t.shape) * 2, (2, 5), (2, 6)); J, I = np.mgrid[0:t.shape[0], 0:t.shape[1]]; run = np.array(keep)[J if p.h > p.w else I]
        rid = inn & (fi - 2 > .45) & run; t = np.where(rid & (t >= 3), np.minimum(t + 1, 6 + (k % 3 == 0)), t)
        bnc = inn & (fi > 0) & (fi - 2 < -.35) & run; t = np.where(bnc & (t <= 2), t + 1, t)
        t = np.where(out, np.where(face - 2 > .5, 2, np.where(face - 2 > .1, 1, 0)), t); t[~p.sol] = -1; T[n] = t; p.out = out
    return B, T, L
def wander(B, T, n, side, at, m, r, forks=1):
    """a crack: it starts at an edge of this part (l, r, t, b = left, right, top, bottom; at = 0..1 along it), runs inwards in squiggles and forks like a Y"""
    p = B[n]; h, w = T[n].shape; go = {"l": 0, "r": 180, "t": 90, "b": 270}[side] + r.uniform(-28, 28); i, j = {"l": (0, at * h), "r": (w - 1, at * h), "t": (at * w, 0), "b": (at * w, h - 1)}[side]; D = []; W = [(int(i), int(j), go, m, forks)]
    while W:
        x, y, a, m, f = W.pop(); L = [(x, y)]; z = r.choice((-1, 1)); q = 0
        while q < m:                                  # short straight pieces that turn a little to and fro, never a knot
            b = a + z * r.uniform(12, 42); z = -z; k = r.randint(2, 3); dx, dy = int(round(math.cos(b * R2))), int(round(math.sin(b * R2)))
            for _ in range(k): x += dx; y += dy; L.append((x, y)); q += 1
            if f and q >= m * .4: W.append((x, y, a + z * 58, max(3, int(m * .5)), 0)); f = 0
        D += L
    crackdots(B, T, n, D)
def crackdots(B, T, n, D):
    p = B[n]; t = T[n]; h, w = t.shape; S = {(i, j) for i, j in D if 0 <= i < w and 0 <= j < h and t[j, i] >= 0}
    best = max(((1, 0), (-1, 0), (0, 1), (0, -1)), key=lambda d: -(p.step(*d)[0] * L2[0] + p.step(*d)[1] * L2[1]))        # the lip that looks into the light
    for i, j in S:
        a, b = i + best[0], j + best[1]
        if (a, b) not in S and 0 <= a < w and 0 <= b < h and t[b, a] > 0 and not p.out[b, a]: t[b, a] = min(6, t[b, a] + (2 if t[b, a] <= 3 else 1))
    for i, j in S: t[j, i] = 0 if t[j, i] <= 2 else 1
def chip(B, T, n, side, at, m=3):
    """a piece broken out of the edge: a dark notch, with a light rim below it"""
    p = B[n]; t = T[n]; h, w = t.shape
    for e in range(m):
        i, j = {"l": (0, int(at * h) + e), "r": (w - 1, int(at * h) + e), "t": (int(at * w) + e, 0), "b": (int(at * w) + e, h - 1)}[side]; a, b = {"l": (1, 0), "r": (-1, 0), "t": (0, 1), "b": (0, -1)}[side]
        if t[j + b, i + a] >= 0: t[j + b, i + a] = 1 if e < m - 1 else min(6, t[j + b, i + a] + 1)
        if 0 < e < m - 1 and m > 3: t[j + 2 * b, i + 2 * a] = 1
# where each statue is cracked and chipped: part, edge, where along it, how long / how big
WEAR = [
    dict(cracks=[("MiddleBody", "l", .35, 12, 1), ("LowerBody", "r", .25, 9, 1), ("LegF", "l", .55, 6, 0), ("LowerLegB", "r", .4, 6, 0)],
         chips=[("UpperBody", "r", .72, 4), ("LowerBody", "l", .5, 3), ("Head", "l", .62, 3), ("HandF", "l", .45, 3)]),
    dict(cracks=[("MiddleBody", "r", .2, 12, 1), ("LowerBody", "l", .4, 9, 1), ("LowerLegF", "l", .35, 6, 0), ("HandF", "r", .5, 6, 0)],
         chips=[("MiddleBody", "l", .62, 4), ("Head", "l", .55, 3), ("LegF", "l", .25, 3), ("LowerLegB", "r", .5, 3)]),
    dict(cracks=[("MiddleBody", "l", .5, 12, 1), ("UpperBody", "r", .8, 8, 0), ("LowerLegF", "r", .45, 6, 0), ("LegF", "t", .5, 5, 0)],
         chips=[("MiddleBody", "r", .3, 4), ("LowerBody", "l", .25, 3), ("Head", "l", .5, 3), ("LowerLegB", "l", .5, 3)])]
# the cracks in their heads, drawn by hand (column, row of each dot): they come in from the edge, go in squiggles, fork, and stay away from the face
SKULL = [
    [(6, 0), (6, 1), (5, 2), (5, 3), (6, 4), (6, 5), (4, 4), (3, 5)],
    [(0, 11), (1, 11), (2, 10), (3, 10), (4, 11), (5, 11), (4, 9), (4, 8)],
    [(5, 0), (5, 1), (6, 2), (6, 3), (5, 4), (4, 5), (4, 6), (7, 4), (8, 4)]]
FACE = """
....................
....................
..............666...
............66.11...
...........6.11.....
...........11.222...
...........2667762..
...........2777771..
...........2770077..
...........2770077..
...........2677776..
............266662..
.............2222...
....................
..........1111111...
.........100000001..
.........100000001..
.........110000011..
..........5666665...
....................
""".strip().split("\n")
def paint(B, T, L, lo, S=8):
    """the tones as a picture: every dot turned like its part, S/2 stored pixels wide"""
    W, H = 56 * S, 75 * S; ox, oy = 25 * S, H - 3 * S; Y, X = np.mgrid[0:H, 0:W] + .5; m = PX / S; wx, wy = (X - ox) * m, (oy - Y) * m + lo; own = np.full((H, W), -1); im = np.zeros((H, W, 4), np.uint8); C = {}
    for k, n in enumerate(ORDER):
        p = B[n]; dx, dy = (wx - p.x) / DOT, (wy - p.y) / DOT; u, v = dx * p.c + dy * p.q, -dx * p.q + dy * p.c; i, j = np.floor(u + p.w / 2).astype(int), np.floor(p.h / 2 - v).astype(int)
        ok = (i >= 0) & (i < p.w) & (j >= 0) & (j < p.h); ok[ok] = T[n][j[ok], i[ok]] >= 0; own[ok] = k; C[k] = (i, j)
    tab = np.array(TONE, np.uint8)
    for k, n in enumerate(ORDER): ok = own == k; i, j = C[k]; im[ok, :3] = tab[T[n][j[ok], i[ok]]]; im[ok, 3] = 255
    return im, own, C, (ox, oy)
STUMP = ["3345678865434455", "4456432234567754", "2234554334578876"]        # how high the stump is at each column when the upper half is gone (dots)
TOP = {"ArmB", "HandB", "MiddleBody", "UpperBody", "Head", "ArmF", "HandF"}
def statue(q, i):
    """two pictures (upper and lower half), and where the ground point under its hips is in them"""
    B, T, L = carve(q, 11 + i * 7); f = T["Head"]; r = random.Random(40 + i)
    for j, row in enumerate(FACE):
        for x, ch in enumerate(row):
            if ch != "." and f[j, x] >= 0: f[j, x] = int(ch)
    for c in WEAR[i]["chips"]: chip(B, T, *c)
    for n, side, at, m, fk in WEAR[i]["cracks"]: wander(B, T, n, side, at, m, r, fk)
    crackdots(B, T, "Head", SKULL[i]); lo = lowest(L); im, own, C, o = paint(B, T, L, lo); top = np.isin(own, [ORDER.index(n) for n in TOP]); up, low = im.copy(), im.copy(); up[~top] = 0; low[top] = 0
    # what still stands when the upper half has been knocked off: a ragged stump above the waist, its fresh break lighter than the rest
    t = T["MiddleBody"]; h, w = t.shape; high = [int(ch) for ch in STUMP[i]]
    M = np.full(t.shape, -1)
    for x in range(w):
        for j in range(h - high[x], h):
            d = j - (h - high[x]); M[j, x] = (0 if x == 0 else 1) if x in (0, w - 1) else 1 if d == 0 else (6 if x > 5 else 4) if d == 1 else (5 if x > 7 else 3) if d == 2 and x % 5 else t[j, x]
    i_, j_ = C[ORDER.index("MiddleBody")]; ok = (i_ >= 0) & (i_ < w) & (j_ >= 0) & (j_ < h); ok[ok] = M[j_[ok], i_[ok]] >= 0; ok &= ~np.isin(own, [ORDER.index(n) for n in ("LowerBody", "LegF", "LowerLegF", "FootF")])
    low[ok, :3] = np.array(TONE, np.uint8)[M[j_[ok], i_[ok]]]; low[ok, 3] = 255
    return Image.fromarray(up), Image.fromarray(low), o, L, lo
def cut(im, ox, oy):
    """the picture without its empty edges (whole dots), and where its middle is (metres from the ground point under the hips)"""
    x0, y0, x1, y1 = im.getbbox(); x0, y0 = x0 // 4 * 4, y0 // 4 * 4; x1, y1 = -(-x1 // 4) * 4, -(-y1 // 4) * 4; k = PX / 8
    return im.crop((x0, y0, x1, y1)), ((x0 + x1) / 2 - ox) * k, (oy - (y0 + y1) / 2) * k
def show(t):
    a = np.zeros(t.shape + (4,), np.uint8); ok = t >= 0; a[ok, :3] = np.array(TONE, np.uint8)[t[ok]]; a[ok, 3] = 255; return Image.fromarray(a).resize((t.shape[1] * 4, t.shape[0] * 4), Image.NEAREST)
def rock(w, h, seed):
    """a piece that broke out of it: a small carved block too"""
    r = random.Random(seed); cx, cy = (w - 1) / 2, (h - 1) / 2; A = [k * 360 / 7 + r.uniform(-16, 16) for k in range(7)]; V = [(cx + math.cos(a * R2) * w / 2 * q, cy + math.sin(a * R2) * h / 2 * q) for a, q in ((a, r.uniform(.86, 1.08)) for a in A)]
    def inn(x, y): return all((V[(k + 1) % 7][0] - V[k][0]) * (y - V[k][1]) - (V[(k + 1) % 7][1] - V[k][1]) * (x - V[k][0]) >= 0 for k in range(7))
    g = np.array([[inn(x, y) for x in range(w)] for y in range(h)]); t = np.full((h, w), -1); s1, s2 = r.uniform(-.25, .25), r.uniform(-.5, .1)
    for y in range(h):
        for x in range(w):
            if not g[y, x]: continue
            u, v = (x - cx) / w * 2, (cy - y) / h * 2; edge = not all(0 <= a < w and 0 <= b < h and g[b, a] for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
            t[y, x] = (2 if u * .5 + v > .5 else 0 if u + v < .1 else 1) if edge else 6 if v > .28 + s1 * u else 4 if u > s2 + v * .5 else 2
    return show(t)
def grit(seed, w=60, h=30):
    """a swarm of loose chips, thick in the middle: it runs over the living while it turns"""
    r = random.Random(seed); t = np.full((h, w), -1)
    for _ in range(190):
        u, v = r.gauss(0, .36), r.gauss(0, .34); x, y = int((u + 1) / 2 * w), int((v + 1) / 2 * h); a, b, c = r.choice((1, 1, 2, 2, 3)), r.choice((1, 1, 2)), r.choice((3, 4, 5, 5, 6, 6, 7))
        if 1 <= x < w - 4 and 1 <= y < h - 3: t[y:y + b, x:x + a] = c
    return show(t)
def dust(seed, n=56):
    """a cloud of stone dust: round puffs in three tones, a little see-through, thinning out at its edge"""
    r = random.Random(seed); y, x = np.mgrid[0:n, 0:n] + .5; o = np.zeros((n, n, 4), np.uint8); P_ = []
    for k in range(11):
        a = k * 2.4 + r.uniform(-.3, .3); d = n * .27 * math.sqrt((k + .3) / 11); P_.append((n / 2 + math.cos(a) * d * 1.15, n / 2 + math.sin(a) * d * .85, n * r.uniform(.12, .19) * (1.15 - .5 * d / (n * .27))))
    for px, py, q in sorted(P_, key=lambda p_: p_[1] + p_[2] * .4):
        u, v = (x - px) / q, (y - py) / q; m = u * u + v * v < 1; l = .45 * u - .8 * v; tone = np.where(l > .28, 0, np.where(l > -.42, 1, 2))
        for k, c in enumerate(((228, 222, 206), (200, 195, 184), (166, 162, 158))): w = m & (tone == k); o[w, :3] = c; o[w, 3] = (205, 190, 165)[k]
    return Image.fromarray(o)
if __name__ == "__main__":
    for kv in sys.argv[2:]: k, v = kv.split("="); P[k] = float(v)            # (to try other numbers)
    OUT = sys.argv[1] if len(sys.argv) > 1 else "textures"; os.makedirs(OUT, exist_ok=True); J = []
    for i, q in enumerate(POSES):
        up, low, (ox, oy), L, lo = statue(q, i); e = {"name": q["name"], "hip": round(-lo, 4), "parts": {n: [round(x, 4), round(y - lo, 4), round(a, 1)] for n, (x, y, a) in L.items()}}
        for nm, m in (("top", up), ("low", low)): im, x, y = cut(m, ox, oy); im.save(os.path.join(OUT, "stone%d_%s.png" % (i + 1, nm))); e[nm] = [round(x, 4), round(y, 4), im.width, im.height]
        J.append(e)
    json.dump(J, open(os.path.join(OUT, "poses.json"), "w"), indent=1)
    for i, (w, h, sd) in enumerate(((15, 12, 3), (11, 9, 8), (8, 8, 5), (5, 5, 2))): rock(w, h, sd).save(os.path.join(OUT, "rock%d.png" % (i + 1)))
    grit(8).save(os.path.join(OUT, "grit.png")); dust(4).resize((224, 224), Image.NEAREST).save(os.path.join(OUT, "dust.png"))
    print("drawn", [(e["top"], e["low"]) for e in J])
