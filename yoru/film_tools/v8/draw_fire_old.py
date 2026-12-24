"""THE GOLDEN FIRE of Yoru's second phase, every picture my own drawing. It is made of threads of light, the way fire like this lives:
a flame shoots up as a plate of soft gold with a few wisps (fire0: its first moments); then dark cells open in it and squeeze the light into thin bright threads and one broad column
(fire1..4: four different flames); at last it breaks, turns brown and goes out, while the next one already stands inside it. side1, side2: the threads that run down both sides
of his body to the ground, with the light close to him. The script lets them live: see K.fireStep.
All numbers in pixels of the user's pictures; x: + = forwards, y: up. A flame's zero point is right behind his head (FOOT pixels above its picture's lower edge), that of a
side picture is the ground under his hips. One pixel of the pictures = PX of the user's.
  a strand: p = [(x, y, half its thickness, its light), ...], i = on which side of it the light lies softly (0: both) ; v = veils: (strand, side, how far, light, from y, to y)
usage: draw_fire.py <textures folder>"""
import math, os, random, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
PX, FOOT = 0.6, 50
class Noise:
    def __init__(s, seed, w, h, step):
        g = np.random.RandomState(seed); s.st = step; s.g = g.uniform(-1, 1, (int(h / step) + 4, int(w / step) + 4))
    def at(s, x, y):
        x, y = x / s.st, y / s.st; i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        H, W = s.g.shape; f = lambda a, b: s.g[b % H, a % W]
        return (f(i, j) * (1 - u) + f(i + 1, j) * u) * (1 - v) + (f(i, j + 1) * (1 - u) + f(i + 1, j + 1) * u) * v
def blur(a, s):
    n = int(math.ceil(3 * s)); k = np.exp(-0.5 * (np.arange(-n, n + 1) / s) ** 2); k /= k.sum(); p = np.pad(a, ((n, n), (n, n))); o = np.zeros((a.shape[0], p.shape[1])); r = np.zeros_like(a)
    for i, w in enumerate(k): o += w * p[i:i + a.shape[0]]
    for i, w in enumerate(k): r += w * o[:, i:i + a.shape[1]]
    return r
COL = [(0.0, (255, 200, 72)), (0.14, (255, 208, 82)), (0.36, (255, 222, 102)), (0.62, (255, 235, 132)), (0.84, (255, 246, 176)), (1.0, (255, 253, 222))]      # pale gold (the user: "make the aura less orange")
def colour(I, heat):
    out = np.zeros(I.shape + (4,)); xs = [c[0] for c in COL]
    for k in range(3): out[..., k] = np.interp(heat, xs, [c[1][k] for c in COL])
    yy, xx = np.mgrid[0:I.shape[0], 0:I.shape[1]]; edge = np.clip(np.minimum(np.minimum(xx, I.shape[1] - 1 - xx), yy) / 14.0, 0, 1)      # (nothing is ever cut off at a picture's edge)
    out[..., 3] = 255 * np.clip(I, 0, 1) * edge; out[out[..., 3] < 3] = 0; return Image.fromarray(np.clip(out + 0.5, 0, 255).astype('uint8'), 'RGBA')
def ss(a, lo, hi): v = np.clip((a - lo) / (hi - lo), 0, 1); return v * v * (3 - 2 * v)
def spline(P, n=7):
    P = [tuple(map(float, p)) for p in P]; Q = [tuple(2 * a - b for a, b in zip(P[0], P[1]))] + P + [tuple(2 * a - b for a, b in zip(P[-1], P[-2]))]; out = []
    for i in range(1, len(Q) - 2):
        for k in range(n):
            t = k / n; out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*Q[i - 1:i + 3])))
    out.append(P[-1]); return [(x, y, max(.3, w), max(0, b)) for x, y, w, b in out]
def draw(W, H, x0, y0, strands, veils, seed, extra=None, wob=(3.4, 1.5, .55), S=2, fade=None, patch=(), gain=1.0, hairs=2, sparks=0):
    """every strand is a thin line of light: sharp on its outer side, a soft tail on its inner side (the way the light lies in the video), and the light of all of them adds up"""
    w, h = W * S, H * S; yy, xx = np.mgrid[0:h, 0:w]; X = (x0 + (xx + .5) * PX / S).astype('float32'); Y = (y0 + (h - yy - .5) * PX / S).astype('float32')
    N = [Noise(seed + i, 400, 700, s) for i, s in enumerate((38, 38, 14, 14, 5.5, 5.5))]; f = lambda i, k: N[i].at(X + 200, Y * k + 200)
    U = X + wob[0] * f(0, .6) + wob[1] * f(2, .7) + wob[2] * f(4, .8); V = Y + wob[0] * f(1, .6) + wob[1] * f(3, .7) + wob[2] * f(5, .8)
    r = random.Random(seed + 77); thin = Noise(seed + 20, 400, 700, 17); light = np.zeros(X.shape); wide = np.zeros(X.shape); side = []
    ST = [dict(p=spline(q['p']), i=q.get('i', 0), k=q.get('k', 1)) for q in strands]
    for _ in range(hairs):                                      # fine hairs that leave a thread at a sharp angle and go out
        P = ST[r.randrange(len(ST))]['p']; m = r.randrange(len(P) // 4, max(len(P) // 4 + 1, len(P) - 2)); (x, y, tw, br), (x2, y2) = P[m], P[m + 1][:2]
        if br < .5 or tw > 3: continue
        a = math.atan2(y2 - y, x2 - x); a = a if math.sin(a) > -.2 else a + math.pi; a += r.choice((-1, 1)) * r.uniform(.35, .8); L = r.uniform(9, 24); bend = r.uniform(-.5, .5)
        ST.append(dict(p=spline([(x, y, .3, br * .75), (x + L * .5 * math.cos(a), y + L * .5 * math.sin(a), .3, br * .38), (x + L * math.cos(a + bend), y + L * math.sin(a + bend), .3, 0)]), i=0, k=.8))
    for q in ST:
        P = q['p']; best = np.full(X.shape, 1e9, 'float32'); hw = np.zeros(X.shape, 'float32'); br = np.zeros(X.shape, 'float32'); sg = np.zeros(X.shape, 'float32')
        for p, n in zip(P, P[1:]):
            dx, dy = n[0] - p[0], n[1] - p[1]; L2 = dx * dx + dy * dy + 1e-9; t = np.clip(((U - p[0]) * dx + (V - p[1]) * dy) / L2, 0, 1)
            rx, ry = U - p[0] - t * dx, V - p[1] - t * dy; dd = np.sqrt(rx * rx + ry * ry); m = dd < best
            best = np.where(m, dd, best); hw = np.where(m, p[2] + (n[2] - p[2]) * t, hw); br = np.where(m, p[3] + (n[3] - p[3]) * t, br); sg = np.where(m, np.sign(rx * dy - ry * dx), sg)
        vary = np.clip(1 + .8 * thin.at(X + 200, Y + 200), .35, 1.8); big = ss(hw, 1.6, 4.5); half = hw * (vary * (1 - big) + big); out = np.maximum(0, best - half * .5)
        inner = np.where(sg * q['i'] > 0, 1.0, 0.0) if q['i'] else .35; tail = (.9 + 2.0 * inner) + (.36 + .06 * inner) * hw; line = np.exp(-(out / (.62 + .30 * hw)) ** 1.7)
        soft = np.exp(-out / (tail * q['k'])); light += br * (line * (.62 + .30 * big) + soft * (.42 + .16 * big)) * (np.clip(.6 + .4 * vary, .5, 1.25) * (1 - big) + big); wide = np.maximum(wide, br * np.exp(-out / (9 + 1.5 * hw))); side.append((sg * best, br))
    for (i, sgn, reach, bri, ya, yb) in veils:                   # light that hangs on one side of a thread like a thin cloth
        sd, br = side[i]; q = np.maximum(0, sd * sgn); mid, hf = (ya + yb) / 2, (yb - ya) / 2; v = np.where(sd * sgn > 0, np.exp(-(q / reach) ** 1.1), 0) * np.exp(-(np.abs(V - mid) / hf) ** 3.2); light += v * bri * (.8 + .35 * f(2, .35))
    for (cx, cy, rx, ry, bri) in patch: light += bri * np.exp(-(((U - cx) / rx) ** 2 + ((V - cy) / ry) ** 2) ** 1.25)
    if extra is not None: light += extra(X, Y)
    streak = Noise(seed + 9, 400, 700, 7).at(X * 1.0 + 200, Y * .16 + 200); light = light * (1 + .16 * streak)
    if fade is not None: q = fade(X, Y); light, wide = light * q, wide * q
    for _ in range(sparks):
        x, y, q = r.uniform(-34, 34), r.uniform(24, 118), r.uniform(.8, 1.25); light += 1.6 * np.exp(-(((X - x) ** 2 + (Y - y) ** 2) / q ** 2) ** 1.3)
    s = lambda q: q.reshape(H, S, W, S).mean((1, 3)); c = s(light) * gain; g2, g3 = blur(c, 5), blur(c, 15); c = blur(c, .45); T = c + .10 * g2 + .16 * g3 + .05 * s(wide)
    I = 1 - np.exp(-2.5 * T ** 1.25); heat = np.clip(1.06 * (1 - np.exp(-(1.02 * c ** 1.15 + .08 * g2))), 0, 1)
    return colour(np.clip(I * 1.02, 0, 1), heat)
CROWN = {
 'A': dict(s=[dict(p=[(-4, -44, 6, .5), (-5, -20, 10, 1.1), (-5, 10, 9.5, 1.1), (-4, 44, 7.5, .95), (-3, 72, 7.5, .85), (-2, 88, 4.6, .55), (-1, 106, .8, .40), (1, 138, .5, .16), (3, 166, .4, 0)]),
              dict(i=-1, p=[(-4, 80, 2.6, .8), (-20, 82, .9, .62), (-39, 70, .7, .58), (-51, 46, .6, .55), (-52, 25, .6, .60), (-43, 7, .8, .80), (-32, -4, 1.4, 1), (-24, -14, 2.8, .95), (-23, -36, 2, .5), (-25, -52, 1, 0)]),
              dict(i=1, p=[(-3, 78, 2.6, .8), (9, 84, 1.0, .66), (24, 93, .9, .70), (38, 82, .7, .62), (43, 64, .7, .66), (41, 38, 1.1, .92), (37, 13, 2, 1.05), (31, -8, 2.8, 1.0), (30, -34, 1.8, .5), (32, -52, 1, 0)]),
              dict(p=[(24, 93, 1, .7), (28, 107, .8, .45), (29, 128, .6, .2), (32, 150, .5, 0)]), dict(p=[(-38, 69, .9, .8), (-46, 82, .6, .42), (-49, 98, .5, .14), (-50, 114, .4, 0)]),
              dict(p=[(43, 34, 1, .9), (50, 12, .6, .6), (59, -4, .5, .3), (65, -13, .4, 0)]), dict(p=[(-32, -4, 1, .9), (-41, -14, .6, .5), (-47, -30, .5, 0)]), dict(p=[(-8, 84, 1.4, .7), (-16, 98, .6, .42), (-21, 112, .5, 0)])],
           v=[(0, -1, 12, .20, 0, 92), (0, 1, 9, .12, 10, 92)], patch=[(-3, 84, 13, 15, .34), (24, 92, 9, 8, .16)]),
 'B': dict(s=[dict(p=[(-27, -48, 2, 0), (-29, -30, 3.4, .8), (-31, 2, 4.2, 1.1), (-30, 40, 3.6, 1.05), (-27, 72, 3.1, .95), (-24, 90, 1.8, .75), (-23, 106, .7, .42), (-21, 128, .5, 0)]),
              dict(i=1, p=[(-25, 82, 2, .85), (-9, 100, .9, .74), (10, 103, .8, .70), (28, 94, .8, .74), (41, 76, .8, .80), (45, 50, .9, .92), (44, 20, 1.4, 1), (37, -6, 2.4, 1.0), (34, -32, 1.6, .5), (35, -50, 1, 0)]),
              dict(p=[(15, 103, 1.2, .9), (21, 118, .7, .55), (23, 140, .5, .2), (26, 160, .4, 0)]),
              dict(p=[(1, -40, 7, .6), (1, -16, 7, 1.1), (3, 10, 4.6, 1.1), (5, 28, 1.7, 1.05), (5, 46, .7, .8), (7, 65, .4, 0)]), dict(i=1, p=[(12, -12, 4, 1.0), (17, 14, 1.6, 1.05), (25, 28, .9, 1), (32, 42, .8, .9), (39, 47, .7, .85), (45, 40, .8, .9)]),
              dict(i=-1, p=[(-31, 62, 1.1, .85), (-42, 55, .6, .5), (-48, 41, .5, .28), (-51, 24, .4, 0)]), dict(p=[(-14, -34, 3, .5), (-15, -8, 3.2, 1), (-17, 10, 1.4, 1), (-19, 24, .8, .75), (-20, 38, .4, 0)]), dict(p=[(44, 24, 1, .85), (51, 8, .6, .5), (56, -10, .4, 0)])],
           v=[(0, -1, 12, .30, -10, 90), (1, 1, 9, .13, 22, 104)], patch=[(-26, 84, 9, 14, .20), (16, 102, 10, 7, .14)]),
 'C': dict(s=[dict(p=[(-13, -46, 10, .4), (-14, -22, 11, 1.0), (-17, 10, 10.5, 1.05), (-18, 36, 9, 1.0), (-21, 56, 6.5, .88), (-25, 72, 3.2, .72), (-26, 87, .8, .42), (-24, 106, .4, 0)]),
              dict(i=1, p=[(-15, 52, 2.4, .9), (-3, 58, 1.2, .95), (8, 69, .9, .95), (16, 57, .8, .95), (23, 35, .8, 1), (26, 10, 1.3, 1), (25, -14, 3, .9), (26, -40, 1.6, 0)]), dict(p=[(8, 68, .9, .9), (12, 82, .6, .5), (13, 98, .5, .15), (15, 114, .4, 0)]),
              dict(i=1, p=[(47, -48, .6, 0), (44, -34, 2.2, .7), (41, -12, 4.8, 1.1), (38, 14, 2.4, 1.05), (36, 42, .9, .95), (38, 62, .6, .55), (42, 82, .5, .18), (45, 100, .4, 0)]), dict(p=[(41, 4, 1, .9), (50, -8, .6, .6), (56, -26, .5, 0)]),
              dict(p=[(-26, 18, 1.6, .9), (-36, 28, .8, .7), (-39, 44, .6, .35), (-37, 64, .4, 0)]), dict(p=[(-6, 56, 1, .8), (-4, 74, .6, .45), (-6, 92, .4, 0)])],
           v=[(3, 1, 11, .26, -10, 78), (1, 1, 8, .16, 12, 70)]),
 'D': dict(s=[dict(i=1, p=[(8, -40, 3, .5), (8, -14, 3, 1.05), (10, 12, 1.4, 1.05), (9, 38, 1.3, 1), (12, 62, 1.4, 1), (18, 88, 1.0, .9), (24, 112, .9, .55), (28, 136, .8, .2), (31, 160, .5, 0)]),
              dict(p=[(-7, 35, .9, .9), (9, 45, 2, 1), (25, 39, 1.4, .95), (39, 33, 1.5, .95), (47, 37, .8, .6), (55, 48, .5, 0)]), dict(p=[(42, -48, 1.4, 0), (42, -26, 2.8, .85), (42, 6, 2.6, 1.05), (39, 31, 1.4, .95)]), dict(p=[(43, 2, 2, .9), (48, 25, .9, .9), (50, 47, .6, .42), (52, 66, .4, 0)]),
              dict(i=1, p=[(-22, -46, 2, 0), (-25, -26, 3.2, .9), (-30, 6, 1.7, 1.05), (-27, 34, 1.2, 1), (-19, 57, .9, .95), (-11, 38, .9, 1), (-6, 16, 1.0, 1), (-3, -8, 2.2, 1)]), dict(p=[(-19, 56, .9, .9), (-15, 73, .6, .5), (-12, 94, .4, 0)]), dict(p=[(-28, 32, .8, .8), (-34, 54, .6, .42), (-35, 82, .4, 0)])],
           v=[(0, 1, 12, .42, 44, 140), (2, -1, 7, .16, 0, 30)], patch=[(-20, 16, 8, 22, .40)]),
}
SIDE = {                                # down both sides of his body to the ground (y = 0: the ground, x = 0: under his hips)
 'S1': dict(s=[dict(i=-1, p=[(29, -6, 1, 0), (32, 12, 2.6, .9), (36, 38, 3.0, 1.0), (37, 62, 2.4, 1.0), (34, 92, 1.7, 1.0), (36, 116, .9, .9), (41, 138, .6, .5), (44, 160, .5, .15), (45, 178, .4, 0)]),
               dict(i=-1, p=[(39, 6, 1, 0), (47, 24, .7, .75), (52, 50, .6, .66), (48, 76, .7, .75), (37, 98, 1.1, .95)]), dict(p=[(52, 48, .7, .6), (60, 60, .5, .35), (63, 80, .4, 0)]),
               dict(i=1, p=[(-24, -6, 1, 0), (-27, 14, 2.4, .95), (-33, 40, 1.8, 1.0), (-40, 64, .8, .74), (-42, 90, .7, .66), (-35, 112, .9, .85), (-27, 126, 2.2, 1), (-25, 150, 1.6, .55), (-24, 178, .8, 0)]),
               dict(p=[(-40, 64, .8, .7), (-50, 52, .6, .4), (-56, 34, .4, 0)]), dict(p=[(-42, 88, .7, .65), (-49, 104, .5, .38), (-51, 124, .4, 0)]),
               dict(p=[(12, -6, 3, .2), (12, 10, 3, .85), (15, 26, 1.3, .8), (16, 42, .4, 0)]), dict(p=[(-13, -6, 2.4, .2), (-17, 12, 1.8, .85), (-21, 30, .8, .65), (-22, 46, .4, 0)])], v=[(0, 1, 8, .20, 20, 120), (3, 1, 9, .20, 30, 120)]),
 'S2': dict(s=[dict(i=1, p=[(-22, -6, 1, 0), (-26, 14, 2.8, .95), (-31, 42, 3.0, 1.0), (-32, 68, 2.6, 1.0), (-29, 94, 2.0, 1), (-32, 118, .8, .85), (-38, 140, .6, .45), (-40, 166, .4, 0)]),
               dict(i=1, p=[(-31, 80, 1.3, .9), (-43, 73, .7, .66), (-49, 54, .6, .60), (-45, 34, .7, .72), (-34, 20, 1.3, .95)]),
               dict(i=-1, p=[(27, -6, 1, 0), (30, 16, 2.2, .95), (36, 44, 1.5, 1), (42, 70, .7, .75), (41, 98, .7, .70), (32, 120, 1.2, .95), (28, 140, 2.2, 1), (27, 164, 1.2, .45), (28, 186, .5, 0)]),
               dict(p=[(42, 72, .7, .7), (51, 88, .5, .4), (54, 110, .4, 0)]), dict(p=[(38, 50, .8, .8), (48, 36, .6, .5), (53, 16, .4, 0)]),
               dict(p=[(15, -6, 2.4, .2), (17, 12, 2.2, .85), (20, 32, .9, .75), (21, 50, .4, 0)]), dict(p=[(-8, -6, 3, .2), (-9, 10, 2.4, .8), (-10, 26, .9, .6), (-10, 38, .4, 0)])], v=[(0, -1, 9, .22, 24, 120), (2, -1, 9, .20, 24, 130)]),
}
SW, SH = 256, 336; SX, SY = -SW * PX / 2, -6
def side_(job, S=2):
    name, seed = job; D = SIDE[name]
    return draw(SW, SH, SX, SY, D['s'], D['v'], seed, S=S, hairs=1, extra=lambda X, Y: halo_light(X, Y, seed), fade=lambda X, Y: ss(Y, -6, 14))
def halo_light(X, Y, seed=5, top=150):   # the light close beside his body, here stronger, there weaker (up to his shoulders; above that the flames make it themselves)
    pts = [(2, 2, 15), (3, 50, 20), (0, 90, 19), (0, 128, 17), (0, 170, 15)]; xc = np.interp(Y, [q[1] for q in pts], [q[0] for q in pts]); hw = np.interp(Y, [q[1] for q in pts], [q[2] for q in pts]); n = Noise(seed, 400, 700, 30).at(X + 200, Y * .7 + 200)
    d = np.maximum(0, np.abs(X - xc) - hw); L = (.44 + .28 * n) * np.exp(-d / (5.5 + 2.5 * n)) + .10 * np.exp(-(d / 17) ** 1.5); return L * ss(Y, -5, 12) * (1 - ss(Y, top - 40, top + 14))
def young(seed=4, S=2):
    """THE FIRST MOMENTS OF A FLAME: a plate of soft gold right behind and above his head. Its upper edge hangs in curves between the wisps (like the skin between fingers), the wisps go on upwards and fade; no dark cells yet"""
    w, h = W * S, H * S; yy, xx = np.mgrid[0:h, 0:w]; X = X0 + (xx + .5) * PX / S; Y = Y0 + (h - yy - .5) * PX / S
    n1, n2, n3 = [Noise(seed + i, 400, 700, q).at(X + 200, Y * .5 + 200) for i, q in enumerate((40, 16, 26))]; U = X + 3.2 * n1 + 1.1 * n2 + .035 * np.maximum(0, Y) * n3
    #        x at the root, how far it leans (per pixel of height), how high the plate is pulled up there, how sharp, how high the wisp goes, its light
    F = [(-46, -.07, 16, 6, 60, .26), (-26, -.17, 22, 6, 104, .42), (-6, .015, 31, 6.5, 176, .52), (11, .09, 9, 5, 70, .20), (27, .17, 25, 7, 150, .50), (49, .10, 13, 7, 78, .26)]
    base = 27 * np.exp(-((U + 6) / 40) ** 4) + 9 * np.exp(-((U - 26) / 17) ** 2) - 30 * (np.abs(U) / 62) ** 3; top = base.copy(); light = np.zeros(X.shape)
    for x0, le, up, sh, hi, li in F:
        d = np.abs(U - x0 - le * Y); top = np.maximum(top, base + up * np.exp(-d / sh) * 1.25); t = np.clip(Y / hi, 0, 1.2); light = np.maximum(light, li * np.exp(-(d / (1.5 + 2.6 * (1 - t).clip(0, 1))) ** 1.35) * np.clip(1 - t, 0, 1) ** .85)
    e = top - Y; soft = 6.5 + .10 * np.maximum(0, Y); plate = 1 / (1 + np.exp(-e / soft * 2.4)); side = np.exp(-(np.abs(U) / (47 + 5 * n1)) ** 5); below = ss(Y, -50, 0)
    haze = .13 * np.exp(-((Y - 40) / 78) ** 2) * np.exp(-(U / 40) ** 4); body = plate * side * (.60 + .10 * n3 + .24 * np.exp(-((U + 4) / 20) ** 2)) * (1 - .40 * ss(Y, 8, 66)); L = (body ** 1.6 + light ** 1.6) ** (1 / 1.6) * below + haze * below
    q = lambda v: v.reshape(H, S, W, S).mean((1, 3)); L = blur(q(L), 1.3); g = blur(L, 9); I = np.clip(1.0 * L + .12 * g, 0, .90); return colour(I, np.clip(.58 * L + .10 * g, 0, 1))
W, H = 256, 400; X0, Y0 = -W * PX / 2, -50
def crown(job, S=2):
    name, seed = job; D = CROWN[name]; r = random.Random(seed); j = lambda v: r.uniform(-v, v); at = {}
    def move(p):                       # points that several threads share stay together
        k = (round(p[0] / 4), round(p[1] / 5)); at.setdefault(k, (j(2.2), j(3.2))); return (p[0] + at[k][0], p[1] + at[k][1], p[2], p[3])
    st = [dict(q, p=[move(p) for p in q['p']]) for q in D['s']]
    base = [(1, -5, 17, 22, 1.0)] + list(D.get('patch', ()))
    return draw(W, H, X0, Y0, st, D.get('v', ()), seed, S=S, patch=base, sparks=4, fade=lambda X, Y: ss(Y, -50, -8))
JOBS = [('fire0', None, 4), ('fire1', 'A', 23), ('fire2', 'B', 23), ('fire3', 'C', 23), ('fire4', 'D', 3), ('side1', 'S1', 5), ('side2', 'S2', 8)]
def one(j):
    name, kind, seed = j; im = young(seed) if not kind else side_((kind, seed)) if kind[0] == 'S' else crown((kind, seed)); p = os.path.join(sys.argv[1], name + '.png'); im.save(p, optimize=True); return '%s %d x %d %d KB' % ((name,) + im.size + (os.path.getsize(p) // 1024,))
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print(', '.join(ex.map(one, JOBS)))
