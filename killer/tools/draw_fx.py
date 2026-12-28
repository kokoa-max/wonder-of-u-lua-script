"""Draws the effect pictures of Outis: cuts of white light with a blue-violet rim that turn into black ink, thrusts, stars, sparks, lightning, golden flames, his mark.
All in his own pixel size (1 picture pixel = 1 of his pixels) with hard edges. usage: python draw_fx.py <folder for the pictures> [names ...]"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image
import weapons, shine
from weapons import Shape, SS, curve
OUT = sys.argv[1] if __name__ == "__main__" else ""; ONLY = sys.argv[2:] if __name__ == "__main__" else []
LIGHT = [(9, 9, 15), (24, 27, 44), (47, 57, 82), (100, 127, 190), (161, 187, 230), (211, 238, 255), (255, 255, 255)]            # ink ... rim ... white
ORANGE = [(92, 30, 14), (168, 58, 20), (236, 112, 28), (255, 178, 58), (255, 232, 140), (255, 252, 226)]
VIOLET = [(44, 24, 92), (92, 52, 178), (158, 104, 250), (214, 180, 255), (250, 244, 255)]
GOLD = [(150, 78, 16), (222, 138, 28), (250, 188, 48), (255, 222, 92), (255, 243, 168), (255, 254, 236)]
META = {}
def save(name, a, **meta):
    im = Image.fromarray(a, "RGBA") if isinstance(a, np.ndarray) else a; assert im.width <= 512 and im.height <= 512, (name, im.size); META[name] = dict(w=im.width, h=im.height, **meta)
    if OUT: im.save(os.path.join(OUT, name + ".png"))
    return im
def colour(t, tones):
    """t = number of the tone for every pixel, -1 = nothing"""
    o = np.zeros(t.shape + (4,), np.uint8); on = t >= 0; o[on, :3] = np.array(tones, np.uint8)[t[on]]; o[on, 3] = 255; return o
def noise(h, w, cy, cx, seed, wrap=False):
    r = np.random.default_rng(seed); gy, gx = int(h / cy) + 4, int(w / cx) + 4; g = r.random((gy, gx)).astype(np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); return cv2.remap(g, xx / cx + 1, yy / cy + 1, cv2.INTER_CUBIC, borderMode=cv2.BORDER_WRAP)
def table(seed, cell_a, cell_b, n=64):
    """smooth noise over two free coordinates, looked up with at(a, b). It repeats without a seam after n cells"""
    r = np.random.default_rng(seed); g = np.pad(r.random((n, n)), 4, mode="wrap").astype(np.float32); g = cv2.resize(g, ((n + 8) * 16,) * 2, interpolation=cv2.INTER_CUBIC); m = n * 16
    return lambda a, b: cv2.remap(g, (np.mod(b / cell_b * 16, m) + 64).astype(np.float32), (np.mod(a / cell_a * 16, m) + 64).astype(np.float32), cv2.INTER_LINEAR)
def clean(t, n=5):
    """no lost single pixels"""
    k, lab, st, _ = cv2.connectedComponentsWithStats((t >= 0).astype(np.uint8), connectivity=8)
    for i in range(1, k):
        if st[i, 4] < n: t[lab == i] = -1
    return t
# ------------------------------------------------------------------------------------------------ the cuts
def band(u, v, px, seed, ink=False, torn=.34, streak=.30):
    """tones of a cut. u = 0 (where the swing began) .. 1 (its head), v = 0 (the sharp outer edge) .. 1 (inside), px = how thick it is there in pixels"""
    n1, n2 = table(seed, .16, .30), table(seed + 5, .07, .9); s = n2(v, u); w = v + (n1(v, u) - .5) * streak * (1 - .5 * u); t = np.full(u.shape, -1, int); on = (v >= 0) & (v <= 1) & (u >= 0) & (u <= 1) & (u > s * torn) & (px > .6)
    dark = np.clip((.55 - u) / .55, 0, 1) * .42
    x = w + dark
    if not ink:
        t[on] = 2; t[on & (x < .93)] = 3; t[on & (x < .80)] = 4; t[on & (x < .64)] = 5; t[on & (x < .48)] = 6; t[on & (v < .05) & (px > 8)] = 4; t[on & (px < 3.2) & (t < 5)] = 5
    else:
        h = table(seed + 9, .22, .13)(v, u); on = on & (h > .33) & (u > s * .55 + .03); t[on] = 0; t[on & (n1(v + .3, u) > .60)] = 1; t[on & (v < .10)] = 3; t[on & (v < .10) & (h > .62)] = 4; t[on & (abs(v - .62) < .05) & (h > .58)] = 2
    return t
def crescent(R, thick, span, seed, ink=False, hairs=5, head=.86):
    """a swing round a point: a crescent, thick near its head and drawn out thin where it began. It runs anticlockwise and its head points up"""
    W = 512; k = 2; c = (W * k // 2, W * k // 2); yy, xx = np.mgrid[0:W * k, 0:W * k].astype(np.float32); dx, dy = (xx - c[0]) / k, -(yy - c[1]) / k; r = np.hypot(dx, dy); a = np.degrees(np.arctan2(dy, dx)); u = (a + span * .5) / span
    T = lambda u: thick * np.where(u < head, np.clip(u / head, 0, 1) ** 1.15, np.sqrt(np.clip(1 - ((u - head) / (1 - head)) ** 2, 0, 1)))
    px = T(u); v = np.where(px > .3, (R - r) / np.maximum(px, .3), -1); t = band(u, v, px, seed, ink); rng = np.random.default_rng(seed + 1)
    for i in range(hairs):                                                          # hairs of light beside it
        off = rng.uniform(4, 13) * (1 if i % 2 else -1); b, e = sorted(rng.uniform(.18, 1.0, 2)); e = max(e, b + .22); q = R + off if off > 0 else R - T(u) + off; m = (abs(r - q) < rng.choice((.6, 1.0)) * np.clip((u - b) / .08, 0, 1) * np.clip((e - u) / .2, 0, 1)) & (u > b) & (u < e); t[m & (t < 0)] = 0 if ink else int(rng.choice((3, 4, 5)))
    return t[k // 2::k, k // 2::k], (W / 2, W / 2)
def crop(t, at=None, pad=2):
    ys, xs = np.nonzero(t >= 0); x0, x1, y0, y1 = max(0, xs.min() - pad), min(t.shape[1], xs.max() + pad + 1), max(0, ys.min() - pad), min(t.shape[0], ys.max() + pad + 1); return t[y0:y1, x0:x1], (at[0] - x0, at[1] - y0) if at else (x0, y0)
def cuts():
    for name, R, th, span, seed, hairs in (("cutA", 230, 54, 156, 3, 8), ("cutB", 240, 24, 176, 11, 8)):
        t, c = crescent(R, th, span, seed, hairs=hairs); t, at = crop(clean(t), c); save(name, colour(t, LIGHT), at=at, r=R, head=span * .5)
    t, c = crescent(233, 60, 156, 3, ink=True, hairs=0); rng = np.random.default_rng(5)
    for _ in range(46):                                                             # flakes that have come off
        a, r = math.radians(rng.uniform(-60, 72)), 234 + rng.uniform(-62, 16); x, y, s = 256 + r * math.cos(a), 256 - r * math.sin(a), rng.uniform(1.2, 4.2); P = [(x + s * rng.uniform(.5, 1.3) * math.cos(q), y + s * rng.uniform(.5, 1.3) * math.sin(q)) for q in np.sort(rng.uniform(0, 6.28, 5))]; m = np.zeros(t.shape, np.uint8); cv2.fillPoly(m, [np.array(P, np.int32)], 1); t[m > 0] = int(rng.choice((0, 0, 0, 1, 3)))
    t, at = crop(clean(t, 3), c); save("cutK", colour(t, LIGHT), at=at, r=230, head=78)
def rings():
    """a flat round cut all around him, seen from the side: the half behind him and the half in front of him"""
    W, H, k = 512, 170, 2; yy, xx = np.mgrid[0:H * k, 0:W * k].astype(np.float32); dx, dy = (xx - W * k / 2) / k, (yy - H * k / 2) / k / .30; r = np.hypot(dx, dy); a = np.mod(np.arctan2(dy, dx) / (2 * math.pi), 1)
    for name, lo, seed in (("ringF", True, 21), ("ringB", False, 33)):
        u = np.where(dy >= 0, a * 2, (a - .5) * 2); half = dy >= 0 if lo else dy < 0; px = 36 * np.sin(np.pi * np.clip(u, 0, 1)) ** .55 + 2; v = (246 - r) / px; t = band(np.clip(u, 0, 1) * .6 + .4, np.where(half, v, -1), px, seed, torn=.2, streak=.36); rng = np.random.default_rng(seed)
        for i in range(6): q = 246 + rng.uniform(-62, 6); b, e = sorted(rng.uniform(.02, .98, 2)); e = max(e, b + .25); m = half & (abs(r - q) < .9 * np.clip((u - b) / .1, 0, 1) * np.clip((e - u) / .1, 0, 1)) & (u > b) & (u < e); t[m & (t < 0)] = int(rng.choice((3, 4, 5)))
        t = clean(t[k // 2::k, k // 2::k]); t2, at = crop(t, (W / 2, H / 2)); save(name, colour(t2, LIGHT), at=at, r=246)
def thrust():
    """a stab: a long spear of light with a white core and thin lines beside it. Its tip is on the right"""
    W, H, k = 512, 84, 2; yy, xx = np.mgrid[0:H * k, 0:W * k].astype(np.float32); x, y = xx / k, yy / k - H / 2; q = x / 506; T = 15 * np.clip(1 - q, 0, 1) ** .62 * np.clip(q / .10, 0, 1) ** .7; n = table(41, 9, 120)(y, x); v = abs(y + (n - .5) * 3) / np.maximum(T, .2); t = np.full(x.shape, -1, int); on = (v < 1) & (q < 1) & (T > .35)
    t[on] = 3; t[on & (v < .84)] = 4; t[on & (v < .66)] = 5; t[on & (v < .46)] = 6; t[on & (T < 2.2)] = 6; rng = np.random.default_rng(8)
    for i in range(11): y0 = rng.uniform(5, 38) * (1 if i % 2 else -1); b = rng.uniform(.02, .55); e = b + rng.uniform(.18, .42); g = rng.choice((.5, .5, 1.0)); m = (abs(y - y0 * (1 - .35 * q)) < g * np.clip((q - b) / .05, 0, 1) * np.clip((e - q) / .12, 0, 1)) & (q > b) & (q < min(e, .985)); t[m & (t < 0)] = int(rng.choice((3, 4, 5, 6)))
    t2, at = crop(clean(t[k // 2::k, k // 2::k]), (0, H / 2)); save("thrust", colour(t2, LIGHT), at=at, long=506)
def star():
    """the flash on the target: a small star with one very long thin needle through it"""
    W, H, k = 512, 190, 4; yy, xx = np.mgrid[0:H * k, 0:W * k].astype(np.float32); x, y = (xx + .5) / k - W / 2, (yy + .5) / k - H / 2; t = np.full(x.shape, -1, int); I = np.zeros(x.shape, np.float32)
    def ray(ang, l, w, p=1.0): c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); a, b = x * c + y * s, -x * s + y * c; return np.clip(1 - np.abs(a) / l, 0, 1) ** p * w - np.abs(b)
    thin = np.maximum(ray(0, 254, 7, 1.7), np.where(abs(x) < 250, .62, -1) - abs(y)); up = ray(90, 92, 7, 1.5); d1, d2 = ray(38, 52, 4.4, 1.2), ray(-38, 52, 4.4, 1.2); m = np.maximum.reduce([thin, up, d1, d2, 15 - np.hypot(x, y) * 1.05]); cov = cv2.resize((m > 0).astype(np.float32), (W, H), interpolation=cv2.INTER_AREA); core = cv2.resize((m > 1.5).astype(np.float32), (W, H), interpolation=cv2.INTER_AREA); o = np.full((H, W), -1, int); o[cov > .42] = 5; o[core > .4] = 6
    grow = cv2.dilate((o >= 0).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; X = np.abs(np.arange(W) - W / 2)[None, :]; o[grow & (o < 0) & (X < 120)] = 4; o[grow & (o < 0) & (X < 170)] = 3; o[(o == 6) & (X > 215)] = 5; save("star", colour(o, LIGHT), long=500)
def giant():
    """the last cut: a line of light from edge to edge with torn black ink along it"""
    W, H, k = 512, 128, 2; yy, xx = np.mgrid[0:H * k, 0:W * k].astype(np.float32); x, y = xx / k - W / 2, yy / k - H / 2; q = np.abs(x) / 252; env = np.clip(1 - q, 0, 1); n = table(61, 11, 46); t = np.full(x.shape, -1, int); up = y < 0; lean = x + np.abs(y) * np.where(up, 2.6, -2.6)
    ink = 46 * env ** .42 * np.clip(table(64, 1, 15)(np.where(up, 0.0, 30.0), lean) * 1.5 - .42, .03, 1) * np.where(up, 1, .78) + 3.5 * env ** .3; fr = table(63, 7, 60)(y, lean); on = (abs(y) < ink) & (fr > .16 + .30 * (abs(y) / np.maximum(ink, 1)) ** 2); t[on] = 0; t[on & (fr > .72)] = 1
    T = 7.5 * env ** .55; v = np.abs(y + (n(y * 0 + 40, x) - .5) * 2.4) / np.maximum(T, .3); L = (v < 1) & (q < 1); t[L] = 3; t[L & (v < .86)] = 4; t[L & (v < .70)] = 5; t[L & (v < .52)] = 6; rng = np.random.default_rng(9)
    for i in range(10): y0 = rng.uniform(9, 40) * (1 if i % 2 else -1); b = rng.uniform(-.8, .3); e = b + rng.uniform(.3, .7); xx2 = x / 252; m = (abs(y - y0) < .8 * np.clip((xx2 - b) / .08, 0, 1) * np.clip((e - xx2) / .08, 0, 1)) & (xx2 > b) & (xx2 < min(e, .96)); t[m] = int(rng.choice((3, 4, 5)))
    t = t[k // 2::k, k // 2::k]; X, Y = x[k // 2::k, k // 2::k], y[k // 2::k, k // 2::k]
    # the outer edge of the ink catches the light: one unbroken line, one pixel wide (found in the finished pixels: in the finer drawing it fell apart into dots)
    dark = (t == 0) | (t == 1); none = t < 0; out = np.where(Y < 0, np.roll(none, 1, 0), np.roll(none, -1, 0)); edge = dark & out; far = np.abs(X) / 252 + (table(65, 9, 20)(Y * 0 + 5, X) - .5) * .5; t[edge & (far < .97)] = 2; t[edge & (far < .74)] = 3
    t2, at = crop(clean(t), (W / 2, H / 2)); save("giant", colour(t2, LIGHT), at=at, long=504)
# ------------------------------------------------------------------------------------------------ ink
def ink(s, name, seed, **meta): a = shine.wet(s.body, None, s.lines, s.o, seed=seed); im = Image.fromarray(a, "RGBA"); b = im.getbbox(); return save(name, im.crop((b[0] - 1, b[1] - 1, b[2] + 1, b[3] + 1)), **meta)
def ribbons():
    s = Shape(-120, -60, 120, 60); s.line([(-112, 18), (-74, -14), (-30, -22), (10, 6), (50, 26), (86, 8), (110, -22)], [.6, 6, 12, 9, 13, 6, .6]); s.line([(-40, -20), (-8, -38), (28, -36), (52, -46)], [6, 7, 4, .5]); s.line([(44, 25), (70, 36), (92, 34)], [7, 4, .5]); s.dot(-10, -48, 2.6); s.dot(98, 42, 2.2); s.dot(-88, 24, 2.2); s.dot(66, -14, 3); ink(s, "rib1", 71)
    s = Shape(-90, -76, 90, 76); s.line([(-80, 48), (-46, 20), (-30, -20), (-2, -48), (36, -42), (44, -10), (18, 8), (0, -8)], [.6, 7, 12, 13, 10, 8, 5, 1]); s.line([(-38, 6), (-10, 26), (24, 40), (62, 34), (80, 14)], [6, 9, 8, 5, .5]); s.line([(-52, 26), (-56, 48), (-44, 64)], [5, 4, .5]); s.dot(56, -56, 3); s.dot(-60, -10, 2.4); s.dot(40, 58, 2.6); s.dot(74, 52, 1.8); ink(s, "rib2", 77)
def flakes():
    """a cloud of ink flakes with a few glowing ones in it; it opens when it is drawn larger"""
    N = 256; t = np.full((N, N), -1, int); r = np.random.default_rng(14)
    for i in range(58):
        a = r.uniform(0, 6.283); d = 112 * math.sqrt(r.uniform(.03, 1)); x, y = N / 2 + d * math.cos(a), N / 2 + d * math.sin(a); s = r.uniform(1.6, 6.4) * (1.15 - d / 190); lit = i % 4 == 0; s = min(s, 2.6) if lit else s; th = a + r.uniform(-.7, .7); c, n = math.cos(th), math.sin(th); P = [(x + (u * c - w * n) * s, y + (u * n + w * c) * s) for u, w in ((1.7, .1), (.3, .8 * r.uniform(.6, 1.2)), (-1.2, .2), (-.2, -.8 * r.uniform(.6, 1.2)))]
        m = np.zeros((N, N), np.uint8); cv2.fillPoly(m, [np.round(np.array(P)).astype(np.int32)], 1); t[m > 0] = int(r.choice((4, 5, 6))) if lit else int(r.choice((0, 0, 0, 1)))
        if not lit and s > 3: e = (m > 0) & (np.roll(m, 1, 0) == 0); t[e] = int(r.choice((2, 3)))
    save("flakes", colour(t, LIGHT))
def disc():
    """the flat spinning disc of ink in which he vanishes"""
    W, H, k = 320, 100, 2; yy, xx = np.mgrid[0:H * k, 0:W * k].astype(np.float32); dx, dy = (xx - W * k / 2) / k, (yy - H * k / 2) / k / .28; r = np.hypot(dx, dy); a = np.arctan2(dy, dx); s = np.mod(a / (2 * math.pi) * 3 + r / 58, 1); n = table(91, .3, 22)(np.mod(a, 6.283), r); edge = 152 - 22 * np.mod(a / (2 * math.pi) * 3 + r * 0 + .2, 1) * (n + .3); on = (r < edge) & (r > 16 + 20 * n) & (s > .20 + .25 * n); t = np.full(r.shape, -1, int); t[on] = 0; t[on & (s > .62)] = 1; t[on & (s > .86)] = 2; t[on & (s > .93) & (n > .42)] = 3; t[on & (s > .955) & (n > .62)] = 5; save("disc", colour(clean(t[k // 2::k, k // 2::k]), LIGHT))
def feather():
    """black feathers of ink burst out of him"""
    N = 420; s = Shape(-N // 2, -N // 2, N // 2, N // 2); r = np.random.default_rng(23)
    for i in range(17):
        a = i / 17 * 6.283 + r.uniform(-.14, .14); l, w0 = r.uniform(90, 178), r.uniform(9, 17); b = r.uniform(-.38, .38); r0 = r.uniform(24, 46); P = [(math.cos(a + b * u) * (r0 + (l - r0) * u), math.sin(a + b * u) * (r0 + (l - r0) * u)) for u in (0, .3, .65, 1)]; s.line(P, [1, w0, w0 * .8, .5])
        for j in range(3): u = r.uniform(.35, .85); q = math.cos(a + b * u) * (r0 + (l - r0) * u), math.sin(a + b * u) * (r0 + (l - r0) * u); th = a + r.choice((-1, 1)) * 2.4; e = r.uniform(5, 11); s.poly([(q[0], q[1]), (q[0] + 13 * math.cos(th) + 2, q[1] + 13 * math.sin(th)), (q[0] - e * math.cos(a), q[1] - e * math.sin(a))], cut=True)      # the slits of a feather
    ink(s, "feather", 81)
# ------------------------------------------------------------------------------------------------ sparks, light
def streaks(N, n, l0, l1, seed, gap, tones, w=(1, 3)):
    t = np.full((N, N), -1, int); r = np.random.default_rng(seed)
    for i in range(n):
        a = (i + r.uniform(-.35, .35)) / n * 6.283; l = r.uniform(l0, l1); b = r.uniform(gap, gap * 2.1); q = r.uniform(*w)
        for d in np.arange(b, min(b + l, N / 2 - 2), .5):
            u = (d - b) / l; h = q * math.sin(math.pi * min(1, .15 + u * .85)) / 2 + .35; k = int(np.clip(round((len(tones) - 1) * (.30 + .75 * u - .15 * (u > .9))), 0, len(tones) - 1)); cx, cy = N / 2 + d * math.cos(a), N / 2 + d * math.sin(a)
            for o in np.arange(-h, h + .1, .5): x, y = int(cx - o * math.sin(a)), int(cy + o * math.cos(a)); t[y, x] = max(t[y, x], k)
    return t
def bursts():
    save("sparks", colour(clean(streaks(232, 21, 18, 64, 4, 18, ORANGE), 3), ORANGE)); N, k = 400, 2; yy, xx = np.mgrid[0:N * k, 0:N * k].astype(np.float32); dx, dy = (xx / k - N / 2), (yy / k - N / 2); r = np.hypot(dx, dy); a = np.mod(np.arctan2(dy, dx), 6.2832); n2 = table(57, 6.2832 / 16, 34, 16); n3 = table(58, 6.2832 / 32, 30, 32); e = 66 + 96 * np.clip(n2(a, r * 0 + 9) - .34, 0, 1) ** 1.1 * 1.35 + 34 * (n3(a, r * .5) - .5); v = r / e + (n3(a, r * .9 + 40) - .5) * .30
    t = np.full(r.shape, -1, int)
    for i, q in enumerate((1.0, .86, .70, .52, .36, .22)): t[v < q] = i
    t[(v < .30) & (r < 8 + 0 * r)] = 5; t = t[k // 2::k, k // 2::k]; s = streaks(N, 30, 40, 96, 6, 64, ORANGE, (1.2, 3.6)); t = np.maximum(t, s); save("blast", colour(clean(t), ORANGE))
def glow():
    N = 220; t = np.full((N, N), -1, int); r = np.random.default_rng(31)
    for i in range(40):
        a = r.uniform(0, 6.283); d = 98 * math.sqrt(r.uniform(.05, 1)); x, y = int(N / 2 + d * math.cos(a)), int(N / 2 + d * math.sin(a)); s = int(r.choice((1, 2, 2, 3, 3)))
        for j in range(-s * 2, s * 2 + 1):
            for i2 in range(-s * 2, s * 2 + 1):
                m = abs(i2) + abs(j) * (.75 if s > 1 else 1)
                if m <= s: t[y + j, x + i2] = max(t[y + j, x + i2], 6 if m <= s * .5 else 5)
                elif m <= s + 1 and s > 1: t[y + j, x + i2] = max(t[y + j, x + i2], 3)
    save("glow", colour(t, LIGHT))
def shock():
    """an upright ring of pressed air, seen half from the side"""
    W, H, k = 116, 330, 2; yy, xx = np.mgrid[0:H * k, 0:W * k].astype(np.float32); dx, dy = (xx - W * k / 2) / k / .30, (yy - H * k / 2) / k; r = np.hypot(dx, dy); a = np.arctan2(dy, dx); u = np.mod(a / 6.2832, 1); n = table(19, .0625, 40, 16); px = 17 * (.55 + .45 * np.cos(a)) + 3; v = (160 - r) / px; on = (v > 0) & (v < 1) & (n(u, r * 0) > .10); t = np.full(r.shape, -1, int); t[on] = 3; t[on & (v < .78)] = 4; t[on & (v < .58)] = 5; t[on & (v < .34)] = 6; m = (abs(r - 136) < 1.4) & (n(u + .4, r * 0) > .48); t[m & (t < 0)] = 4; save("shock", colour(clean(t[k // 2::k, k // 2::k]), LIGHT))
def bolts():
    W, H = 236, 150; t = np.full((H, W), -1, int); r = np.random.default_rng(12)
    def bolt(P, w):
        Q = [P[0]]
        for a, b in zip(P, P[1:]): n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 13)); Q += [(a[0] + (b[0] - a[0]) * i / n + r.uniform(-6, 6) * (i < n), a[1] + (b[1] - a[1]) * i / n + r.uniform(-6, 6) * (i < n)) for i in range(1, n + 1)]
        for th, c in ((w + 4, 1), (w + 2, 2), (w, 3), (max(1, w - 1), 4)):
            m = np.zeros((H, W), np.uint8); cv2.polylines(m, [np.array(Q, np.int32)], False, 1, max(1, int(th))); t[(m > 0) & (t < c)] = c
        return Q
    Q = bolt([(8, 124), (70, 70), (128, 92), (226, 20)], 3); bolt([Q[len(Q) // 3], (92, 20)], 1); bolt([Q[len(Q) // 2], (150, 132), (196, 122)], 2); bolt([Q[-6], (212, 72)], 1); save("bolt", colour(t, VIOLET))
# ------------------------------------------------------------------------------------------------ golden flames
def flames(n=4):
    """golden flames that rise around him: n moments of a loop. They leave his middle free, so he is seen in front of them. Below the floor they end in licks (the ground hides them; they are seen when he leaps)"""
    W, H, D, k = 230, 340, 34, 2; yy, xx = np.mgrid[0:(H + D) * k, 0:W * k].astype(np.float32); x, y = xx / k - W / 2, H - yy / k; A, B, C = table(88, 34, 15, 16), table(89, 17, 9, 32), table(90, 68, 60, 8); L = 16 * 34
    for i in range(n):
        f = i / n * L; sway = (C(y - f, x * .15) - .5) * 58 * np.clip(y / 90, 0, 1); X = x + sway; a = A(y * .62 - f, X); b = B(y * .9 - f, X + 50); wide = 58 + 26 * np.clip(y / 70, 0, 1) - 66 * np.clip((y - 110) / 225, 0, 1) ** 1.15; h = np.clip(1 - (np.abs(X * .8 + x * .2) / wide) ** 2.4, 0, 1); I = h * (1.16 - .86 * np.clip(y / 330, 0, 1)) + ((a - .5) * 1.35 + (b - .5) * .55) * np.clip(h * 1.6, 0, 1) - .7 * np.clip((y - 282) / 54, 0, 1) - np.clip((14 - y) / (D + 14), 0, 1) ** 1.5 * (.55 + 1.9 * np.clip(B(y * .35 - f * .6, X * 1.5 + 90) - .2, 0, 1) + 1.2 * (np.abs(x) / 58) ** 2) - 3 * np.clip((-y - D * .45) / (D * .5), 0, 1) ** 1.3
        t = np.full(x.shape, -1, int)
        for j, q in enumerate((.52, .60, .70, .84, 1.0, 1.18)): t[I > q] = j
        t[y < 1 - D] = -1; save("flame%d" % (i + 1), colour(clean(t[k // 2::k, k // 2::k], 12), GOLD), at=(W / 2, H))
def mark():
    """his mark on the one he goes for: a blue flower with six petals, made of pale light. Drawn after a real spring star: three petals lie in front, three behind, each comes to a point and has a
    dark vein down its middle, and there are six small stamens. Drawn twice as fine as he is (the script shows it half as big)"""
    N = 132; k = 6; c = N / 2 - .5; t = np.full((N, N), -1, int); yy, xx = np.mgrid[0:N * k, 0:N * k].astype(np.float32); X, Y = (xx + .5) / k - .5 - c, (yy + .5) / k - .5 - c
    def small(b): return cv2.resize(b.astype(np.float32), (N, N), interpolation=cv2.INTER_AREA) >= .5
    def petal(deg, long, wide, back):
        a = math.radians(deg); u, v = X * math.cos(a) + Y * math.sin(a), -X * math.sin(a) + Y * math.cos(a); q = np.clip((u - 5) / (long - 5), 0, 1); w = wide * np.sin(np.pi * q ** .82) ** .78 * (1 - .22 * q); on = (u > 5) & (u < long)
        m = small(on & (abs(v) < w)); rim = small(on & (abs(v) < w + 1.5) & (u > 9)); t[rim & ~m] = 0                       # (a dark line round it, so that one petal stands out from the next)
        lit = v * (1 if math.cos(a) * .5 + math.sin(a) * -.3 > 0 else -1) < 0                                               # the light comes from above
        t[m] = 1 if back else 2; t[m & small(on & (abs(v) < w * .80))] = 2 if back else 3; t[m & small(on & lit & (abs(v) < w * .62) & (q > .16))] = 3 if back else 4
        t[m & small(on & (abs(v) < .9 * (1 - .5 * q)) & (q > .10) & (q < .80))] = 1; t[m & small(on & (abs(abs(v) - w * .40) < .45) & (q > .28) & (q < .62))] = 2 if not back else 1
        t[m & small(on & (q > .93))] = 5 if not back else 4
    for i in range(3): petal(-90 + 60 + 120 * i, 57, 14.5, True)
    for i in range(3): petal(-90 + 120 * i, 60, 15.5, False)
    r = np.hypot(X, Y); t[small(r < 7.4)] = 1; t[small(r < 6.0)] = 4; t[small(r < 3.0)] = 5
    for i in range(6):                                                              # the stamens
        a = math.radians(-60 + 60 * i); u, v = X * math.cos(a) + Y * math.sin(a), -X * math.sin(a) + Y * math.cos(a); t[small((abs(v) < .7) & (u > 6) & (u < 12))] = 4; h = np.hypot(u - 13.2, v); t[small(h < 2.8)] = 0; t[small(h < 1.9)] = 5
    tones = np.array([(20, 48, 150), (44, 98, 226), (84, 154, 255), (146, 198, 255), (210, 232, 255), (255, 255, 255)], np.uint8); m = (t >= 0).astype(np.float32); g = np.clip(cv2.GaussianBlur(m, (0, 0), 2.6) * 1.35 + cv2.GaussianBlur(m, (0, 0), 6) * .8, 0, 1); st = np.round(g * 5) / 5
    o = np.zeros((N, N, 4), np.uint8); o[..., :3] = (58, 122, 255); o[..., 3] = (st * 150).astype(np.uint8); o[t >= 0, :3] = tones[t[t >= 0]]; o[t >= 0, 3] = 255; save("mark", Image.fromarray(o, "RGBA"))
ALL = dict(cuts=cuts, rings=rings, thrust=thrust, star=star, giant=giant, ribbons=ribbons, flakes=flakes, disc=disc, feather=feather, bursts=bursts, glow=glow, shock=shock, bolts=bolts, flames=flames, mark=mark)
if __name__ == "__main__":
    for n, f in ALL.items():
        if not ONLY or n in ONLY: f()
    for n, m in META.items(): print(n, m)
