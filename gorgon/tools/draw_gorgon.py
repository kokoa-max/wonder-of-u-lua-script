"""Draws every picture of the Gorgon (my own art, from the old Greek stories of the gorgons). One dot = half a dot of the game's own melon.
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
    """a piece of a thin snake: 6 dots of its way (and 3 more under its neighbours), 5 dots thick (4 for the neck), its back on top with a zigzag, its belly below"""
    q = KIND[k]; h = 4 if thin else 5; n = 9; a = np.zeros((h, n, 4), np.uint8)
    for x in range(n):
        z = (x + 4) % 6
        back = (q["p"], q["p"], q["p"], q["b"], q["h"], q["b"])[z]; mid = (q["b"], q["p"], q["b"], q["m"], q["m"], q["m"])[z]; bel = q["L"] if z % 2 else q["l"]
        col = [q["o"], back, mid, bel, q["o"]] if not thin else [q["o"], back, bel, q["o"]]
        for y in range(h): a[y, x] = col[y] + (255,)
    return Image.fromarray(ends(a))
SNAKE_SHUT = ["..oooooo...", ".obbhbbboo.", "obbpbbyebbo", "obmmmmyymmo", "omLlLlLlLoo", ".ooooooooo."]
SNAKE_OPEN = ["...ooooo....", "..obhbbboo..", ".obpbbyebbo.", "obbmmmyymmmo", "obmrrtrrrtoo", "obmRrrrr....", "obmRRTTTTTT.", "obLlrrtr..T.", ".oLlLlLloo..", "..oooooooo.."]

def big_link(k, T=8, wide=1.0):
    """a piece of the big snake: 8 dots of its way (and 4 more under its neighbours), 8 dots thick: its back above with a chain of diamonds, its belly below"""
    q = KIND[k]; n = 12; a = np.zeros((T, n, 4), np.uint8); mid = (T - 3) / 2
    for x in range(n):
        z = abs(((x - 2) % 8) - 3.5)                        # 0.5 in the middle of a diamond, 3.5 between two of them
        for y in range(T):
            if y in (0, T - 1): c = q["o"]
            elif y >= T - 3: c = (q["L"] if x % 4 else q["l"]) if y == T - 3 else (q["l"] if x % 4 else mix(q["l"], q["o"], .3))
            else:
                d = abs(y - mid) + z
                c = q["h"] if d < 1.2 else q["p"] if d < 2.8 else (q["m"] if y > 1 else q["b"])
            a[y, x] = c + (255,)
    a = ends(a); a[0, 1] = a[0, -2] = a[-1, 1] = a[-1, -2] = q["o"] + (255,)
    return Image.fromarray(a)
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
def along(im, zb, pts, T, k, s0=0.0, z0=0.0, belly=False, fade=(0, 0)):
    """draws a snake T dots thick along a smooth curve through the points; what comes later lies on top"""
    q = KIND[k]; H, W = im.shape[:2]; P = [pts[0]] + list(pts) + [pts[-1]]; C = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = (np.array(P[i + j], float) for j in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, 60, endpoint=False): C.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    C.append(np.array(P[-2], float)); s = s0; n = len(C)
    for i in range(n):
        d = C[min(i + 1, n - 1)] - C[max(i - 1, 0)]; L = math.hypot(*d) + 1e-9; nx, ny = -d[1] / L, d[0] / L
        if i: s += math.hypot(*(C[i] - C[i - 1]))
        dim = max(0, (fade[0] - i / n * 10) * .1, (fade[1] - (1 - i / n) * 10) * .1) if any(fade) else 0
        for j in range(-int(T * 3), int(T * 3) + 1):
            v = j / 6.0
            if abs(v) > T / 2: continue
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
    """the thick mass of bodies on his scalp, out of which the living heads grow (34 x 30 dots, his head's middle at 17, 20)"""
    W, H = 36, 34; im, zb = np.zeros((H, W, 4), np.uint8), np.full((H, W), -99.0); z = 0
    for k, pts in (("b", ((8, 27), (3, 24), (4, 19), (9, 20))), ("a", ((9, 23), (2, 20), (3, 14), (10, 15))), ("b", ((9, 17), (3, 14), (6, 8), (12, 12))), ("b", ((26, 13), (27, 6), (21, 5), (19, 12))),
                   ("a", ((11, 13), (6, 9), (11, 4), (15, 11))), ("a", ((24, 13), (23, 4), (16, 5), (16, 12))), ("b", ((17, 12), (15, 6), (10, 7), (10, 13))), ("a", ((29, 14), (31, 9), (26, 7), (23, 13))), ("a", ((8, 21), (6, 17), (9, 13), (12, 13)))):
        z += 1; along(im, zb, pts, 5, k, s0=z * 1.7, z0=z)
    return rim(im, KIND["a"]["o"])
def turn(k, W, H, pts, T, fade=(3, 3)):
    """a turn of a snake round a part of his body: it comes out from behind on one side and goes behind on the other"""
    im, zb = np.zeros((H, W, 4), np.uint8), np.full((H, W), -99.0); along(im, zb, pts, T, k, fade=fade); return rim(im, KIND[k]["o"])
def rim(im, col):
    """a dark line all round it"""
    H, W = im.shape[:2]; on = im[..., 3] > 0; o = im.copy()
    for y in range(H):
        for x in range(W):
            if on[y, x] and any(not (0 <= y + j < H and 0 <= x + i < W) or not on[y + j, x + i] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))): o[y, x] = col + (255,)
    return Image.fromarray(o)
def turns(k, W, H, L, T, fade=(3, 3)):
    """several turns of one snake in one picture"""
    im, zb = np.zeros((H, W, 4), np.uint8), np.full((H, W), -99.0)
    for i, pts in enumerate(L): along(im, zb, pts, T, k, s0=i * 11.0, z0=i, fade=fade)
    return rim(im, KIND[k]["o"])

# ---------------------------------------------------------------- his head (26 x 26 dots; the game's own head is the 20 x 20 in its middle), looking to the right
SKIN = dict(o=(18, 30, 22), D=(34, 58, 40), d=(50, 84, 50), m=(72, 116, 60), l=(102, 150, 74), h=(142, 186, 96), s=(12, 18, 16))
# his upper half is a melon like all others: its rind goes from a dark rim over three rings to a light middle. Further down single scales grow out of it, more and more of them
RIND = dict(o=(60, 78, 17), a=(104, 133, 29), b=(120, 153, 33), c=(138, 175, 38), h=(166, 203, 66), n=(92, 118, 26), k=(74, 94, 20))
def smooth(v): v = max(0.0, min(1.0, v)); return v * v * (3 - 2 * v)
def dice(*k):
    """always the same number between 0 and 1 for the same place"""
    h = 2166136261
    for v in k: h = ((h ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff
    h ^= h >> 13; h = (h * 1274126177) & 0xffffffff; return ((h ^ (h >> 16)) & 0xffff) / 65535
def scale_dot(x, y, lit):
    """a dot of his snake skin: rows of little scales, each row half a scale further"""
    q = SKIN; r = y // 2; k = (x + (2 if r % 2 else 0)) % 4; t = y % 2; c = q["m"] if lit > .42 else q["d"]
    if t == 1 and k in (0, 1): c = q["d"] if lit > .42 else q["D"]
    if t == 0 and k == 2: c = q["l"] if lit > .42 else q["m"]
    return c
def is_scale(x, y, p, seed=0):
    """has this place a scale already? p = 0 nothing but rind, 1 = scales everywhere. A scale comes or stays away as a whole"""
    if p <= 0: return False
    if p >= 1: return True
    r = y // 2; return dice((x + (2 if r % 2 else 0)) // 4, r, seed) < p
def rind_dot(x, d, y, lit, marks, seed=0):
    """a dot of melon rind: d = how far it is from the nearest edge (dots); marks = how many little dents"""
    q = RIND; c = q["o"] if d < 2 else q["a"] if d < 4 else q["b"] if d < 6 else q["c"]
    bx, by = x // 2, y // 2                                # the marks are as big as the pixels of the game's melons
    if d >= 2:
        v = dice(bx, by // 2, 7 + seed)
        if v < marks: c = q["n"] if v > marks * .45 else q["k"]
        elif v > 1 - marks * .5: c = mix(c, q["h"], .55)
    return mix(c, q["h"], .16 * max(0, lit - .6) / .4) if d >= 2 and lit > .6 else c
def head(mouth):
    """a melon's head with fangs; scales only where the snakes grow. mouth: 0 shut, 1 wide open: he hisses"""
    q, k = RIND, SKIN; W = H = 26; A = [[None] * W for _ in range(H)]; low = 24 if mouth else 23
    def inside(x, y):
        if mouth and 17 <= y <= 20 and x > 21: return False                     # (his mouth is open at the front)
        if not (3 <= x <= 22 and 3 <= y < low): return False
        return not ((x < 5 or x > 20) and (y < 5 or y >= low - 2))              # the corners are cut like on every melon
    def edge(x, y):
        return next((n for n in range(1, 7) if not all(inside(x + i * n, y + j * n) or mouth and x > 16 and 15 < y < 22 and i > 0 for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)))), 7) - 1
    for y in range(H):
        for x in range(W):
            if not inside(x, y): continue
            lit = (x - 3) / 20 * .55 + (1 - (y - 3) / 20) * .5; p = smooth(1.25 - (y - 3) / 6.5 - (x - 3) / 60) if y < 12 else smooth(.75 - (x - 3) / 5 - (y - 11) / 14); d = edge(x, y)
            if is_scale(x, y, p, 3): c = k["o"] if d < 1 else scale_dot(x, y, lit)
            else: c = rind_dot(x, d, y, lit, .10 if x < 12 else .03, 5)
            A[y][x] = c
    P = lambda x, y, c: A[y].__setitem__(x, c)
    dk, dn = (30, 40, 14), (46, 60, 18)
    for x in range(14, 23): P(x, 7, q["h"] if x > 15 else q["c"])                 # a heavy brow over his eye
    for x in range(13, 23): P(x, 8, dk)
    for y, xs in ((9, range(13, 23)), (10, range(12, 23)), (11, range(12, 23)), (12, range(13, 23))):
        for x in xs: P(x, y, dn if y < 12 and x < 22 else dk)                    # (the dark hollow of his eye; the open eye is a picture of its own)
    for x in range(14, 22): P(x, 13, q["k"])
    for x in range(15, 21): P(x, 14, q["h"] if x % 3 else q["c"])
    F, F2, R, r2 = (248, 242, 218), (206, 198, 164), (150, 26, 40), (78, 14, 26)
    if not mouth:
        for x in range(9, 23): P(x, 17, dn if x > 9 else q["k"])
        for x in range(10, 22): P(x, 18, q["n"])
        for x in (14, 19): P(x, 18, F); P(x + 1, 18, F); P(x, 19, F); P(x + 1, 19, F2); P(x, 20, F2)
    else:
        for y, xs in ((16, range(11, 23)), (17, range(10, 22)), (18, range(10, 22)), (19, range(11, 22)), (20, range(11, 22)), (21, range(12, 22))):
            for x in xs: P(x, y, r2 if y in (16, 17) else R)
        for x in range(10, 23): P(x, 15, dk)
        for x in (13, 19): P(x, 16, F); P(x + 1, 16, F); P(x, 17, F); P(x + 1, 17, F2); P(x, 18, F); P(x, 19, F2)
        for x in (15, 18): P(x, 21, F); P(x, 20, F2)
        for x in range(12, 22): P(x, 22, q["b"] if x % 3 else q["h"])
        for x in range(12, 21): P(x, 23, q["o"])
        for x in (12, 13, 14, 15, 16, 17): P(x, 20 if x < 14 else 19, (232, 58, 74))
    a = np.zeros((H, W, 4), np.uint8)
    for y in range(H):
        for x in range(W):
            if A[y][x]: a[y, x] = tuple(A[y][x]) + (255,)
    return Image.fromarray(a)
EYE = ["..gggggg..", ".gyyKKyyg.", "gyWWKKWWyg", "gyWWKKWWyg", ".gyyKKyyg.", "..gggggg.."]
EYEPAL = dict(g=(126, 190, 40), y=(214, 250, 92), W=(253, 255, 222), K=(16, 24, 10))
def glow(n=64, col=(206, 255, 120), top=150, pw=2.0):
    a = np.zeros((n, n, 4), np.uint8); c = (n - 1) / 2
    for y in range(n):
        for x in range(n):
            r = math.hypot(x - c, y - c) / c
            if r < 1: a[y, x] = col + (int(top * (1 - r) ** pw),)
    return Image.fromarray(a)

# ---------------------------------------------------------------- his body: a melon at the top, a snake at the bottom, and a slow change from one to the other
def change(y):
    """how much of him is scales at this height (y = dots under his neck: 0..58 is his trunk, ..84 his thighs, ..110 his shins)"""
    return smooth((y - 47) / 50.0)
def part(W, H, pad, wide, p_at, belly=None, shade=1.0, y0=0, claws=None, marks=.06, seed=0, stripes=()):
    """a part W x H dots; pad = dots more at its top and bottom (under its neighbours); wide(y) = its own shape; p_at(y) = how much of it is scales;
    belly(y) = so wide are the pale plates of a snake's belly in front; y0 = where it begins on the whole trunk, so the pattern goes on from part to part"""
    k = SKIN; hh = H + 2 * pad; a = np.zeros((hh, W, 4), np.uint8)
    for y in range(hh):
        yy = y - pad; x0, x1 = wide(yy); Y = yy + y0; p = p_at(yy); bw = belly(yy) if belly else 0
        for x in range(x0, x1 + 1):
            d = min(x - x0, x1 - x); u = (x - x0) / max(1, x1 - x0); lit = .3 + .6 * u; sc = is_scale(x, Y + 40, p, 11 + seed)
            if bw and x > x1 - 1 - bw and d >= 1:
                m = Y % 5; c = (206, 208, 142) if m not in (0, 4) else (166, 172, 108) if m == 4 else (108, 120, 72)
                if x == x1 - bw: c = mix(c, k["D"], .35)
                if x == x1 - 1: c = mix(c, (244, 242, 196), .4)
            elif d == 0: c = mix(RIND["o"], k["o"], smooth(p * 1.6 - .2))
            elif d == 1 and p < .5: c = mix(RIND["o"], scale_dot(x, Y + 40, lit), smooth(p * 1.6)) if not sc else scale_dot(x, Y + 40, lit)
            elif sc:
                c = scale_dot(x, Y + 40, lit)
                for sy, sx0, sx1 in stripes:                # the dark stripes on his back
                    if sy <= yy < sy + 2 and sx0 <= x < sx1: c = k["D"] if y % 2 else mix(k["D"], k["o"], .4)
            else:
                c = rind_dot(x, d if d > 1 else 2, Y + 40, lit, marks, seed)
                if p > .12: c = mix(c, k["l"], min(.45, p * .6))                    # the rind itself turns greener too
            if shade != 1: c = tuple(int(v * shade) for v in c)
            a[y, x] = tuple(c) + (255,)
    for x, y, c in claws or (): a[y + pad, x] = c + (255,)
    return Image.fromarray(a)
CL = (226, 220, 188); CD = (120, 112, 84)
def body_parts():
    P = {}
    P["upper"] = part(16, 20, 1, lambda y: (2, 13) if y < 0 else (1, 14) if y < 2 else (0, 15), lambda y: 0, seed=1)
    P["middle"] = part(16, 20, 1, lambda y: (0, 15), lambda y: change(y + 20), y0=20, seed=1)
    P["lower"] = part(16, 18, 1, lambda y: (0, 15) if y < 15 else (1, 14), lambda y: change(y + 40), y0=40, seed=1)
    full = lambda y: 1; none = lambda y: 0; bone = lambda L, sh: [(x, y, tuple(int(v * sh) for v in c)) for x, y, c in L]
    for n, sh in (("f", 1.0), ("b", .66)):
        # his arms are a melon's arms
        P["arm_" + n] = part(9, 26, 1, lambda y: (1, 7) if y < 1 else (0, 8), none, shade=sh, seed=2, marks=.09)
        P["hand_" + n] = part(10, 26, 1, lambda y: (0, 8) if y < 18 else (0, 9), none, shade=sh, seed=3, marks=.09)
        # his legs are a snake's skin, with claws on the feet
        P["leg_" + n] = part(9, 26, 1, lambda y: (0, 8), lambda y: change(58 + y), shade=sh, seed=4, y0=58, marks=.09, stripes=((12, 1, 4), (18, 1, 5)))
        P["shin_" + n] = part(8, 26, 1, lambda y: (0, 7), lambda y: change(84 + y), shade=sh, seed=5, stripes=((11, 1, 5), (18, 1, 4)))
        P["foot_" + n] = part(15, 6, 0, lambda y: (0, 7) if y < 1 else (0, 10) if y < 2 else (0, 12) if y < 3 else (0, 13), full, shade=sh, claws=bone(((13, 3, CL), (14, 4, CL), (14, 5, CL), (13, 5, CL), (11, 5, CL), (12, 5, CD), (9, 5, CL), (10, 5, CD)) + tuple((x, 5, SKIN["o"]) for x in range(0, 9)), sh))
    return P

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
    """a piece of a loose end, 9 long and 5 wide; the last one is frayed"""
    q = LIN; W, H = 9, 5; a = np.zeros((H, W, 4), np.uint8)
    for x in range(W):
        for y in range(H):
            c = q["o"] if y in (0, H - 1) else q["d"] if y == 1 else q["c"] if (x + y + n) % 4 else q["b"]
            if (x + 3 * n) % 7 == 0 and y in (2, 3): c = q["a"]
            a[y, x] = c + (255,)
    if end:
        for y, m in ((0, 5), (1, 7), (2, 8), (3, 6), (4, 4)): a[y, m:] = 0
        for y, x in ((1, 6), (2, 7), (3, 5)): a[y, x] = q["o"] + (255,)
    return Image.fromarray(a)
KNOT = [".ooooo.", "odccbbo", "ocdbaco", "obaodco", "ocbbcbo", ".ooooo."]
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    save(head(0), "head"); save(head(1), "head_hiss"); save(grid(EYE, EYEPAL), "eye"); star().resize((160, 160), Image.BILINEAR).save(os.path.join(OUT, "glint.png")); glow(96, top=215, pw=2.6).save(os.path.join(OUT, "glow.png"))
    for n, im in body_parts().items(): save(im, "b_" + n)
    save(band(), "band"); save(grid(KNOT, LIN), "knot"); save(tail(0), "tail1"); save(tail(1), "tail2"); save(tail(2, True), "tail3")
    for k in "ab":
        save(hair_link(k), "h%s_link" % k); save(hair_link(k, True), "h%s_neck" % k)
        pal = dict(KIND[k]); pal.update(RED); save(grid(SNAKE_SHUT, pal), "h%s_head" % k); save(grid(SNAKE_OPEN, pal), "h%s_bite" % k)
    pal = dict(KIND["g"]); pal.update(RED); save(big_link("g"), "g_link"); save(big_link("g", 7), "g_neck"); save(big_tail(), "g_tail"); save(grid(BIG_SHUT, pal), "g_head"); save(grid(BIG_OPEN, pal), "g_bite")
    save(turn("g", 28, 18, ((5, 8), (4, 12), (9, 13), (18, 9), (23.5, 5.5), (23, 9)), 8), "g_coil1"); save(turn("g", 28, 18, ((5, 8), (4, 12), (10, 12.5), (19, 9), (23.5, 5.5), (23, 8)), 8, (3, 0)), "g_coil2")
    save(turn("g", 20, 15, ((4, 7), (3, 10.5), (8, 11), (14, 7), (16.5, 4), (16, 7)), 7), "g_thigh")
    save(turns("a", 18, 22, (((3, 5.5), (2.5, 8.5), (7, 9), (12, 6), (15, 3), (15, 5.5)), ((3, 13.5), (2.5, 17), (7, 17.5), (12, 14), (15, 10.5), (15, 13))), 5), "a_arm"); save(turn("b", 18, 13, ((3, 6), (2.5, 9), (7, 9.5), (12, 6.5), (15, 3.5), (15, 6)), 5), "b_arm"); save(mane(), "mane")
    print("drawn")
