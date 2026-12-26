"""Draws every picture of the Gorgon (my own art, from the old Greek stories of the gorgons). One dot = half a pixel of the game's own melon.
The melon itself is the game's: here are only the snakes, the bandage and the light in his eye.
Usage: python draw_gorgon.py <textures dir>      (needs Pillow and numpy)"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw
OUT = sys.argv[1] if len(sys.argv) > 1 else "textures"
BIG = 4                                     # stored 4 times as big, so the game shows hard dots

def grid(rows, pal):
    """a picture from rows of letters"""
    w = max(len(r) for r in rows); a = np.zeros((len(rows), w, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in pal: q = pal[c]; a[y, x] = q if len(q) == 4 else q + (255,)
    return Image.fromarray(a)
def save(im, name, k=BIG): im.resize((im.width * k, im.height * k), Image.NEAREST).save(os.path.join(OUT, name + ".png"))
mix = lambda a, b, k: tuple(int(round(a[i] + (b[i] - a[i]) * k)) for i in range(3))

# ---------------------------------------------------------------- the snakes
# three kinds: the green ones of his hair, dark ones between them, and the big golden one round his body
KIND = {
    "a": dict(o=(16, 30, 20), b=(44, 96, 52), p=(20, 52, 34), h=(128, 184, 88), m=(82, 142, 64), L=(196, 206, 124), l=(158, 172, 94), y=(255, 212, 60), e=(20, 14, 10)),
    "b": dict(o=(16, 20, 28), b=(44, 66, 72), p=(22, 32, 42), h=(120, 156, 142), m=(74, 104, 98), L=(182, 186, 152), l=(142, 148, 118), y=(255, 96, 52), e=(20, 10, 10)),
    "g": dict(o=(34, 20, 14), b=(136, 88, 34), p=(66, 38, 24), h=(236, 196, 96), m=(184, 130, 50), L=(238, 218, 156), l=(204, 178, 112), y=(255, 74, 44), e=(24, 8, 8)),
}
RED = dict(r=(120, 22, 34), R=(196, 40, 52), T=(232, 58, 74), t=(250, 246, 226))
def ends(a):
    """the ends of a piece are round and have no rim, so two pieces that meet at an angle look like one body"""
    a[0, 0] = a[0, -1] = a[-1, 0] = a[-1, -1] = 0; return a
def hair_link(k, thin=False):
    """a short straight piece of a thin snake: 7 dots of its way (and 3 more under its neighbours), 5 dots thick, its back on top with a zigzag, its belly below"""
    q = KIND[k]; h = 4 if thin else 5; n = 10; a = np.zeros((h, n, 4), np.uint8)
    for x in range(n):
        z = (x + 4) % 6
        back = (q["p"], q["p"], q["p"], q["b"], q["h"], q["b"])[z]; mid = (q["b"], q["p"], q["b"], q["m"], q["m"], q["m"])[z]; bel = q["L"] if z % 2 else q["l"]
        col = [q["o"], back, mid, bel, q["o"]] if not thin else [q["o"], back, bel, q["o"]]
        for y in range(h): a[y, x] = col[y] + (255,)
    return Image.fromarray(ends(a))
SNAKE_SHUT = ["..oooooo...", ".obbhbbboo.", "obbpbbyebbo", "obmmmmyymmo", "omLlLlLlLoo", ".ooooooooo."]
SNAKE_OPEN = ["...ooooo....", "..obhbbboo..", ".obpbbyebbo.", "obbmmmyymmmo", "obmrrtrrrtoo", "obmRrrrr....", "obmRRTTTTTT.", "obLlrrtr..T.", ".oLlLlLloo..", "..oooooooo.."]

def big_tail():
    """the end of the big snake: 20 dots long, getting thinner"""
    q = KIND["g"]; n, T = 22, 8; a = np.zeros((T, n, 4), np.uint8)
    for x in range(n):
        half = 3.9 - 3.2 * (max(0, x - 1) / (n - 2)) ** 1.15; mid = 3.5 + .8 * (x / n)
        for y in range(T):
            d = (y - mid)
            if abs(d) > half: continue
            z = abs((x % 8) - 3.5)
            c = q["o"] if abs(d) > half - 1 else q["L"] if d > half * .35 else q["h"] if z < 1 and half > 1.8 else q["p"] if z < 2 else q["m"]
            a[y, x] = c + (255,)
    return Image.fromarray(a)
BIG_SHUT = [
    "...oooooooo.....",
    ".oobbhhbbbbooo..",
    "obbpbbhhbbbbbbo.",
    "obpppbmbbyybbbbo",
    "obbpbmmmmyembbbo",
    "omLLmmmmmmmmmmoo",
    "olLLLoooooooooo.",
    ".olLLLLLLLLLlo..",
    "..olllLLLLlloo..",
    "...ooooooooo...."]
BIG_OPEN = [
    "....ooooooo......",
    "..oobhhbbbbooo...",
    ".obbpbhhbbbbbboo.",
    "obbpppbbbyybbbbbo",
    "obbbpbmmmyembbmmo",
    "omLLmmmmmrrrrtroo",
    "omLLmrrrrrrrrt...",
    "olLLrrRRRRr.t....",
    "olLLrRRTTTTTTT...",
    "olLLLrrRRr....TT.",
    ".olLLLrrrrrtr....",
    "..olLLLLLLLtLoo..",
    "...ollLLLLLlloo..",
    "....ooooooooo...."]

# ---------------------------------------------------------------- long curved pieces: a snake drawn along a line, dot by dot
def arc(L, th, n=200, ext=2.0):
    """a curve from (0,0) to (L,0) (dots, y up) that turns th degrees in all; th > 0 = it bulges up. It goes on ext dots at both ends. Gives points (x, y, s)"""
    t = math.radians(th); out = []
    if abs(t) < 1e-3: return [(x, 0.0, x) for x in np.linspace(-ext, L + ext, n)]
    R = L / (2 * math.sin(t / 2)); S = R * t; cx, cy = L / 2, -R * math.cos(t / 2)
    for s in np.linspace(-ext, abs(S) + ext, n):
        a = math.pi / 2 + t / 2 - s / R; out.append((cx + R * math.cos(a), cy + R * math.sin(a), s))
    return out
def bez(P, n=240):
    """a smooth curve through the points, with the way along it"""
    Q = [P[0]] + list(P) + [P[-1]]; C = []
    for i in range(1, len(Q) - 2):
        p0, p1, p2, p3 = (np.array(Q[i + j], float) for j in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, n // (len(P) - 1), endpoint=False): C.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    C.append(np.array(Q[-2], float)); s, out = 0.0, []
    for i, c in enumerate(C):
        if i: s += math.hypot(*(c - C[i - 1]))
        out.append((c[0], c[1], s))
    return out
def rows_small(q, v, s, T, off):
    """the colour of a thin snake at v (from -T/2 = its back to T/2 = its belly) and s along it"""
    z = int(math.floor(s + off)) % 6; r = int(math.floor((v + T / 2) / T * 5)); r = max(0, min(4, r))
    back = (q["p"], q["p"], q["p"], q["b"], q["h"], q["b"])[z]; mid = (q["b"], q["p"], q["b"], q["m"], q["m"], q["m"])[z]; bel = q["L"] if z % 2 else q["l"]
    return (q["o"], back, mid, bel, q["o"])[r]
def rows_big(q, v, s, T, off):
    y = v + T / 2; z = abs(((s + off) % 8) - 4); mid = (T - 3) / 2 + .5
    if y < 1 or y > T - 1: return q["o"]
    if y > T - 3: return (q["L"] if int(s + off) % 4 else q["l"]) if y < T - 2 else (q["l"] if int(s + off) % 4 else mix(q["l"], q["o"], .3))
    d = abs(y - mid) + z; return q["h"] if d < 1.3 else q["p"] if d < 2.9 else (q["m"] if y > 2 else q["b"])
def tube(k, C, T, W, H, ox, oy, rows, T1=None, off=0.0, caps=(True, True), shade0=0):
    """draws a snake along the curve C into a picture W x H dots; the point (0,0) of the curve is at (ox, oy), y up. T1 = how thick it is at its end; round caps have no rim"""
    q = KIND[k]; a = np.zeros((H, W, 4), np.uint8); P = np.array([(c[0], c[1]) for c in C]); S = np.array([c[2] for c in C]); T1 = T1 or T; L = S[-1] - S[0]
    for j in range(H):
        for i in range(W):
            x, y = i + .5 - ox, oy - (j + .5); d = np.hypot(P[:, 0] - x, P[:, 1] - y); m = int(d.argmin()); u = (S[m] - S[0]) / L; t = T + (T1 - T) * u
            m0, m1 = max(0, m - 1), min(len(P) - 1, m + 1); tx, ty = P[m1] - P[m0]; r = math.hypot(tx, ty) + 1e-9; tx, ty = tx / r, ty / r; dx, dy = x - P[m][0], y - P[m][1]; v = dx * ty - dy * tx      # v > 0: right of its way = its belly side (it goes to the right)
            al = dx * tx + dy * ty
            if m in (0, len(P) - 1) and abs(al) > .35: continue
            if abs(v) >= t / 2: continue
            e = min(S[m] - S[0], S[-1] - S[m]); end0 = S[m] - S[0] < S[-1] - S[m]
            if (caps[0] if end0 else caps[1]) and e < 1.2 and abs(v) > t / 2 - 1.25 + e * .55: continue                                # round ends
            c = rows(q, v, S[m], t, off)
            if shade0 and end0 and e < shade0: c = mix(c, q["o"], .5 * (1 - e / shade0))
            a[j, i] = c + (255,)
    return a
def paste(a, b, x, y):
    """puts picture b (with holes) over a, its left top corner at (x, y)"""
    h, w = b.shape[:2]
    for j in range(h):
        for i in range(w):
            if b[j, i, 3] and 0 <= y + j < a.shape[0] and 0 <= x + i < a.shape[1]: a[y + j, x + i] = b[j, i]
def body(k, L, th, T, rows, off=0.0, ext=2.0, T1=None, shade0=0):
    """a curved piece: its picture's middle is the middle between its two joints"""
    C = arc(L, th, ext=ext); h = max(abs(c[1]) for c in C); W = int(math.ceil(L / 2 + ext)) * 2 + 2; H = int(math.ceil(h + T / 2 + .6)) * 2
    return Image.fromarray(tube(k, C, T, W, H, W / 2 - L / 2, H / 2, rows, T1, off, shade0=shade0))
def snake_head(k, G, W, H, ox, oy, neck, T, T1, hx, hy, rows, off):
    """a head that looks to the right; its neck comes from below on the left and bends into it"""
    pal = dict(KIND[k]); pal.update(RED); a = np.zeros((H, W, 4), np.uint8); paste(a, tube(k, bez(neck), T, W, H, ox, oy, rows, T1, off=off, caps=(True, False)), 0, 0); paste(a, np.asarray(grid(G, pal)), hx, hy); return Image.fromarray(a)
def along(im, zb, pts, T, k, s0=0.0, z0=0.0, fade=(0, 0), ball=False):
    """draws a snake T dots thick along a smooth curve through the points; what comes later lies on top; ball = with round ends"""
    q = KIND[k]; H, W = im.shape[:2]; P = [pts[0]] + list(pts) + [pts[-1]]; C = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = (np.array(P[i + j], float) for j in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, 60, endpoint=False): C.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    C.append(np.array(P[-2], float)); s = s0; n = len(C); total = sum(math.hypot(*(C[i + 1] - C[i])) for i in range(n - 1))
    for i in range(n):
        d = C[min(i + 1, n - 1)] - C[max(i - 1, 0)]; L = math.hypot(*d) + 1e-9; nx, ny = -d[1] / L, d[0] / L
        if i: s += math.hypot(*(C[i] - C[i - 1]))
        dim = max(0, (fade[0] - i / n * 10) * .1, (fade[1] - (1 - i / n) * 10) * .1) if any(fade) else 0
        for j in range(-int(T * 3), int(T * 3) + 1):
            v = j / 6.0
            if abs(v) > T / 2: continue
            if ball and abs(v) > T / 2 - 2.2 + min(i, n - 1 - i) * total / n: continue
            x, y = int(C[i][0] + nx * v), int(C[i][1] + ny * v)
            if not (0 <= x < W and 0 <= y < H): continue
            z = z0 - abs(v) * .001
            if z < zb[y, x]: continue
            zb[y, x] = z; e = abs(v) / (T / 2); up = -ny * v / (T / 2)                       # up: this side of it looks to the sky
            if e > 1 - 1.9 / T: c = q["o"]
            elif T < 6:
                m = s % 5; c = q["h"] if 2.2 < m < 3.4 and abs(v) < 1 else q["p"] if m < 1.8 else q["m"]
                if up < -.2 and m >= 1.8: c = q["b"]
            else:
                d = abs(v) * 1.0 + abs((s % 8.0) - 4.0); c = q["h"] if d < 1.3 else q["p"] if d < 2.9 else q["m"] if e < .55 else q["b"]
                if up > .15 and d >= 2.9: c = mix(c, q["h"], .4)
            if up < -.45 and e < 1 - 1.9 / T: c = mix(c, q["o"], .3)
            if dim > 0: c = mix(c, q["o"], min(.75, dim))
            im[y, x] = c + (255,)
def mane():
    """the nest of bodies on his scalp, out of which the living heads grow. It lies behind the melon's own head (20 x 20 dots, its middle at 20, 20 of this picture): what is to be seen is a row of loops round its top and its back"""
    W, H = 40, 40; im, zb = np.zeros((H, W, 4), np.uint8), np.full((H, W), -99.0); z = 0; c = 20
    for k, pts in (("b", ((-7, 5), (-13, 4), (-13.5, -2), (-7, -3))), ("b", ((-7, -5), (-13, -8), (-11.5, -14.5), (-5, -12))), ("b", ((-9, 5), (-11, 12), (-5, 14), (-3, 6))), ("b", ((-1, 6), (0, 13), (6.5, 13), (7, 6))),
                   ("a", ((-7, 1), (-15.5, 0), (-15, -8), (-7, -8))), ("a", ((-6, 9), (-14, 11), (-15.5, 5), (-7, 3))), ("a", ((-6, 6), (-6, 15), (1.5, 15), (2, 6))), ("a", ((4, 6), (4, 14.5), (11.5, 13.5), (9.5, 5)))):
        z += 1; along(im, zb, [(c + x, c - y) for x, y in pts], 5, k, s0=z * 1.7, z0=z)
    return rim(im, KIND["a"]["o"])
def rim(im, col):
    """a dark line all round it"""
    H, W = im.shape[:2]; on = im[..., 3] > 0; o = im.copy()
    for y in range(H):
        for x in range(W):
            if on[y, x] and any(not (0 <= y + j < H and 0 <= x + i < W) or not on[y + j, x + i] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))): o[y, x] = col + (255,)
    return Image.fromarray(o)
def wound(k, w, L, T):
    """a snake wound round a part of his body that is w dots wide: L = how high each turn is (dots from the picture's middle), rising to the front; round ends that stick out on both sides"""
    W, H = w + 8, int(2 * max(abs(y) for y in L) + T + 9); im, zb = np.zeros((H, W, 4), np.uint8), np.full((H, W), -99.0); r = w / 2 + .6; cx, cy = W / 2, H / 2
    for i, y in enumerate(L): along(im, zb, [(cx - r, cy - y + .6), (cx - r * .45, cy - y + 2.4), (cx + r * .2, cy - y + 1.4), (cx + r, cy - y - 2.6)], T, k, s0=i * 11.0 + 2, z0=i, fade=(1.6, 1.6), ball=True)
    return rim(im, KIND[k]["o"])

# ---------------------------------------------------------------- the light in his eye: a shining ring round the black dot that is the eye of every melon, and its shine in steps
EYE = [".gyyg.", "gY..Yg", "gY..Yg", ".gyyg."]
EYEPAL = dict(g=(150, 214, 44), y=(222, 252, 98), Y=(253, 255, 206))
def light(n=20, col=(196, 255, 96)):
    a = np.zeros((n, n, 4), np.uint8); c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            r = math.hypot(x - c, (y - c) * 1.12); al = 150 if r < 3.6 else 96 if r < 5.2 else 54 if r < 7.2 else 24 if r < 9.3 else 0
            if al and not (abs(x - c) < 1 and abs(y - c) < 1): a[y, x] = col + (al,)
    e = np.asarray(grid(EYE, EYEPAL)); y0, x0 = (n - 4) // 2, (n - 6) // 2
    for y in range(4):
        for x in range(6):
            if e[y, x, 3]: a[y0 + y, x0 + x] = e[y, x]
    return Image.fromarray(a)
def star(n=40, col=(226, 255, 170)):
    """a glint with four rays"""
    a = np.zeros((n, n, 4), np.uint8); c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            u, v = abs(x - c) / c, abs(y - c) / c; k = max(0, 1 - u) ** 2 * max(0, 1 - v * 9) + max(0, 1 - v) ** 2 * max(0, 1 - u * 9) + 1.1 * max(0, 1 - math.hypot(u, v) * 3.2) ** 1.5
            if k > .02: a[y, x] = mix(col, (255, 255, 246), min(1, k * 1.2)) + (int(min(1, k * 1.5) * 255),)
    return Image.fromarray(a)

# ---------------------------------------------------------------- his bandage: linen, wound twice round his eyes, a knot behind, two loose ends
LIN = dict(o=(78, 66, 52), a=(158, 142, 112), b=(196, 182, 148), c=(224, 212, 180), d=(242, 234, 208), g=(216, 240, 150))
def band():
    q = LIN; W, H = 24, 9; a = np.zeros((H, W, 4), np.uint8)
    for x in range(W):
        y0 = 1 if x > 15 else 0 if x > 6 else 1; up = [y0, y0 + 7]
        for y in range(up[0], up[1] + 1):
            m = y - up[0]; seam = 3 + (1 if x > 11 else 0)
            c = q["o"] if m in (0, 7) else q["a"] if m == seam else q["d"] if m in (1, seam + 1) else q["c"] if (x + m * 2) % 5 else q["b"]
            if x < 5: c = mix(c, q["o"], .28 - .05 * x)
            a[y, x] = c + (255,)
    for x in (0, W - 1):
        for y in range(H):
            if a[y, x, 3]: a[y, x] = q["o"] + (255,)
    for x, y in ((15, 3), (16, 2), (17, 2), (18, 3), (16, 4), (17, 5), (15, 5), (18, 4)): a[y, x] = mix(q["g"], q["c"], .35) + (255,)      # his eye shines through the cloth
    return Image.fromarray(a)
def tail(n, end=False):
    """a piece of a loose end: 11 dots of its way (and 3 more under its neighbour), 5 wide; the last one is frayed"""
    q = LIN; W, H = 14, 5; a = np.zeros((H, W, 4), np.uint8)
    for x in range(W):
        for y in range(H):
            c = q["o"] if y in (0, H - 1) else q["d"] if y == 1 else q["c"] if (x + y + n) % 4 else q["b"]
            if (x + 3 * n) % 7 == 0 and y in (2, 3): c = q["a"]
            a[y, x] = c + (255,)
    if end:
        for y, m in ((0, 9), (1, 12), (2, 13), (3, 11), (4, 8)): a[y, m:] = 0
        for y, x in ((1, 11), (2, 12), (3, 10), (1, 10), (3, 9)): a[y, x] = q["o"] + (255,)
    return Image.fromarray(a)
KNOT = [".ooooo.", "odccbbo", "ocdbaco", "obaodco", "ocbbcbo", ".ooooo."]
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    star().resize((160, 160), Image.BILINEAR).save(os.path.join(OUT, "glint.png")); save(light(), "glow"); save(band(), "band"); save(grid(KNOT, LIN), "knot"); save(tail(0), "tail1"); save(tail(1, True), "tail2")
    neck, big_neck = ((-1.2, -3.4), (0.6, -1.2), (3.6, .6), (7.5, .9)), ((-2.6, -1.8), (.8, -.6), (5.4, 1.0), (11.5, 1.4))
    for k in "ab":
        save(body(k, 10, 80, 5, rows_small), "h%s_a" % k); save(body(k, 9, -80, 5, rows_small, off=1.5, T1=4.6), "h%s_b" % k)
        for n, G, hx, hy in (("head", SNAKE_SHUT, 6, 4), ("bite", SNAKE_OPEN, 6, 2)): save(snake_head(k, G, 18, 14, 2.0, 8.0, neck, 4.4, 4.0, hx, hy, rows_small, 2.0), "h%s_%s" % (k, n))
    save(hair_link("b"), "hb_link")
    save(body("g", 15, -84, 8, rows_big, off=2, ext=3.0, T1=7.4), "g_b"); save(body("g", 14, 84, 7.4, rows_big, off=1, ext=3.0, T1=6.8), "g_a"); save(big_tail(), "g_tail")
    for n, G, hx, hy in (("head", BIG_SHUT, 9, 7), ("bite", BIG_OPEN, 9, 5)): save(snake_head("g", G, 26, 22, 3.4, 12.6, big_neck, 6.6, 6.2, hx, hy, rows_big, 1.0), "g_" + n)
    save(wound("g", 16, (-4.6, 4.6), 8), "g_coil"); save(wound("g", 8, (0,), 7), "g_thigh"); save(wound("a", 10, (-3, 3), 5), "a_arm"); save(wound("b", 8, (-3, 3), 5), "b_arm"); save(mane(), "mane")
    print("drawn")
