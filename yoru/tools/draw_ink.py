"""Draws the cuts of SLASH: ink dragged behind a razor-thin edge of light. Both are my own drawing. inkA = a hook: torn, broad and black where the cut begins,
nothing but the bright edge where the blade ends; inkB = a wide bow, thickest in its middle, only a narrow band of ink and then single hairs.
The picture: the middle of the curve is at AT, the bulge looks to the right, the cut begins at the top.   usage: draw_ink.py <textures folder>"""
import json, os, sys
import numpy as np
from PIL import Image
TEX = sys.argv[1]; K = 3; SIZE = {}
lerp = lambda a, b, k: a + (b - a) * k
def step(x, a, b): k = np.clip((x - a) / (b - a), 0, 1); return k * k * (3 - 2 * k)
def blur(a, s):
    r = int(3 * s) + 1; k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum(); h, w = a.shape
    p = np.pad(a, ((r, r), (0, 0))); a = sum(k[j] * p[j:j + h] for j in range(2 * r + 1)); p = np.pad(a, ((0, 0), (r, r))); return sum(k[j] * p[:, j:j + w] for j in range(2 * r + 1))
class Hairs:
    """noise that is long along the curve and fine across it: how strong the brush was in every hair, 0..1"""
    def __init__(s, seed, fine, long, rows=700, cols=96):
        n = np.random.default_rng(seed).random((rows, cols)); r = max(1, int(fine * 3)); k = np.exp(-.5 * (np.arange(-r, r + 1) / fine) ** 2); n = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, 'wrap'), k, 'valid'), 0, n)
        r = max(1, int(long * 3)); k = np.exp(-.5 * (np.arange(-r, r + 1) / long) ** 2); n = np.apply_along_axis(lambda v: np.convolve(np.pad(v, r, 'edge'), k, 'valid'), 1, n)
        o = np.argsort(np.argsort(n.ravel())); s.n = (o / o.size).reshape(n.shape)                     # (evenly spread from 0 to 1)
    def __call__(s, d, q):
        """d: pixels across; q: 0..1 along"""
        R, C = s.n.shape; a = np.mod(d, R - 1); b = np.clip(q, 0, 1) * (C - 1.001); i, j = a.astype(int), b.astype(int); f, g = a - i, b - j
        return lerp(lerp(s.n[i, j], s.n[i + 1, j], f), lerp(s.n[i, j + 1], s.n[i + 1, j + 1], f), g)
WHITE, CYAN, BLUE, DEEP, NAVY, BLACK = [np.array(c, float) for c in ((255, 255, 255), (112, 240, 255), (34, 132, 255), (24, 58, 196), (22, 36, 100), (12, 16, 46))]
STREAK = np.array((44, 104, 204), float)                           # (single blue hairs in the ink, as in the user's videos)
def ink(name, w, h, at, curve, t0, t1, edge, depth, begin, tongues, seed, tones=(1, 1), bits=26, loose=()):
    """curve(q): how far the edge is from AT; edge(q): how thick the light is; depth(q): how deep the ink goes; begin: how unevenly its hairs begin;
    tongues: how far round, and how deep, its beginning is torn into tongues;
    loose: thin hairs further inside { depth, from q, to q, thick }"""
    y, x = np.mgrid[0:h * K, 0:w * K]; x = (x + .5) / K - at[0]; y = at[1] - (y + .5) / K; r = np.hypot(x, y); th = np.degrees(np.arctan2(y, x)); q = (th - t0) / (t1 - t0)
    fine, wide, low = Hairs(seed, .9, 7), Hairs(seed + 1, 3.2, 14), Hairs(seed + 2, 9, 20)
    d = curve(np.clip(q, -.1, 1.1)) - r                                                               # (depth: 0 at the edge, more = further inside)
    wob = 1.1 * np.sin(q * 23 + seed) + .7 * np.sin(q * 57 + 2 * seed); ok = (q > 0) & (q < 1)
    # ---- the ink: solid behind the edge, further inside only the strong hairs are left; every hair begins somewhere else
    D = np.maximum(depth(np.clip(q, 0, 1)), .01); u = d / D; N = .42 * fine(d * 1.0 + 60, q) + .33 * wide(d + 200, q) + .25 * low(d + 90, q)
    # (its beginning is torn into a few long pointed tongues, each of another length, with hairs between them)
    rt = np.random.default_rng(seed + 5); cuts = np.concatenate([[-4], np.cumsum(rt.uniform(.6, 1.5, 9))]); cuts = cuts / cuts[-1] * tongues[1]; start = np.full_like(d, 9.)
    for a, b in zip(cuts[:-1], cuts[1:]):
        m = lerp(a, b, rt.uniform(.35, .65)); tip = rt.uniform(0, .45); k = np.where(d < m, (m - d) / (m - a), (d - m) / (b - m)); start = np.where((d >= a) & (d < b), tongues[0] * (tip + (1 - tip) * np.clip(k, 0, 1) ** .75), start)
    start = np.where(d >= tongues[1], tongues[0], start) * np.clip(d / 18, .15, 1) + begin * (wide(d + 40, q * 0) * .6 + fine(d + 140, q * 0) * .4) * np.clip(d / 30, 0, 1)
    body = step(1.02 - u + 1.0 * (N - .50) * np.clip(u * 1.3 - .15, 0, 1), .0, .13) * step(q - start, 0, .030) * ok * (d > -.6)
    gap = 1 - step(u, .55, 1.0) * step(fine(d * 1.6 + 500, q), .56, .66) * .85                         # (hairs of air between them)
    body = body * gap
    for dd, a, b, t in loose: k = np.clip((q - a) / (b - a), 0, 1); body = np.maximum(body, np.clip(t * np.sin(np.pi * k) ** .7 - np.abs(d - dd - 10 * np.sin(q * 5 + dd)) + .5, 0, 1) * ((q > a) & (q < b)))
    # ---- the light: a white-hot line, cyan round it, blue where it touches the ink
    E = edge(np.clip(q, 0, 1)); rough = 1 + .30 * (wide(q * 420 + 10, q * 0 + .3) - .5) + .22 * (fine(q * 640 + 90, q * 0 + .6) - .5); E0, E = E, E * rough
    c = np.abs(d - E * .42 + wob * .5); core = np.clip(E * .5 - c + .5, 0, 1) * ok; halo = np.exp(-np.clip(np.where(d < 0, -d / (E0 * .75 + 1.6), (d - E0) / (E0 * .95 + 2.2)), 0, 9) ** 1.2) * step(q, 0, .09) * step(1 - q, 0, .09) * np.clip(E0 / 3, 0, 1)
    rng = np.random.default_rng(seed + 9); fl = np.zeros_like(core)                                    # splinters of light that fly off the edge
    for i in range(bits):
        a = rng.uniform(.10, .96); t = np.radians(lerp(t0, t1, a)); R = curve(np.array([a]))[0] + rng.uniform(-3, 15) - (rng.random() < .25) * rng.uniform(16, 60); L, B = rng.uniform(4, 15), rng.uniform(.8, 2.3); g = t + np.pi / 2 + rng.normal(0, .35)
        X, Y = x - R * np.cos(t), y - R * np.sin(t); U, V = X * np.cos(g) + Y * np.sin(g), -X * np.sin(g) + Y * np.cos(g); fl = np.maximum(fl, np.clip(B * (1 - np.abs(U) / L) - np.abs(V) + .5, 0, 1) * (np.abs(U) < L))
    small = lambda v: v.reshape(h, K, w, K).mean((1, 3)); body, core, halo, fl, dd, NN, qq = [small(v) for v in (body, core, halo, fl, np.clip(d, -40, 400), N, np.clip(q, 0, 1))]
    # ---- the colours of the ink: deep blue right behind the light, then navy, then black; a few hairs shine blue
    k = np.clip(dd / 22, 0, 1)[..., None]; k2 = np.clip((dd - 16) / 64, 0, 1)[..., None]; C = lerp(DEEP * tones[0], NAVY, k); C = lerp(C, BLACK, k2 * .85)
    lit = (step(NN, .60, .80) * np.clip(1.15 - dd / 110, 0, 1) * tones[1])[..., None]; C = lerp(C, STREAK, lit * .85); A = (body * .97)[..., None]
    glow = np.clip(halo + blur(np.clip(core, 0, 1), 6) * .50, 0, 1)[..., None]; g_ = np.clip(glow * 1.15, 0, .92); G = lerp(DEEP, CYAN, np.clip((glow - .25) / .7, 0, 1)); G = np.where(glow < .5, lerp(DEEP, BLUE, np.clip(glow / .5, 0, 1)), lerp(BLUE, CYAN, np.clip((glow - .5) / .45, 0, 1)))
    def over(C, A, C2, A2): O = A2 + A * (1 - A2); return (C2 * A2 + C * A * (1 - A2)) / np.maximum(O, .003), O
    C, A = over(C, A, G, g_); L = np.clip(core * 1.15, 0, 1)[..., None]; C, A = over(C, A, lerp(CYAN, WHITE, np.clip(core[..., None] * 1.6 - .5, 0, 1)), L)
    f = np.clip(fl, 0, 1)[..., None]; C, A = over(C, A, CYAN, f)
    e = 8; yy, xx = np.mgrid[0:h, 0:w]; m = np.clip(np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) / e, 0, 1); A = A * m[..., None]
    o = np.concatenate([C, A * 255], 2); o[A[..., 0] < .012] = 0; SIZE[name] = (w, h, at[0], at[1], float(curve(np.array([.5]))[0]))
    Image.fromarray(np.clip(np.round(o), 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(TEX, name + '.png')); print(name, w, 'x', h, os.path.getsize(os.path.join(TEX, name + '.png')) // 1024, 'KB')
bump = lambda q, m, a=1.0, b=1.0: np.where(q < m, np.clip(q / m, 0, 1) ** a, np.clip((1 - q) / (1 - m), 0, 1) ** b)      # (0 at both ends, 1 at m)
# THE HOOK: from the torn, black beginning at the top round the right side to a long thin point below
ink('inkA', 392, 512, (140, 258), lambda q: 226 + 22 * np.clip((q - .60) / .40, 0, 1) ** 2, 116, -100, lambda q: .5 + 7.6 * bump(q, .55, .8, 1.0),
    lambda q: 150 * np.clip(1 - q / .90, 0, 1) ** 1.05, .05, (.24, 150), 21, tones=(1, .9), loose=((158, .10, .34, 2.4), (170, .16, .30, 1.6), (128, .32, .56, 1.8)))
# THE BOW: light with a narrow dark band behind it and then many single hairs, thickest in its middle. Dark violet it is also what is left of the hook when that falls apart
rh = np.random.default_rng(77); HAIRS = []
for i in range(30):
    d = 30 + 118 * (i / 29) ** 1.15 + rh.uniform(-3, 3); m = .40 + rh.normal(0, .10); L = rh.uniform(.18, .62) * (1 - .45 * d / 150); HAIRS.append((d, max(.02, m - L * .5), min(.97, m + L * .6), rh.uniform(1.0, 5.2) * (1.15 - .55 * d / 150)))
ink('inkB', 372, 512, (118, 256), lambda q: 236 - 0 * q, 101, -101, lambda q: .5 + 6.4 * bump(q, .47, .75, .85),
    lambda q: 46 * bump(q, .42, .55, .9), .10, (.08, 46), 47, tones=(1.2, 1.2), loose=HAIRS)
json.dump(SIZE, open(os.path.join(TEX, 'ink.json'), 'w'))          # (width, height, the middle of the curve, how far the light is from it)
