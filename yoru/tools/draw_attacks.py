"""Draws all of Yoru's effect pictures, every one of them my own drawing: white core, light blue, blue, violet, and a dark blue outline round all light, so that
it can be seen on a bright map too. arc = the crescent his blade leaves behind, line = a cut, spark = the burst where it bites, gore = the blood that sprays out,
beam = a huge bundle of strokes, web = long cuts that cross each other, ring = his sword all the way round (squeezed flat it lies round his waist), shards =
splinters of light and a few loose squares of the glitch, smoke = a soft cloud (also dust and mist), night = white, the script colours it: the dark blue behind it
all, or a flash; bars = torn bars for the glitch.   usage: draw_attacks.py <textures folder>"""
import os, sys
import numpy as np
from PIL import Image
TEX = sys.argv[1]; K = 3                                         # (drawn three times as big, then made smaller: smooth edges)
rnd = np.random.default_rng(11); EDGE = .30
NAVY, BLUE, PALE, WHITE = [np.array(c, float) for c in ((12, 34, 104), (58, 112, 228), (168, 208, 255), (255, 255, 255))]
CYAN = [np.array(c, float) for c in ((8, 46, 118), (34, 138, 240), (150, 236, 255))]        # (the same three steps in cyan, violet and magenta)
VIOLET = [np.array(c, float) for c in ((38, 20, 112), (112, 84, 244), (208, 188, 255))]
MAGENTA = [np.array(c, float) for c in ((74, 8, 66), (206, 48, 176), (255, 164, 232))]

def blur(a, s):
    """a soft glow: gauss, first along one way, then along the other"""
    r = int(3 * s) + 1; k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum(); h, w = a.shape
    p = np.pad(a, ((r, r), (0, 0))); a = sum(k[j] * p[j:j + h] for j in range(2 * r + 1)); p = np.pad(a, ((0, 0), (r, r))); return sum(k[j] * p[:, j:j + w] for j in range(2 * r + 1))
class Sheet:
    def __init__(s, w, h): s.w, s.h = w, h; s.a = np.zeros((h * K, w * K)); s.y, s.x = np.mgrid[0:h * K, 0:w * K]; s.x = (s.x + .5) / K; s.y = (s.y + .5) / K
    def put(s, v, cut=False, box=np.s_[:, :]): o = s.a[box]; s.a[box] = np.clip(o - v, 0, 9) if cut else np.maximum(o, v) + np.minimum(o, v) * .35
    def stroke(s, x, y, ang, L, W, power=1.0, lean=.5, fine=.8, cut=False):
        """a brush stroke, pointed at both ends: its middle, its way, how long and how thick; lean = where along it it is thickest"""
        c, q = np.cos(np.radians(ang)), np.sin(np.radians(ang)); hx, hy = abs(c) * L / 2 + abs(q) * W / 2 + 2, abs(q) * L / 2 + abs(c) * W / 2 + 2       # (only the part of the picture that it touches)
        box = np.s_[max(0, int((y - hy) * K)):max(0, int((y + hy) * K) + 2), max(0, int((x - hx) * K)):max(0, int((x + hx) * K) + 2)]; X, Y = s.x[box], s.y[box]
        u = ((X - x) * c + (Y - y) * q) / L + .5; v = np.abs(-(X - x) * q + (Y - y) * c)
        k = np.where(u < lean, u / lean, (1 - u) / (1 - lean)); half = W / 2 * np.clip(k, 0, 1) ** fine
        s.put(np.where((u > 0) & (u < 1), np.clip(half - v + .5, 0, 1) * power * (EDGE + (1.12 - EDGE) * np.clip(1 - v / np.maximum(half, .3), 0, 1) ** .8), 0), cut, box)
    def sweep(s, x, y, a, b, t0, t1, W, power=1.0, lean=.5, turn=0.0):
        """a stroke along an ellipse, from the angle t0 to t1 (degrees)"""
        c, q = np.cos(np.radians(turn)), np.sin(np.radians(turn)); X = (s.x - x) * c + (s.y - y) * q; Y = -(s.x - x) * q + (s.y - y) * c
        t = np.degrees(np.arctan2(Y / b, X / a)); r = np.hypot(X / a, Y / b); u = ((t - t0) % 360) / (t1 - t0)
        d = np.abs(r - 1) * np.hypot(X, Y) / np.maximum(r, .01) * np.where(np.abs(Y / b) > .5, 1, .8); k = np.where(u < lean, u / lean, (1 - u) / (1 - lean)); half = W / 2 * np.clip(k, 0, 1) ** .7
        s.put(np.where((u > 0) & (u < 1), np.clip(half - d + .5, 0, 1) * power * (EDGE + (1.12 - EDGE) * np.clip(1 - d / np.maximum(half, .3), 0, 1) ** .8), 0))
    def paint(s, name, glow=((2.4, .8), (10, .75)), inner=None, steps=None, wash=None, line=1.7, dark=.80):
        """light: the glow in dark blue and blue, the strokes from blue over light blue to white. steps: other colours, for every pixel; wash: a colour laid over all"""
        NAVY, BLUE, PALE = steps or (globals()['NAVY'], globals()['BLUE'], globals()['PALE'])
        a = s.a.reshape(s.h, K, s.w, K).mean((1, 3)); g = sum(blur(np.minimum(a, 1.2), q) * k for q, k in glow)
        c = np.clip(a, 0, 1.5)[..., None]; body = np.clip(c / .30, 0, 1)
        col = np.where(c < .62, BLUE + (PALE - BLUE) * np.clip((c - .22) / .40, 0, 1), PALE + (WHITE - PALE) * np.clip((c - .62) / .28, 0, 1))
        G = np.clip(g, 0, 1)[..., None]; halo = NAVY + (BLUE - NAVY) * np.clip(G / .5, 0, 1); ga = np.clip(G * 1.25, 0, .85)
        if inner is not None: halo = np.where(inner[..., None] > ga, NAVY * .55, halo); ga = np.maximum(ga, inner[..., None])
        if line:
            m = np.clip(blur((a > .30).astype(float), line) * 2.6 - .18, 0, 1)[..., None] * dark; I = NAVY * .42
            halo = (I * m + halo * ga * (1 - m)) / np.maximum(m + ga * (1 - m), .003); ga = m + ga * (1 - m)
        A = body + ga * (1 - body); C = (col * body + halo * ga * (1 - body)) / np.maximum(A, .003)
        if wash is not None: C = C * wash
        # (nothing may end at the edge of the picture)
        e = 10; y, x = np.mgrid[0:s.h, 0:s.w]; m = np.clip(np.minimum(np.minimum(x, s.w - 1 - x), np.minimum(y, s.h - 1 - y)) / e, 0, 1); A = A * m[..., None]
        out = np.concatenate([C, A * 255], 2); out[A[..., 0] < .012] = 0
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(TEX, name + '.png')); print(name, s.w, 'x', s.h, os.path.getsize(os.path.join(TEX, name + '.png')) // 1024, 'KB')

mix = lambda a, b, k: a + (b - a) * k
smooth = lambda a, n: np.convolve(a, np.ones(n) / n, 'same')
# THE CRESCENT. From its thin tail (below) to its head (above) it gets thicker and thicker, then it ends in a point. Outside a hard white edge; inside it is torn
# into long streaks, that turn from light blue to blue and violet; its tail is only a few threads, and they are magenta. The middle of its circle is at AT, its
# head HEAD degrees above the level
W, H, AT, R, HEAD = 268, 512, (8, 256), 246, 78
s = Sheet(W, H); dx, dy = s.x - AT[0], AT[1] - s.y; r = np.hypot(dx, dy); th = np.degrees(np.arctan2(dy, dx)); q = (th + HEAD) / (2 * HEAD); ok = (q > 0) & (q < 1); q = np.clip(q, 0, 1)
thick = 104 * q ** 1.7 * np.where(q < .80, 1, np.sqrt(np.clip(1 - ((q - .80) / .20) ** 2, 0, 1))) + 3.0 * np.sin(np.pi * q)
u = (R - 2.5 * (1 - q) - r) / np.maximum(thick, .5)
rr = np.random.default_rng(5); ring_ = np.clip(r, 0, R + 30).astype(int)
bright, start, stop = smooth(rr.random(300), 3), smooth(rr.random(300), 2), smooth(rr.random(300), 2); bright = (bright - bright.min()) / (bright.max() - bright.min())
core = np.clip(1.45 - u / .24, 0, 1.3)                          # the white-hot outer part
torn = np.clip(1.05 - .62 * u - .55 * (1 - bright[ring_]), 0, 1)  # the streaks inside: every one begins somewhere else and is differently bright
begin = .10 + .74 * np.clip(u, 0, 1) ** .8 * (.35 + .9 * start[ring_]); last = 1 - .20 * np.clip(u, 0, 1) * stop[ring_]
torn = torn * np.clip((q - begin) / .12, 0, 1) * np.clip((last - q) / .03, 0, 1) * (bright[ring_] > .10 + .62 * np.clip(u - .30, 0, 1))
s.a = np.where(ok & (u > 0) & (u < 1), np.maximum(core, torn), 0) * np.clip((R - r) * K / 2 + 1, 0, 1)
for o, a0, a1, w_ in ((7, .30, .93, 2.6), (13, .48, .86, 1.7), (-128, .70, .95, 2.2), (-116, .60, .90, 1.6)): s.sweep(AT[0], AT[1], R + o, R + o, HEAD - 2 * HEAD * a1, HEAD - 2 * HEAD * a0, w_, .85, .35)     # (threads outside and inside; its y goes down, so the angles are turned round)
for i in range(15):                                             # splinters fly off it, all along its way
    a = rr.uniform(-20, HEAD - 6); d = R + rr.uniform(-6, 12) - (rr.random() < .3) * rr.uniform(60, 110); L = rr.uniform(9, 27); s.stroke(AT[0] + d * np.cos(np.radians(a)), AT[1] - d * np.sin(np.radians(a)), 90 - a + rr.normal(6, 9), L, L * .17, 1, .5, .9)
yy, xx = np.mgrid[0:H, 0:W]; q = np.clip((np.degrees(np.arctan2(AT[1] - yy, xx - AT[0])) + HEAD) / (2 * HEAD), 0, 1)[..., None]; r = np.hypot(xx - AT[0], AT[1] - yy)[..., None]
deep = np.clip((R - r) / 104 * 1.25 - .15, 0, 1); k1, k2 = np.clip((q - .10) / .22, 0, 1), np.clip((q - .34) / .22, 0, 1)
s.paint('arc', glow=((2.2, .7), (8, .55)), steps=[mix(mix(m, v, k1), mix(c, v, deep * .75), k2) for m, v, c in zip(MAGENTA, VIOLET, CYAN)])

# THE CUT: a razor-thin lens of white from one end of the picture to the other, with two finer ones beside it, and a flash across it, not quite in its middle
s = Sheet(512, 184); X, Y = 246, 92; EDGE = .42
s.stroke(256, Y, 0, 496, 19, 1.25, .48, .85); s.stroke(236, Y - 11, -.9, 300, 4.6, .85, .6, .8); s.stroke(292, Y + 12, -.7, 260, 4.0, .8, .4, .8); s.stroke(330, Y - 20, .6, 130, 2.6, .6, .5); s.stroke(170, Y + 21, .4, 120, 2.6, .6, .5)
s.stroke(X, Y, 90, 168, 12, 1.2, .5, 1.5); s.stroke(X, Y, 58, 104, 6, 1, .5, 1.4); s.stroke(X, Y, 118, 92, 5.4, 1, .5, 1.4)
for i in range(16):
    x = 256 + rnd.uniform(-1, 1) * 205; o = rnd.choice([-1, 1]) * rnd.uniform(16, 46) * (1 - abs(x - 256) / 330); L = rnd.uniform(9, 24); s.stroke(x, Y + o, np.sign(o) * np.sign(x - X) * rnd.uniform(8, 38), L, L * .19, 1, .5, .9)
s.put(np.clip(1.9 - np.hypot((s.x - X) / 1.6, s.y - Y) / 9, 0, 1.3)); EDGE = .30
s.paint('line', glow=((2.2, .7), (8, .6)), steps=CYAN)

# THE BURST where the sword bites: spikes of light out of one point, long ones and short ones, and splinters
s = Sheet(300, 300); X = Y = 150; EDGE = .40; n = 17
for i in range(n):
    a = i * 360 / n + rnd.uniform(-7, 7); L = (128 if i % 4 == 0 else 92 if i % 2 == 0 else 58) * rnd.uniform(.82, 1.08); L = min(L, 138); w_ = L * rnd.uniform(.13, .19)
    s.stroke(X + L * .46 * np.cos(np.radians(a)), Y + L * .46 * np.sin(np.radians(a)), a, L, w_, 1.25, .16, .95)
    if i % 2: d = L * 1.12 + rnd.uniform(6, 30); d = min(d, 128); l = rnd.uniform(10, 22); s.stroke(X + d * np.cos(np.radians(a + 6)), Y + d * np.sin(np.radians(a + 6)), a + 6, l, l * .24, 1, .4, .9)
s.put(np.clip(2.1 - np.hypot(s.x - X, s.y - Y) / 15, 0, 1.4)); EDGE = .30
for i in range(5): a = rnd.uniform(0, 360); s.sweep(X, Y, 74 + i * 6, 74 + i * 6, a, a + rnd.uniform(24, 52), rnd.uniform(1.6, 3), .75)
s.paint('spark', glow=((2.4, .8), (9, .7)), steps=CYAN)

# THE BLOOD that sprays out along the cut: it comes from the left end of the picture (AT) and flies apart to the right: long tongues of it, drops at their ends
w, h = 336, 208; AT = (16, 104); K2 = 3; y, x = np.mgrid[0:h * K2, 0:w * K2]; x, y = (x + .5) / K2 - AT[0], (y + .5) / K2 - AT[1]; rs = np.random.default_rng(23); A = np.zeros(x.shape); D = np.zeros(x.shape)
def blob(cx, cy, r, v=1.0):
    global A, D
    k = np.clip((r - np.hypot(x - cx, y - cy)) * K2 + .5, 0, 1); D = np.where(k > .5, v, D); A = np.maximum(A, k)
for i in range(38):
    a = np.radians(np.clip(rs.normal(0, 17), -36, 36)); L = rs.uniform(70, 300) * (1 - abs(np.degrees(a)) / 60); bend = rs.normal(0, .0007); w0 = rs.uniform(2.2, 6.4) * (.55 + .45 * L / 300)
    b0 = (rs.uniform(0, .42) if i % 5 else 0) * L; c, q = np.cos(a), np.sin(a); U = x * c + y * q; V = -x * q + y * c - bend * U * U; t = (U - b0) / (L - b0); ok = (t > 0) & (t < 1)
    half = w0 * np.clip(t / .30, 0, 1) ** .8 * np.clip(1 - t, 0, 1) ** .85 * (1 + .35 * np.sin(U * rs.uniform(.05, .12) + i)); half = np.nan_to_num(half); k = np.where(ok, np.clip((half - np.abs(V)) * K2 + .5, 0, 1), 0)
    shade = np.where(np.abs(V + half * .35) < half * .30, 1.0, .55 + .25 * (i % 3) / 2); D = np.where(k > .5, shade, D); A = np.maximum(A, k)
    for j in range(rs.integers(1, 4)):
        d = L * rs.uniform(1.0, 1.22); dv = bend * d * d + rs.normal(0, 4); cx, cy = d * c - dv * q, d * q + dv * c
        if cx < w - 26 and abs(cy) < 92: blob(cx, cy, rs.uniform(1.4, 4.4), rs.choice([.6, .8]))
for i in range(26): d = rs.uniform(40, 270); a = np.radians(rs.normal(0, 21)); cx, cy = d * np.cos(a), d * np.sin(a); (abs(cy) < 90) and blob(cx, cy, rs.uniform(1, 2.8), rs.choice([.55, .8]))
A = A.reshape(h, K2, w, K2).mean((1, 3)); D = D.reshape(h, K2, w, K2).mean((1, 3)); D = np.where(A > 0, D, 0)[..., None]
LOW, MID, TOP = np.array([92., 0, 10]), np.array([186., 6, 16]), np.array([255., 74, 62]); C = np.where(D < .7, mix(LOW, MID, np.clip((D - .4) / .3, 0, 1)), mix(MID, TOP, np.clip((D - .7) / .3, 0, 1)))
m = np.clip(blur((A > .4).astype(float), 1.5) * 2.4 - .2, 0, 1) * .75; o = np.zeros((h, w, 4)); a_ = A + m * (1 - A); o[..., :3] = (C * A[..., None] + np.array([38., 0, 8]) * (m * (1 - A))[..., None]) / np.maximum(a_, .004)[..., None]; o[..., 3] = 255 * a_
Image.fromarray(np.clip(o, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(TEX, 'gore.png')); print('gore', w, 'x', h, os.path.getsize(os.path.join(TEX, 'gore.png')) // 1024, 'KB')

# THE BEAM: many strokes along one line, thick ones inside, fine ones around them
s = Sheet(512, 176); cy = 88; EDGE = .62
s.stroke(256, cy, 0, 500, 46, 1.25, .5, .60); s.stroke(236, cy - 17, -.5, 430, 15, 1.1, .55, .6); s.stroke(280, cy + 18, .4, 410, 13, 1.1, .4, .6); EDGE = .55
for _ in range(7): L = rnd.uniform(390, 476); s.stroke(256 + rnd.uniform(-8, 8), cy + rnd.normal(0, 9), rnd.normal(0, .35), L, rnd.uniform(10, 22), rnd.uniform(.5, .72), rnd.uniform(.35, .65), .55)
for _ in range(15): L = rnd.uniform(210, 440); s.stroke(256 + rnd.uniform(-1, 1) * (478 - L) / 2, cy + rnd.normal(0, 21), rnd.normal(0, .8), L, rnd.uniform(3, 8), rnd.uniform(.6, 1.05), rnd.uniform(.3, .7))
EDGE = .30
for _ in range(26): L = rnd.uniform(90, 470); s.stroke(256 + rnd.uniform(-1, 1) * (484 - L) / 2, cy + np.clip(rnd.normal(0, 32), -66, 66), rnd.normal(0, 1.3), L, rnd.uniform(1, 2.6), rnd.uniform(.4, .9), rnd.uniform(.3, .7))
for _ in range(13): L = rnd.uniform(140, 400); s.stroke(256 + rnd.uniform(-1, 1) * (440 - L) / 2, cy + rnd.normal(0, 15), rnd.normal(0, .5), L, rnd.uniform(1.6, 4.2), rnd.uniform(.3, .55), cut=True)
for _ in range(12): s.stroke(rnd.uniform(70, 442), cy + rnd.choice([-1, 1]) * rnd.uniform(34, 66), rnd.normal(0, 26), rnd.uniform(12, 30), rnd.uniform(2, 4.4), rnd.uniform(.6, 1))
# (light blue all along, one strip of it a little warmer)
yy, xx = np.mgrid[0:176, 0:512]; g = np.exp(-((yy - 74) / 5.5) ** 2) * np.clip(1 - xx / 230, 0, 1) + np.exp(-((yy - 101) / 3.5) ** 2) * np.clip(1 - np.abs(xx - 330) / 130, 0, 1) * .7
s.paint('beam', steps=CYAN, wash=1 - np.clip(g, 0, 1)[..., None] * np.array([0, .01, .10]))

# THE WEB: long cuts through each other. { its angle, how far it passes the middle, its length, how thick }
s = Sheet(512, 512)
for ang, off, L, W, at in ((9, 20, 486, 15, .55), (-34, -14, 480, 11, .45), (61, 24, 470, 13, .5), (97, -58, 452, 9, .6), (-69, 70, 440, 10, .4), (24, -84, 430, 7, .5), (-13, 92, 430, 8, .6), (136, 46, 440, 7, .5), (79, 118, 380, 6, .45), (-52, -112, 380, 6, .55)):
    n = np.radians(ang + 90); x, y = 256 + off * np.cos(n), 256 + off * np.sin(n)
    s.stroke(x, y, ang, L, W, 1.0, at, .6)
    for j in range(2): o = rnd.choice([-1, 1]) * rnd.uniform(4, 11); l = L * rnd.uniform(.45, .85); s.stroke(x + o * np.cos(n) + rnd.uniform(-30, 30) * np.cos(np.radians(ang)), y + o * np.sin(n) + rnd.uniform(-30, 30) * np.sin(np.radians(ang)), ang + rnd.normal(0, .6), l, rnd.uniform(1.1, 2.6), rnd.uniform(.4, .8))
s.paint('web', glow=((2.4, .8), (8, .75)))

# THE RING: his sword once all the way round. Its beginning is thin, broken and magenta, then violet, its end thick and light blue; two thinner ones run beside it
s = Sheet(512, 512); X, Y, R0 = 256, 256, 214; T0, LONG = -62, 334
rough = np.convolve(rnd.random(2200), np.ones(9) / 9, 'same'); fine = np.convolve(rnd.random(2200), np.ones(3) / 3, 'same')
def round_(x, y, r, t0, t1, W, power, seed, broken=1.0, wob=0.0):
    """one stroke of the ring from t0 to t1 (0..1 of its way); broken: how much its beginning falls apart; wob: it swings in and out"""
    dx, dy = s.x - x, s.y - y; t = ((np.degrees(np.arctan2(dy, dx)) - T0) % 360) / LONG; u = (t - t0) / (t1 - t0); ok = (u > 0) & (u < 1) & (t < 1)
    i = (np.clip(t, 0, 1) * 1900 + seed * 37).astype(int) % 2200; n = rough[i]; m = fine[(i * 3 + 11) % 2200]
    k = np.clip(u / .72, 0, 1) ** 1.15 * np.clip((1 - u) / .10, 0, 1) ** .6; half = W / 2 * k * (.62 + .76 * n)
    d = np.abs(np.hypot(dx, dy) - r - wob * np.sin(np.radians(t * LONG * 1.7 + seed * 50))); gone = m < broken * .46 * np.clip(1 - u / .55, 0, 1)
    s.put(np.where(ok & ~gone, np.clip(half - d + .5, 0, 1) * power * (EDGE + (1.12 - EDGE) * np.clip(1 - d / np.maximum(half, .3), 0, 1) ** .8), 0))
round_(X, Y, R0, 0, 1, 19, 1.08, 0, .8); round_(X - 5, Y + 4, R0 - 15, .10, .86, 8, .85, 3, 1.1, 2); round_(X + 5, Y - 3, R0 + 11, .30, .93, 5, .75, 5, 1.1, 2)
round_(X + 9, Y + 7, R0 - 30, 0, .50, 6, .8, 7, 1.2, 4); round_(X - 3, Y - 8, R0 - 6, 0, .42, 5, .8, 9, 1.2, 3); round_(X, Y, R0 + 20, .52, .82, 2, .6, 11, 1.0, 2)
yy, xx = np.mgrid[0:512, 0:512]; t = (((np.degrees(np.arctan2(yy - Y, xx - X)) - T0) % 360) / LONG)[..., None]; t = np.where(t > 1.04, 0, np.minimum(t, 1))
k1, k2 = np.clip((t - .10) / .26, 0, 1), np.clip((t - .50) / .28, 0, 1)
s.paint('ring', glow=((2.6, .85), (9, .8)), steps=[mix(mix(m, v, k1), c, k2) for m, v, c in zip(MAGENTA, VIOLET, CYAN)])

# THE SHARDS: long thin needles of light that fly apart, and a few loose squares of the glitch between them
s = Sheet(320, 320)
for i in range(16):
    a = i * 137.5 + rnd.uniform(-14, 14); d = 22 + 116 * ((i + .5) / 16) ** .62; L = rnd.uniform(26, 60) * (1.1 if i % 3 else .65); L = min(L, 2 * (152 - d))
    s.stroke(160 + d * np.cos(np.radians(a)), 160 + d * np.sin(np.radians(a)), a + rnd.normal(0, 16), L, max(3, L * rnd.uniform(.14, .25)), rnd.uniform(.9, 1.12), rnd.uniform(.25, .5), 1)
s.paint('shards', glow=((1.6, .8), (6, .75)), steps=CYAN)
im = Image.open(os.path.join(TEX, 'shards.png')); o = np.array(im); Q = ((255, 58, 60), (255, 236, 84), (120, 250, 255), (90, 140, 255), (255, 255, 255), (170, 236, 255), (255, 255, 255), (120, 250, 255), (90, 140, 255))
for i, c_ in enumerate(Q):
    a = np.radians(i * 151 + 40); d = 46 + 11.5 * i; e = 5 if i % 3 == 0 else 4 if i % 3 == 1 else 3; x, y = int(160 + d * np.cos(a)), int(160 + d * np.sin(a)); o[y:y + e, x:x + e] = c_ + (235,)
Image.fromarray(o, 'RGBA').save(os.path.join(TEX, 'shards.png'))

# THE SMOKE: a soft cloud of many puffs, each one lit from above: nearly white where it is thick, blue and violet where it thins out
w, h = 320, 208; y, x = np.mgrid[0:h, 0:w].astype(float); A = np.zeros((h, w)); Li = np.zeros((h, w)); rs = np.random.default_rng(11)
def lumps(q): n = blur(rs.random((h, w)), q); return (n - n.min()) / (n.max() - n.min())
n = lumps(7) * .55 + lumps(3) * .45; wx, wy = (lumps(12) - .5) * 34, (lumps(12) - .5) * 26
for i in range(34):
    u = rs.normal(0, 1); cx, cy = 160 + np.clip(u, -1.9, 1.9) * 61, 124 - abs(rs.normal(0, 21)) * np.exp(-u * u * .5) * 1.8 + rs.normal(0, 10); r = rs.uniform(19, 39) * np.exp(-u * u * .09)
    q = np.hypot((x + wx - cx) / (r * 1.3), (y + wy - cy) / r); f = np.clip(1 - q, 0, 1) ** .9 * rs.uniform(.25, .60); lit = np.clip(.62 - (y + wy - cy) / r * .55, 0, 1)
    Li = Li * (1 - f) + lit * f; A = A + f * (1 - A)
A = blur(A * (.50 + .75 * n), 2.2); e = np.clip(np.minimum(np.minimum(x, w - 1 - x) / 44, np.minimum(y, h - 1 - y) / 34), 0, 1); A *= e * e * (3 - 2 * e); Li = np.clip(blur(Li, 2.2) / np.maximum(blur(A, 2.2), .08), 0, 1.2)
o = np.zeros((h, w, 4)); k = np.clip(A * 1.15 * (.45 + .75 * Li), 0, 1)[..., None]; o[..., :3] = np.array([96, 112, 224]) + (np.array([246, 250, 255]) - np.array([96, 112, 224])) * k ** .75; o[..., 3] = 255 * np.clip(A * .86, 0, .80)
Image.fromarray(o.astype(np.uint8), 'RGBA').save(os.path.join(TEX, 'smoke.png')); print('smoke', w, 'x', h, os.path.getsize(os.path.join(TEX, 'smoke.png')) // 1024, 'KB')

# THE NIGHT: white, its border fades out (the script gives it its colour)
w, h = 512, 320; y, x = np.mgrid[0:h, 0:w]; e = np.clip(np.minimum(np.minimum(x, w - 1 - x) / 96, np.minimum(y, h - 1 - y) / 70), 0, 1); e = e * e * (3 - 2 * e)
o = np.zeros((h, w, 4)); o[..., :3] = 255; o[..., 3] = 255 * e; Image.fromarray(o.astype(np.uint8), 'RGBA').save(os.path.join(TEX, 'night.png')); print('night', w, 'x', h, os.path.getsize(os.path.join(TEX, 'night.png')) // 1024, 'KB')

# THE GLITCH'S BARS: torn pieces of a picture in red, green and blue
w, h = 192, 256; o = np.zeros((h, w, 4)); C = {'r': (255, 48, 72), 'g': (64, 255, 132), 'y': (255, 240, 64), 'b': (64, 112, 255), 'c': (96, 244, 255), 'm': (255, 76, 236), 'w': (240, 246, 255)}
for y0, x0, l, t, c in ((14, 92, 40, 3, 'c'), (24, 60, 74, 5, 'r'), (31, 78, 66, 3, 'y'), (52, 40, 36, 7, 'w'), (56, 84, 60, 4, 'b'), (78, 22, 92, 3, 'm'), (84, 66, 84, 6, 'c'), (104, 48, 44, 4, 'g'), (110, 100, 62, 3, 'r'), (128, 18, 60, 8, 'b'),
                       (133, 88, 78, 4, 'w'), (152, 50, 96, 3, 'r'), (158, 34, 52, 5, 'c'), (178, 82, 70, 6, 'y'), (187, 30, 64, 3, 'b'), (204, 70, 42, 4, 'c'), (211, 44, 88, 3, 'w'), (230, 58, 56, 5, 'r'), (237, 90, 44, 3, 'c')):
    o[y0:y0 + t, x0:x0 + l] = C[c] + (225,)
    k = x0 + int(l * .62); o[y0:y0 + t, k:k + 5] = 0                 # (each one is broken)
    if t > 4: o[y0:y0 + 1, x0 - 7:x0 + l // 2] = C[c] + (170,)
Image.fromarray(o.astype(np.uint8), 'RGBA').save(os.path.join(TEX, 'bars.png')); print('bars', w, 'x', h)
