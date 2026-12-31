"""The two auras of Outis, drawn by arithmetic. One pixel of a picture is one of his pixels (he is 208 of them tall).
GOLDEN: a web of light like the pattern the sun draws on the floor of a pool, pulled tall and narrow: thin bright lines, knots where three of them meet, see-through amber between them. Close to him everything
        runs together into one white-hot light. It rises without a break: N moments of a loop, each one shifted upwards by the same distance; the script moves every picture along with that flow while it is shown.
FOOT:   a ring of pale violet light on the ground with a low curtain of rays on it.
BLACK:  long silk ribbons that fan out of his back, thin at the root, see-through in the middle with dark edges, dissolving at the end; ink that creeps over the floor; needles that fly off; pale rays between."""
import math, os
import numpy as np, cv2
from PIL import Image
H = 208                                                                             # his height
N, LOOP, FLOW = 8, 1.96, .42                                                       # moments of the golden loop, how long it takes (s), how fast it rises (his heights a second)
DRAWN = N // 2                                                                      # so many of them are drawn: the second half of the loop is the first half seen in a mirror (everything in golden() is built so that the two fit together)
RISE = H * FLOW * LOOP                                                              # so far does it rise in one loop = the height after which the pattern repeats
K = 2
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def noise(seed, n=64, k=None):
    """smooth noise 0..1 over two free coordinates; it repeats after n cells (in its first coordinate after k)"""
    k = k or n; r = np.random.default_rng(seed); g = np.pad(r.random((k, n)), 4, mode="wrap").astype(np.float32); g = cv2.resize(g, ((n + 8) * 16, (k + 8) * 16), interpolation=cv2.INTER_CUBIC); m = n * 16; l = k * 16
    def at(a, b): a, b = np.broadcast_arrays(np.asarray(a, np.float32), np.asarray(b, np.float32)); return cv2.remap(g, (np.mod(b * 16, m) + 64).astype(np.float32), (np.mod(a * 16, l) + 64).astype(np.float32), cv2.INTER_LINEAR)
    return at
def shades(v, pts):
    """a colour for every value: pts = (value, (r, g, b)) in rising order"""
    xs = [p[0] for p in pts]; return np.dstack([np.interp(v, xs, [p[1][c] for p in pts]) for c in range(3)]).astype(np.float32)
def down(a): h, w = a.shape[:2]; return cv2.resize(a, (w // K, h // K), interpolation=cv2.INTER_AREA)
def picture(rgb, al, seed=1, steps=63):
    """the last bit of the see-through share is spread by chance, so that soft light shows no steps"""
    r = np.random.default_rng(seed).random(al.shape); a = np.floor(np.clip(al, 0, 1) * steps + r * .999) / steps; return Image.fromarray(np.dstack([np.clip(np.round(rgb), 0, 255), np.round(a * 255)]).astype(np.uint8), "RGBA")
# ------------------------------------------------------------------------------------------------ the golden web
GW, GH, GX, GY = 220, 372, 110, 340                                                 # size of a picture; the point between his feet in it (y down)
GOLD = [(0, (206, 136, 38)), (.20, (234, 170, 50)), (.42, (252, 206, 72)), (.64, (255, 230, 106)), (.84, (255, 245, 168)), (1, (255, 253, 226))]
STEEP = 1.22                                                                       # how steeply its lines rise (1.0 = steepest, 1.7 = upright and slanting ones by turns)
def points():
    """the middles of the cells, in two rows that are set off against each other: so every cell is a tall drop with a point above and one below, and no line runs level. The second row is the first one in a
    mirror. (place across, height in the pattern, how far it wavers across, its rhythm, how full of amber it is, how strong its lines are)"""
    r = np.random.default_rng(31); P = []
    for u in (-1.78, -.76, .24, 1.27, 2.26):
        X, y, wob, q, full, strong = u + r.uniform(-.12, .12), r.uniform(-.09, .09), r.uniform(.08, .17), r.uniform(0, 6.28), r.random() ** 1.4, r.uniform(.5, 1.2); P += [(X, y, wob, q, full, strong, 1), (X, y + .5, wob, q, full, strong, -1)]
    return P
PTS = points()
DOTS = ((-40, 34, 2.1, .00), (40, 34, 2.1, .50), (-27, 128, 1.6, .30), (27, 128, 1.6, .80))      # small sparks that rise with the light: place, where they start, how big, when
def golden(i, T=None):
    """one moment. Half a loop later everything is exactly the same, mirrored: so every noise is taken twice, once as it is and once from the other side (even: the two are added, odd: subtracted)"""
    t = i / N if T is None else T                                                   # 0..1 through the loop
    y, x = np.mgrid[0:GH * K, 0:GW * K].astype(np.float32); x = (x + .5) / K - GX; y = GY - (y + .5) / K                                                           # y up from the ground
    n1, n2, n3, n4 = (noise(q, 64, 4) for q in (5, 6, 9, 15)); n5, n6, n7 = noise(5, 64, 2), noise(6), noise(5); tau = 2 * math.pi; ph = tau * t      # (n1 .. n5 fit together after one loop)
    def even(n, a, c, s1, b, d): p, q = n(s1 * a, b / c + d), n((s1 + .5) * a, -b / c + d); return np.clip(.5 + (p + q - 1) * .72, 0, 1)      # (a = cells in one loop: an even number)
    def odd(n, a, c, s1, b, d): return (n(s1 * a, b / c + d) - n((s1 + .5) * a, -b / c + d)) * 1.35
    h = y / H
    # how wide it is at each height: narrow at his feet, widest at his waist and shoulders, then it closes to a few tongues above his head
    wide = np.interp(h, (-.15, 0, .16, .45, .85, 1.05, 1.25, 1.45, 1.62), (28, 32, 38, 45, 45, 41, 33, 23, 14)).astype(np.float32); wide = cv2.GaussianBlur(wide, (0, 0), 9 * K)
    s = (y - RISE * t) / RISE                                                       # the height in the pattern that rises
    # everything is bent: slow waves that rise with it, and quicker ones that run through it
    sway = (7 * np.sin(tau * s + 1.3) + 4 * np.sin(2 * tau * s + ph + .4) + 7 * odd(n4, 4, 60, s, x, 2)) * (.30 + .70 * smooth(0, 1.1, h))
    u = (x + sway) / wide; s = s + .06 * np.sin(x / 19) * math.cos(ph + .5) + .03 * np.cos(x / 9) * math.sin(2 * ph + 1)
    near = np.exp(-(np.abs(x + 10 * np.sin(tau * s + .6)) / np.interp(h, (0, .2, .45, .62, .85), (12, 13, 17, 21, 20)).astype(np.float32)) ** 2.4) * smooth(.02, .24, h) * (1 - smooth(.78, 1.00, h))                                            # close to him
    out = np.abs(u)
    k = 15 * (1 + .7 * smooth(.30, 1.10, out) + .3 * smooth(.95, 1.35, h)) * (1 - .55 * near) * (.42 + 1.25 * even(n3, 4, 1 / 1.1, s, u, 20))
    W, W2, F, S = (np.zeros(x.shape, np.float32) for _ in range(4))
    for px, py, wob, q, full, strong, m in PTS:
        for c in range(-2, 5):
            dy = s - (py + c)
            if np.abs(dy).min() > 1.5: continue
            X = m * (px + wob * math.sin(q + ph + (math.pi if m < 0 else 0)) + .10 * np.sin(tau * (s - (.5 if m < 0 else 0)) + q * 1.7))                       # every cell goes its own way across while it rises
            d = ((u - X) / 1.06) ** 2 + (dy * STEEP) ** 2
            w = np.exp(-k * np.minimum(d, 6)); W += w; W2 += w * w; F += w * full; S += w * strong
    E = 1 - W2 / np.maximum(W * W, 1e-20); F = F / np.maximum(W, 1e-20); S = S / np.maximum(W, 1e-20)                                                            # E: 0 in a cell, .5 on a line, .67 in a knot
    line = smooth(.12, .58, E); soft = np.clip(E / .5, 0, 1)
    # where it burns: everywhere round him; outwards and upwards only single lines are left, and they fade in different places. At his feet it gives way to the light on the ground
    fade = (1 - smooth(1.02, 1.50, out + .30 * (even(n1, 4, 40, s, x, 3) - .5))) * smooth(.02, .30, h) * (1 - smooth(1.12, 1.62, h + .36 * (.5 * (n6(x / 20, 9 + .5 * math.sin(ph)) + n6(-x / 20, 9 - .5 * math.sin(ph))) - .5)))
    live = np.clip(1.85 * even(n3, 4, 1 / 1.4, s, u, 7) - .16 - .26 * smooth(.55, 1.1, out), .05, 1.25) * S                                                                                   # light runs along the lines
    I = line * live * fade
    drawn = cv2.GaussianBlur(I, (0, 0), sigmaX=2.2 * K, sigmaY=17 * K)              # the light is drawn out up and down
    glow = cv2.GaussianBlur(I, (0, 0), 3.0 * K) * .55 + cv2.GaussianBlur(I, (0, 0), 9 * K) * .62 + drawn * .85
    silk = .50 + 1.0 * even(n5, 2, 1, s, x / 7 + 1.2 * np.sin(tau * s), 2)          # fine upright folds in the light between the lines
    veil = (F * .95 + .16) * (.34 + .66 * soft ** 1.3) * silk * fade * (1 - .70 * smooth(1.0, 1.5, h)) * .72
    beam = (.5 * (n7(x / 9, 3.3 + math.sin(ph) * .35) + n7(-x / 9, 3.3 - math.sin(ph) * .35)) - .40).clip(0, 1) * np.exp(-(x / 25) ** 2) * smooth(.80, 1.0, h) * (1 - smooth(1.10, 1.60, h)) * .95      # light that stands above his head
    body = near * (.30 + 1.05 * even(n2, 4, 26, s, x, 0)) * (.66 + .46 * soft)
    v = I * .92 + glow * .42 + body * .92 + beam * .30 + veil * .26 + .10
    al = 1 - (1 - np.clip(I * 1.15, 0, 1)) * (1 - np.clip(glow, 0, .8)) * (1 - np.clip(veil, 0, .6)) * (1 - np.clip(body * 1.05, 0, .97)) * (1 - np.clip(beam, 0, .5))
    for dx, y0, r0, p0 in DOTS:
        q = (t + p0) % 1; side = -1 if dx > 0 else 1; d = np.hypot(x - dx - side * 3 * math.sin(tau * (q + .1)), y - y0 - RISE * q); on = math.sin(math.pi * q) ** .7; k = np.exp(-(d / r0) ** 4) * on; g = np.exp(-(d / (r0 * 3.2)) ** 2) * on * .42; v = np.maximum(v, k * 1.1); al = 1 - (1 - al) * (1 - np.clip(k + g, 0, 1))
    v, al = down(v.astype(np.float32)), down(al.astype(np.float32))
    e = np.minimum.reduce([np.minimum(np.arange(GW), np.arange(GW)[::-1])[None] * np.ones((GH, 1)), np.minimum(np.arange(GH), np.arange(GH)[::-1])[:, None] * np.ones((1, GW))]); al = al * smooth(0, 8, e)
    return shades(np.clip(v * .84, 0, 1), GOLD), al
def golden_pictures(save):
    for i in range(DRAWN): c, a = golden(i); save("aura%d" % (i + 1), picture(c, a, 20 + i), at=(GX, GY))
# ------------------------------------------------------------------------------------------------ the light at his feet
FW, FH, FX, FY = 168, 92, 84, 74
VIOLET = [(0, (92, 84, 214)), (.3, (128, 124, 246)), (.6, (182, 184, 255)), (.82, (226, 230, 255)), (1, (255, 255, 255))]
def foot(i, n=3):
    """a ring of pale violet light lies flat on the ground round his feet; a low curtain of rays stands on it, brightest where it touches the ground"""
    y, x = np.mgrid[0:FH * K, 0:FW * K].astype(np.float32); x = (x + .5) / K - FX; y = FY - (y + .5) / K; R, F = 55, 8.5; q = np.clip(1 - (x / R) ** 2, 0, 1); root = F * np.sqrt(q)
    a, b = noise(61 + i), noise(71 + i); rays = np.clip(a(x / 3.4, y / 90 + 3) * .7 + b(x / 8.5, y / 120 + 1) * .75 - .24, 0, 1) ** 1.1 * 1.35; tall = 24 + 34 * np.clip(b(x / 13, x * 0 + 11), 0, 1) ** 1.3
    side = .34 + 1.0 * (np.abs(x) / R) ** 5                                                                                                                    # at both ends one looks along the curtain: there it is densest
    up = (y - root) / tall; curtain = np.clip(1 - up, 0, 1) ** 1.2 * (up > 0) * rays * side * (np.abs(x) < R) * smooth(0, 7, R - np.abs(x) + 3)
    r = np.hypot(x / R, (y - 1) / F); ring = np.exp(-((r - 1) * 5.2) ** 2) * (.62 + .5 * b(x / 16, 5.)); floor_ = np.exp(-(np.clip(y - 1.5, 0, 99) / 4.6) ** 1.3) * np.exp(-(np.abs(x) / 50) ** 3.2) * (.50 + .75 * a(x / 9, 7.))
    v = np.clip(curtain * .80 + ring * .72 + floor_ * .95, 0, 1.3); g = cv2.GaussianBlur(v, (0, 0), 5 * K); v2 = v + g * .55; al = 1 - (1 - np.clip(v * .95, 0, .98)) * (1 - np.clip(g * .75, 0, .6)); al = al * smooth(-16, -3, y)
    v2, al = down(v2.astype(np.float32)), down(al.astype(np.float32)); e = np.minimum.reduce([np.minimum(np.arange(FW), np.arange(FW)[::-1])[None] * np.ones((FH, 1)), np.arange(FH)[:, None] * np.ones((1, FW))])
    return shades(np.clip(v2, 0, 1), VIOLET), al * smooth(0, 7, e)
# ------------------------------------------------------------------------------------------------ the black aura
BLACK = np.float32((8, 8, 13)); PALE = np.float32((198, 194, 178))
def fan(seed, strips, R=430, W=512, HH=380, root=(26, 190), pale=()):
    """one part of the fan: a few long ribbons out of one point (the root), to the right. strips = (angle, length 0..1, half width, how far it bends, how dark). One pixel = 1 of his"""
    y, x = np.mgrid[0:HH * K, 0:W * K].astype(np.float32); x = (x + .5) / K - root[0]; y = root[1] - (y + .5) / K; r = np.hypot(x, y); a = np.degrees(np.arctan2(y, x)); n, m = noise(seed), noise(seed + 1); c, al = np.zeros(x.shape + (3,), np.float32), np.zeros(x.shape, np.float32)
    def lay(col, k): nonlocal al, c; o = k + al * (1 - k); q = np.where(o > 1e-4, k / np.maximum(o, 1e-4), 0)[..., None]; c[:] = c * (1 - q) + col * q; al = o
    for kind, L in ((1, pale), (0, strips)):
        for j, (ang, long, half, bend, dark) in enumerate(L):
            q = r / (R * long); off = np.radians(a - ang - bend * q ** 1.4) * r; w = half * np.clip(q, 0, 1) ** .72 * np.clip(1 - q, 0, 1) ** .42 * 1.9 * (1 + .20 * np.sin(q * 7 + j * 2 + seed)) + .5; e = off / w; ae = np.abs(e)
            on = 1 - smooth(.86, 1.10, ae); fold = m(e * 2.6 + j * 9, q * 1.1 + j * 3)                                                                              # folds that run along it
            rim = smooth(.42, .92, ae); body = np.clip(.30 + .62 * rim + .85 * (fold - .5), .06, 1)
            ends = smooth(.02, .13, q) * (1 - smooth(.42, 1.0, q + .34 * (n(e * 3.4 + j * 5, q * 1.6) - .5))); k = on * body * ends * dark
            k = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.1 * K); lay(PALE if kind else BLACK, np.clip(k * (.62 if kind else 1.0), 0, .97))
    c, al = down(c), down(al.astype(np.float32)); e = np.minimum.reduce([np.minimum(np.arange(W), np.arange(W)[::-1])[None] * np.ones((HH, 1)), np.minimum(np.arange(HH), np.arange(HH)[::-1])[:, None] * np.ones((1, W))]); return c, al * smooth(0, 10, e), root
FANS = {"silk1": dict(seed=101, strips=((21, .98, 32, -7, .96), (5, .74, 24, 5, .92), (-14, .90, 30, 6, .95), (30, .60, 13, 4, .85)), pale=((12, .66, 10, -3, .8),)),
        "silk2": dict(seed=111, strips=((14, .82, 38, 6, .96), (-6, 1.0, 26, -6, .96), (-23, .68, 21, 5, .88), (27, .56, 12, -5, .85)), pale=((3, .74, 12, -2, .85),)),
        "silk3": dict(seed=121, strips=((8, 1.0, 42, -9, .92), (-16, .84, 25, -4, .96), (25, .62, 19, 6, .92)), pale=((-5, .6, 8, 4, .7),))}
def creep(seed):
    """black ink that creeps over the floor to the right: a low bank of soft smoke with a few thin dry strokes of a brush in it"""
    W, HH, X0, Y0 = 420, 170, 20, 150; y, x = np.mgrid[0:HH * K, 0:W * K].astype(np.float32); x = (x + .5) / K - X0; y = Y0 - (y + .5) / K; r = np.random.default_rng(seed); n, m, o = noise(seed), noise(seed + 1), noise(seed + 2)
    wx, wy = x + 26 * (o(y / 30, x / 34) - .5), y + 20 * (o(y / 26 + 9, x / 30 + 5) - .5)                                                                       # the smoke is stirred
    top = 34 + 104 * np.clip(n(wx / 58, x * 0 + 2) - .12, 0, 1); along = smooth(-14, 44, x) * (1 - smooth(170, 380, x)); body = np.clip((top - wy) / 46 + .30, 0, 1)
    f = m(wy / 26, wx / 34) * .62 + n(wy / 11, wx / 15) * .26 + o(wy / 5, wx / 7) * .12; cloud = smooth(.22, .76, f + .36 * body - .10) * body * along * smooth(-16, 3, y)
    ink = np.zeros(x.shape, np.float32)
    def stroke(pts, ws):
        for (ax, ay), (bx, by), w0, w1 in zip(pts[:-1], pts[1:], ws[:-1], ws[1:]):
            for t in np.linspace(0, 1, 6)[:-1]: cv2.circle(ink, (int(((ax + (bx - ax) * t) + X0) * K * 16), int((Y0 - (ay + (by - ay) * t)) * K * 16)), int(max(.35, w0 + (w1 - w0) * t) * K * 16), 1, -1, cv2.LINE_AA, 4)
    def twig(X, Y, a, long, w, deep=0):
        """one stroke: it wanders, gets thinner, and now and then a side stroke leaves it"""
        z = max(5, int(long / 6)); P, V = [(X, Y)], [w * .25]
        for k in range(z):
            a += r.normal(0, .23) + .05 * math.sin(k * 1.3); P.append((P[-1][0] + 6 * math.cos(a), P[-1][1] + 6 * math.sin(a))); q = (k + 1) / z; V.append(w * math.sin(math.pi * (.12 + .86 * q)) ** .8 * r.uniform(.45, 1.15))
            if deep < 1 and k > 1 and r.random() < .10: twig(*P[-1], a + r.choice((-1, 1)) * r.uniform(.5, 1.0), long * r.uniform(.28, .5), w * .62, deep + 1)
        stroke(P, V)
    for j in range(4): twig(40 + j * 62 + r.uniform(-16, 16), r.uniform(4, 34), math.radians(r.choice((r.uniform(-14, 16), r.uniform(6, 30)))), r.uniform(40, 96), r.uniform(1.4, 3.4))
    ink = ink * (1 - .8 * smooth(200, 370, x)); ink = cv2.GaussianBlur(ink, (0, 0), 1.5 * K) * .62 + cv2.GaussianBlur(ink, (0, 0), 6 * K) * .45
    al = 1 - (1 - np.clip(cloud * .90, 0, .90)) * (1 - np.clip(ink, 0, .92)); al = down(al.astype(np.float32)); e = np.minimum.reduce([np.minimum(np.arange(W), np.arange(W)[::-1])[None] * np.ones((HH, 1)), np.arange(HH)[:, None] * np.ones((1, W))]); return np.ones((HH, W, 3), np.float32) * BLACK, al * smooth(0, 9, e), (X0, Y0)
def thorns(seed=7):
    """small black needles that fly off, all of them away from the middle"""
    W = 420; y, x = np.mgrid[0:W * K, 0:W * K].astype(np.float32); x = (x + .5) / K - W / 2; y = W / 2 - (y + .5) / K; r = np.random.default_rng(seed); k = np.zeros(x.shape, np.float32)
    for j in range(15):
        a = math.radians(-14 + 208 * (j + r.uniform(.2, .8)) / 15); d = r.uniform(96, 196); l, w = r.uniform(12, 30), r.uniform(1.4, 2.9); a2 = a + r.uniform(-.25, .25); c, s = math.cos(a2), math.sin(a2); u = ((x - d * math.cos(a)) * c + (y - d * math.sin(a)) * s) / l; v = np.abs(-(x - d * math.cos(a)) * s + (y - d * math.sin(a)) * c) / w; k = np.maximum(k, np.clip(np.clip(1 - np.abs(u), 0, 1) ** .8 * 1.3 - v * (np.abs(u) < 1) - 9 * (np.abs(u) >= 1), 0, .5) * 2)
    return np.ones((W, W, 3), np.float32) * BLACK, down(k.astype(np.float32)) * .95, (W / 2, W / 2)
def rays(seed=3):
    """pale golden rays that shine out between the ribbons"""
    W = 440; y, x = np.mgrid[0:W * K, 0:W * K].astype(np.float32); x = (x + .5) / K - W / 2; y = W / 2 - (y + .5) / K; r = np.hypot(x, y); a = np.arctan2(y, x) / (2 * math.pi); n, m = noise(seed, 96), noise(seed + 1, 24)
    v = np.clip(n(a * 96, r / 300) * 1.0 + m(a * 24, r / 300) * .5 - .80, 0, 1) * 2.4; reach = 60 + 170 * m(a * 24, r * 0 + 9); v = v * np.clip(1 - r / reach, 0, 1) ** .9 * smooth(8, 34, r); core = np.exp(-(r / 46) ** 2) * .42
    v = cv2.GaussianBlur(np.clip(v, 0, 1), (0, 0), .8 * K); al = down((1 - (1 - v * .85) * (1 - core)).astype(np.float32)); return shades(np.clip(al * 1.1, 0, 1), [(0, (222, 178, 92)), (.4, (250, 222, 140)), (1, (255, 250, 220))]), al, (W / 2, W / 2)
def crop(c, al, at, seed):
    """only what is drawn, and where its own point is then"""
    a = al > .012; ys, xs = np.nonzero(a); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; im = picture(c[y0:y1, x0:x1], al[y0:y1, x0:x1], seed, 160); return im, (round(float(at[0] - x0), 1), round(float(at[1] - y0), 1))
# ------------------------------------------------------------------------------------------------ the dark world round his light
DW = 256
def dusk():
    """in his golden form the world is dark: thinnest where his own light falls, nearly closed far away. Its middle is the ground under his feet"""
    y, x = np.mgrid[0:DW, 0:DW].astype(np.float32) + .5 - DW / 2; r = np.hypot(x / 1.25, y) / (DW / 2)
    return np.zeros(x.shape + (3,), np.float32), .44 + .56 * smooth(.06, .42, r)
def others(save):
    c, a = dusk(); save("dusk", picture(c, a, 11, 255), at=(DW // 2, DW // 2))
    c, a = foot(0); im, at = crop(c, a, (FX, FY), 50); save("feet", im, at=at)                                                                                  # (the script turns it over and makes it higher and lower, so it flickers)
    for n, q in FANS.items(): c, a, at = fan(**q); im, at = crop(c, a, at, q["seed"]); save(n, im, at=at)
    # the ink on the ground: one bank to the right, another one to the left, in one picture. It is soft, so it is stored smaller than he is (fine = so many of its pixels are one of his)
    L = [creep(z) for z in (131, 141)]; (X0, Y0), (HH, W) = L[0][2], L[0][1].shape; al = np.zeros((HH, 2 * (W - X0)), np.float32); al[:, W - X0:] = L[0][1][:, X0:]; al[:, W - 2 * X0:W - X0] = np.maximum(al[:, W - 2 * X0:W - X0], L[0][1][:, :X0]); al[:, :W - X0] = 1 - (1 - al[:, :W - X0]) * (1 - L[1][1][:, X0:][:, ::-1]); al[:, W - X0:W] = 1 - (1 - al[:, W - X0:W]) * (1 - L[1][1][:, :X0][:, ::-1])
    k = 500 / al.shape[1]; al = cv2.resize(al, (500, int(round(HH * k))), interpolation=cv2.INTER_AREA); c = np.ones(al.shape + (3,), np.float32) * BLACK; im, at = crop(c, al, (250, Y0 * k), 131); save("creep", im, at=at, fine=round(k, 4))
    c, a, at = thorns(); save("thorn", picture(c, a, 9)); c, a, at = rays(); save("rays", picture(c, a, 10))
if __name__ == "__main__":
    import sys
    out = sys.argv[1]; os.makedirs(out, exist_ok=True); META = {}
    def keep(n, im, **m): im.save(os.path.join(out, n + ".png")); print(n, im.size, m)
    others(keep)
    if len(sys.argv) < 3: golden_pictures(keep)
