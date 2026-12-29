"""Draws the effect pictures of Outis: the light of his weapons (light.py), ink ribbons, flakes, the ink disc, feathers, golden flames, his mark.
All in his own pixel size (1 picture pixel = 1 of his pixels) with hard edges. usage: python draw_fx.py <folder for the pictures> [names ...]"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image
import weapons, shine, light
from weapons import Shape, SS, curve
OUT = sys.argv[1] if __name__ == "__main__" else ""; ONLY = sys.argv[2:] if __name__ == "__main__" else []
LIGHT = [(9, 9, 15), (24, 27, 44), (47, 57, 82), (100, 127, 190), (161, 187, 230), (211, 238, 255), (255, 255, 255)]            # ink ... rim ... white
GOLD = [(150, 78, 16), (222, 138, 28), (250, 188, 48), (255, 222, 92), (255, 243, 168), (255, 254, 236)]
META = {}
def save(name, a, **meta):
    im = Image.fromarray(a, "RGBA") if isinstance(a, np.ndarray) else a; assert im.width <= 512 and im.height <= 512, (name, im.size); META[name] = dict(w=im.width, h=im.height, **meta)
    if OUT: im.save(os.path.join(OUT, name + ".png"))
    return im
def colour(t, tones):
    """t = number of the tone for every pixel, -1 = nothing"""
    o = np.zeros(t.shape + (4,), np.uint8); on = t >= 0; o[on, :3] = np.array(tones, np.uint8)[t[on]]; o[on, 3] = 255; return o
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
# ------------------------------------------------------------------------------------------------ ink
def ink(s, name, seed, **meta): a = shine.wet(s.body, None, s.lines, s.o, seed=seed); im = Image.fromarray(a, "RGBA"); b = im.getbbox(); return save(name, im.crop((b[0] - 1, b[1] - 1, b[2] + 1, b[3] + 1)), **meta)
def ribbon():
    s = Shape(-120, -60, 120, 60); s.line([(-112, 18), (-74, -14), (-30, -22), (10, 6), (50, 26), (86, 8), (110, -22)], [.6, 6, 12, 9, 13, 6, .6]); s.line([(-40, -20), (-8, -38), (28, -36), (52, -46)], [6, 7, 4, .5]); s.line([(44, 25), (70, 36), (92, 34)], [7, 4, .5]); s.dot(-10, -48, 2.6); s.dot(98, 42, 2.2); s.dot(-88, 24, 2.2); s.dot(66, -14, 3); ink(s, "rib1", 71)
POCKET = (0, -50)      # the top of his breast pocket, from his hip (as he stands)
def pain():
    """he is hurt and lets the liquid go: it runs out of the handle in his breast pocket, ahead of him, back behind his chest, down behind him and past his legs to the ground. It lies behind him,
    so his body covers the middle of it. Its place: the floor under his hips"""
    import hold, poses, rig
    p = hold.make(poses.PAIN); p.pop("aim"); o = rig.solve({k: v for k, v in p.items() if k in rig.ZERO}); c, a = o["chest"]; x0, y0 = rig.add(c, rig.rot((POCKET[0], POCKET[1] - (rig.J["chest"][1] - rig.J["hip"][1])), a)); floor = rig.S["ground"] - rig.J["hip"][1]
    s = Shape(-150, -100, 150, 140); r = np.random.default_rng(5)
    way = [(x0, y0), (x0 + 18, y0 + 6), (x0 + 38, y0 - 1), (x0 + 58, y0 + 9), (x0 + 80, y0 + 2), (x0 + 96, y0 + 16), (x0 + 90, y0 + 34), (x0 + 68, y0 + 38), (x0 + 46, y0 + 26), (x0 + 22, y0 + 22), (-14, -34), (-34, -40), (-50, -26), (-76, -32), (-94, -14), (-114, -2), (-106, 18), (-80, 18), (-66, 40), (-44, 44), (-26, 64), (0, 68), (28, 74), (50, 82), (64, 100), (90, 106)]
    C = curve(way, 16); n = len(C); q = np.linspace(0, 1, n); D = np.gradient(np.array(C), axis=0); D /= np.maximum(np.hypot(D[:, 0], D[:, 1])[:, None], 1e-6); N = np.stack([-D[:, 1], D[:, 0]], 1); near = np.clip(q * 12, 0, 1) * np.clip((1 - q) * 14, .2, 1)
    A = np.array(C) + N * ((3.6 * np.sin(q * 74) + 1.6 * np.sin(q * 131 + 1)) * near)[:, None]; B = np.array(C) + N * ((5.6 * np.sin(q * 74 + 2.5) + 2.2 * np.sin(q * 47)) * near)[:, None]                 # two streams that wind round each other: where they part there is a hole
    W = (4.2 + 6.4 * np.clip(np.sin(q * 37 + .6), 0, 1) ** 2 + 3.4 * np.clip(np.sin(q * 21 + 2), 0, 1) ** 2) * near + .5; V = (2.2 + 3.2 * np.clip(np.sin(q * 53 + 1.5), 0, 1) ** 2) * near + .3
    s.line([tuple(v) for v in A], list(W), n=3); s.line([tuple(v) for v in B], list(V), n=3)
    for k, ln, turn, w_ in ((.17, 13, 70, 6), (.29, 15, -78, 7), (.46, 14, 76, 6.5), (.56, 16, -70, 7), (.66, 14, 74, 6.5), (.77, 12, -76, 5.5), (.90, 13, 72, 5)):      # curls that roll away from it
        i = int(k * (n - 1)); a = math.atan2(D[i][1], D[i][0]) + math.radians(turn * .35); Q = [tuple(A[i])]
        for m in range(1, 6): a += math.radians(turn * .62); Q.append((Q[-1][0] + math.cos(a) * ln / 3.1, Q[-1][1] + math.sin(a) * ln / 3.1))
        s.line(Q, [w_, w_ * .9, w_ * .75, w_ * .62, w_ * .5, 1.2])
    for k, off, rad in ((.30, 11, 2.2), (.40, -12, 1.7), (.57, -13, 2.6), (.67, 12, 2.0), (.80, -11, 1.8), (.90, 11, 2.4)): i = int(k * (n - 1)); s.dot(A[i][0] - D[i][1] * off, A[i][1] + D[i][0] * off, rad)
    for x, y, rad in ((101, 112, 3.0), (82, 116, 2.0), (-16, 106, 2.8), (-32, 114, 1.8), (110, 98, 1.7)): s.dot(x, y, rad, sy=.8)
    a = shine.wet(s.body, None, s.lines, s.o, seed=37); im = Image.fromarray(a, "RGBA"); b = im.getbbox(); b = (b[0] - 1, b[1] - 1, b[2] + 1, b[3] + 1); save("pain", im.crop(b), at=(-s.o[0] - b[0], floor - s.o[1] - b[1])); return (x0, y0, floor)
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
ALL = dict({n: (lambda f=f: f(save)) for n, f in light.ALL.items()}, ribbon=ribbon, flakes=flakes, disc=disc, feather=feather, flames=flames, mark=mark, pain=pain)
if __name__ == "__main__":
    for n, f in ALL.items():
        if not ONLY or n in ONLY: f()
    for n, m in META.items(): print(n, m)
