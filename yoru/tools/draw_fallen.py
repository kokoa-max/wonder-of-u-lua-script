"""Draws the blood that is all over him as he lies on the ground at the end, and the pool under him: textures/gored.png and gored.json.
fallen_pose.json = how he lies (every piece: picture, place in metres from the point on the floor where he stood, angle, size). The blood on him stays inside his outline.
usage: draw_fallen.py <textures folder>"""
import json, math, os, sys
import numpy as np
from PIL import Image
TEX = sys.argv[1]; HERE = os.path.dirname(os.path.abspath(__file__))
EYE = (167.5, 7.0)                                           # where his eye is, in his pixels
PXM, TEXEL = .0084, 1 / 51.1                                 # one of his picture pixels in metres; one pixel of a texture in metres (size 1)
X0, W, TOP, LOW = -14, 256, 46, 18                           # the part that is drawn, in his pixels: from X0, W wide, from TOP above the ground to LOW below it
H = TOP + LOW
rng = np.random.default_rng(41)
# ---- his outline
def outline(L, skip=()):
    m = np.zeros((H, W), bool); yy, xx = np.mgrid[0:H, 0:W]; px, py = (X0 + xx + .5) * PXM, (TOP - yy - .5) * PXM
    for n, x, y, a, sx, sy in L:
        if n.startswith(skip): continue
        t = np.array(Image.open(os.path.join(TEX, n + '.png')).convert('RGBA'))[..., 3]; h, w = t.shape; c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        dx, dy = (px - x) / TEXEL, (py - y) / TEXEL; u, v = (dx * c + dy * s) / sx + w / 2, h / 2 - (-dx * s + dy * c) / sy
        i, j = np.floor(u).astype(int), np.floor(v).astype(int); ok = (i >= 0) & (i < w) & (j >= 0) & (j < h); q = np.zeros_like(m); q[ok] = t[j[ok], i[ok]] > 110; m |= q
    return m
HIM = np.logical_and.reduce([outline(L, ('sword', 'scabbard')) for L in json.load(open(os.path.join(HERE, 'fallen_pose.json')))])     # (several falls: only where he is in all of them)
GROUND = TOP                       # (row GROUND is the first one under the edge of the ground)
# ---- a field of soft noise, 0..1
def noise(cell, seed):
    g = np.random.default_rng(seed).random((H // cell + 3, W // cell + 3)); y, x = np.mgrid[0:H, 0:W] / cell; i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u
N = noise(9, 1) * .5 + noise(4, 2) * .3 + noise(2, 3) * .2
wet = np.zeros((H, W), np.float32)                                      # how much blood: 0 = none, 1 = thick
def dot(x, y, v):
    i, j = int(math.floor(y)), int(math.floor(x))
    if 0 <= i < H and 0 <= j < W: wet[i, j] = max(wet[i, j], v)
def col(x): return x - X0
def row(y): return TOP - y - .5
def splat(x, y, rx, ry, way, seed, n=5):
    """a stain: a torn patch that has soaked into the cloth, and on one side of it the streaks of the blood that hit him there (way: degrees, 0 = ahead, 90 = up)"""
    cx, cy = col(x), row(y); g = np.random.default_rng(seed); i, j = np.mgrid[0:H, 0:W]
    f = 1 - np.hypot((j + .5 - cx) / rx, (i + .5 - cy) / ry) + (noise(6, seed) - .5) * 1.5 + (noise(3, seed + 50) - .5) * .9
    near = np.hypot((j + .5 - cx) / rx, (i + .5 - cy) / ry) < 1.9
    v = np.where(near & (f > .34), 1.0, np.where(near & (f > .12), .80, np.where(near & (f > 0), .46, 0))); np.maximum(wet, v, out=wet)
    for _ in range(n):
        a = math.radians(way + g.uniform(-34, 34)); d0, L = g.uniform(.5, 1.1) * (rx + ry) * .5, g.uniform(4, 11); w = 2 if g.random() < .3 else 1
        for q in range(int(L)):
            v = .92 if q < L * .6 else .6
            for k in range(w): dot(cx + math.cos(a) * (d0 + q), cy - math.sin(a) * (d0 + q) + k, v)
        if g.random() < .6: d = d0 + L + g.uniform(2, 5); dot(cx + math.cos(a) * d, cy - math.sin(a) * d, .7)
    for _ in range(n + 2): a, d = g.random() * 6.28, g.uniform(1.0, 1.9); dot(cx + math.cos(a) * d * rx, cy - math.sin(a) * d * ry, g.choice([.46, .7, .9]))
def run(x, y, long, wide=1):
    """it runs down from there"""
    cx, cy = col(x), row(y)
    for q in range(int(long)):
        for k in range(wide): dot(cx + k, cy + q, .86 if q < long - 2 else 1)
    if long > 5: dot(cx - 1, cy + long - 1, .6); dot(cx + wide, cy + long - 1, .6); dot(cx, cy + long, .86)
# ---- stains all over him: x = ahead, y = height (his pixels), how wide, how high, which way it splashed
for k, (x, y, rx, ry, way, n) in enumerate(((-6, 9, 6, 4, 150, 3), (13, 21, 7, 5, 120, 4), (37, 24, 10, 6, 60, 5), (60, 15, 8, 6, 100, 4), (79, 29, 12, 6, 130, 6), (101, 18, 8, 7, 80, 4), (121, 27, 10, 7, 110, 6), (143, 22, 8, 7, 60, 5), (158, 30, 6, 4, 90, 4), (179, 22, 6, 5, 40, 4), (201, 9, 6, 4, 20, 4))): splat(x, y, rx, ry, way, 100 + k * 7, n)
for x, y, n in ((12, 18, 9), (34, 20, 13), (41, 18, 7), (62, 11, 7), (74, 26, 16), (84, 25, 9), (99, 14, 9), (117, 23, 15), (125, 20, 8), (141, 17, 12), (180, 18, 9), (201, 7, 6)): run(x, y, n, 1 + (n > 14))
# soaked: from his mouth and his chest it creeps up into his clothes, lower and lower to both sides
yy, xx = np.mgrid[0:H, 0:W]; X, Y = X0 + xx + .5, TOP - yy - .5
top = 8.4 * np.exp(-((X - 170) / 27) ** 2) + 6.5 * np.exp(-((X - 112) / 34) ** 2) + 3.5 * np.exp(-((X - 52) / 34) ** 2) + (N - .5) * 12
wet = np.where((Y > 0) & (Y < top), np.maximum(wet, np.where(Y < top - 3, 1.0, np.where(Y < top - 1.4, .80, .46))), wet)
wet = np.where(np.hypot(X - EYE[0], (Y - EYE[1]) * 1.25) < 3.6, 0, wet)      # (his red eye stays free)
wet = np.where(HIM & (Y > 0), wet, 0)                                    # (only on him)
# ---- the pool: thin where it ends, thickest under his head; a few drops run on down
G = np.zeros((H, W), np.float32)
deep = 5.4 * np.exp(-((X - 174) / 40) ** 2) + 3.4 * np.exp(-((X - 104) / 46) ** 2) + 1.6 * np.exp(-((X - 215) / 22) ** 2) - .9 + (noise(15, 7) - .5) * 3.0
over = np.where((X > 60) & (X < 236), 1.6 * np.exp(-((X - 176) / 40) ** 4), 0)
G = np.where((Y <= 0) & (-Y < deep), np.where(-Y > deep - 1.4, .66, 1.0), G); G = np.where((Y > 0) & (Y < over) & ~HIM, 1.0, G)
for x, n in ((117, 4), (152, 7), (187, 10)):
    d0 = float(deep[-1, int(col(x))])
    for q in range(int(max(0, d0)) + n):
        for k in range(2 if q < d0 + n * .45 else 1): i, j = GROUND + q, int(col(x)) + k; G[i, j] = 1.0 if i < H else 0
# ---- the colours: dark and see-through at the edge, bright where it is thick; the light lies on what is wet
PAL = np.array([(92, 2, 10, 0), (100, 3, 12, 96), (116, 4, 14, 150), (134, 6, 16, 192), (150, 8, 18, 222)], np.float32)
def paint(v):
    t = np.clip(v, 0, 1) * 4; i = np.minimum(t.astype(int), 3); f = (t - i)[..., None]; return PAL[i] * (1 - f) + PAL[i + 1] * f
o = paint(wet)
shade = (N - .5)[..., None] * np.array([110, 10, 14, 0], np.float32) * (wet > .9)[..., None]; o += shade
shine = (wet > .9) & (noise(3, 11) > .74) & (np.roll(wet, 1, 0) < .9); o[shine] = (214, 44, 44, 240)
pool = paint(G); pool[..., :3] = pool[..., :3] * .66; pool[..., 3] = np.where(G > .05, np.maximum(pool[..., 3], 205), 0); m = G > .05; pool[(np.abs(Y + .5) < .6) & m] = (142, 10, 18, 250); pool[(np.abs(Y + 1.5) < .6) & m & (noise(6, 5) > .62)] = (206, 46, 46, 250); o[m] = pool[m]
o = np.clip(o, 0, 255).astype(np.uint8); im = Image.fromarray(o, 'RGBA').resize((W * 2, H * 2), Image.NEAREST); im.save(os.path.join(TEX, 'gored.png'))
json.dump(dict(w=W * 2, h=H * 2, at=[-X0 * 2, TOP * 2], px=.5), open(os.path.join(TEX, 'gored.json'), 'w')); print('gored', im.size, 'covers', round(float((wet > .05).sum() / HIM.sum()), 2), 'of him')
