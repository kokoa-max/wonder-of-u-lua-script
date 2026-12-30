"""Outis' motorcycle, my own drawing: a heavy black cruiser seen exactly from the side, made of the same black liquid steel as his weapons, no maker's sign on it. The golden handle is plugged into its flank
and feeds it; it is so full of the liquid that it leaks: it runs down over tank, lamp and pipes and drips off everywhere (leak1-4 while it stands, blow1-3 when it drives: then the wind tears it off).
Measures are his pixels: x = forward, y = up from the ground, x = 0 lies between the wheels. Drawn 4 times as fine as the picture, the picture has 2 pixels for each of his.
    bike.py <folder for the pictures> [<preview.png>]"""
import math, os, sys
import cv2
import numpy as np
from PIL import Image, ImageDraw
F, SS = 2, 4; K = F * SS
TONE = [(6, 6, 9), (13, 13, 17), (24, 25, 31), (42, 44, 53), (74, 77, 90), (122, 127, 144), (184, 190, 207), (244, 246, 253)]      # black to cold shine
WHEEL = 41; REAR, FRONT = (-101, WHEEL), (104, WHEEL)
SEAT = (-27, 84)          # here is his hip
GRIP, FARGRIP = (36, 123), (43, 126.4)      # the middle of both grips: that is where his hands are
PEG = (45, 25)            # his near sole stands on it
PLUG, PLUGAIM = (-46, 68), 40               # here the golden handle sticks in its flank, right behind his leg; its opening points this way (degrees, 0 = down, 90 = forward)
def curve(P, n=16, closed=False):
    P = [np.array(p, float) for p in P]; m = len(P); O = []
    for i in range(m if closed else m - 1):
        a, b, c, d = (P[(i + k) % m] if closed else P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2))
        for j in range(n): t = j / n; O.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: O.append(P[-1])
    return O
def arc(c, r, a, b, n=40): return [(c[0] + r * math.cos(math.radians(a + (b - a) * i / n)), c[1] + r * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)]
class Board:
    def __init__(s, x0, y0, x1, y1):
        s.x0, s.y1 = x0, y1; s.w, s.h = int((x1 - x0) * K), int((y1 - y0) * K); s.tone = np.zeros((s.h, s.w), np.float32); s.on = np.zeros((s.h, s.w), bool)
        yy, xx = np.mgrid[0:s.h, 0:s.w]; s.X = (xx + .5) / K + x0; s.Y = y1 - (yy + .5) / K
    def q(s, p): return ((p[0] - s.x0) * K, (s.y1 - p[1]) * K)
    def mask(s, P): im = Image.new('L', (s.w, s.h), 0); ImageDraw.Draw(im).polygon([s.q(p) for p in P], fill=255); return np.asarray(im) > 0
    def put(s, m, t): s.tone[m] = (t[m] if isinstance(t, np.ndarray) else t); s.on |= m
    def over(s, m, t): m = m & s.on; s.tone[m] = (t[m] if isinstance(t, np.ndarray) else t)          # only on what is there already
    def shape(s, P, t, smooth=False, rim=None, wide=.9):
        """a flat piece; rim = tone of its edge line"""
        P = curve(P, closed=True) if smooth else P; m = s.mask(P)
        if rim is not None: s.stroke(list(P) + [P[0]], wide, rim, add=True)
        s.put(m, t)
        return m
    def stroke(s, P, wide, t, add=False, smooth=False, ends=None):
        """a line; wide = its width (or a list that runs along it)"""
        P = curve(P) if smooth else P; im = Image.new('L', (s.w, s.h), 0); d = ImageDraw.Draw(im); n = len(P); W = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(wide)), wide) if isinstance(wide, (list, tuple)) else np.full(n, wide)
        for i in range(n):
            x, y = s.q(P[i]); r = W[i] * K / 2; d.ellipse((x - r, y - r, x + r, y + r), fill=255)
            if i: x2, y2 = s.q(P[i - 1]); d.line((x2, y2, x, y), fill=255, width=max(1, int(W[i] * K)))
        m = np.asarray(im) > 0; (s.put if add else s.over)(m, t); return m
    def pipe(s, P, W, prof, smooth=True, n=18, cap=None):
        """a round tube along P; W = its width along the way; prof = tones across it, from the side the light is on (above, or in front of what stands upright) to the other one"""
        C = np.array(curve(P, n) if smooth else P); W = W if isinstance(W, (list, tuple)) else [W]
        if C[-1][0] - C[0][0] < -abs(C[-1][1] - C[0][1]) * .3: C, W = C[::-1], W[::-1]
        d = np.gradient(C, axis=0); d /= np.maximum(1e-6, np.hypot(d[:, 0], d[:, 1]))[:, None]; N = np.stack([-d[:, 1], d[:, 0]], 1)
        W = np.interp(np.linspace(0, 1, len(C)), np.linspace(0, 1, len(W)), W) if isinstance(W, (list, tuple)) else np.full(len(C), W); k = len(prof)
        for i in range(k):
            u0, u1 = 1 - 2 * i / k, 1 - 2 * (i + 1) / k; A = C + N * (W * u0 / 2)[:, None]; B = C + N * (W * u1 / 2 - .06)[:, None]; s.put(s.mask([tuple(p) for p in A] + [tuple(p) for p in B[::-1]]), prof[i])
    def disc(s, c, r, t, sy=1): m = ((s.X - c[0]) ** 2 + ((s.Y - c[1]) / sy) ** 2) <= r * r; s.put(m, t); return m
    def ring(s, c, r0, r1, t, only=False): d = np.hypot(s.X - c[0], s.Y - c[1]); m = (d >= r0) & (d <= r1); (s.over if only else s.put)(m, t); return m
    def cut(s, m): s.on &= ~m; s.tone[m] = 0
    def picture(s):
        """the finished picture: hard pixels, 8 tones"""
        h, w = s.h // SS, s.w // SS; on = s.on[:h * SS, :w * SS].reshape(h, SS, w, SS); t = np.where(s.on, s.tone, 0)[:h * SS, :w * SS].reshape(h, SS, w, SS); n = on.sum((1, 3)); mean = t.sum((1, 3)) / np.maximum(1, n)
        o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.array(TONE)[np.clip(np.rint(mean), 0, 7).astype(int)]; o[..., 3] = np.where(n >= SS * SS / 2, 255, 0); o[o[..., 3] == 0] = 0; return Image.fromarray(o)
CHROME = [2, 5, 7, 7, 5.6, 4, 1, .4, 1.4, 3, 4.4, 3, 1]      # sky, shine, the dark horizon, the ground's light from below
DULL = [1, 2.4, 3.6, 3, 2, 1, .4, .4, .8, 1.6, 1]
RUBBER = [.4, 1.4, 2, 1.4, .8, .4, 0, 0]
def wheel():
    b = Board(-43, -43, 43, 43); c = (0, 0); r = np.hypot(b.X, b.Y); a = np.degrees(np.arctan2(b.Y, b.X)) % 360
    b.ring(c, 27, WHEEL, .5); b.cut((r > WHEEL - .6) & ((a % 9) < 2.4)); b.over((r > WHEEL - 3) & (((a + r * 2.4) % 9) < 1.6), 1.7)                                       # tyre with its tread
    b.ring(c, 38.4, 39.2, 1.6, True); b.over((r > 33.5) & (r < 35.2) & (((a + 8) % 90) < 34), 2.6); b.over((r > 31.4) & (r < 32.2), 1.5)      # marks on its side (they show that it turns)
    light = 4.6 + 2.6 * np.cos(np.radians(a - 122)) + 1.4 * np.cos(np.radians(2 * a - 40)); b.ring(c, 25.6, 29.4, np.clip(light, 1.2, 7)); b.ring(c, 25.6, 26.5, 1, True); b.ring(c, 29, 29.8, .3, True)
    for i in range(5):                                                                                       # five pairs of spokes
        for k in (-9.5, 9.5):
            w = math.radians(i * 72 + 18 + k); w2 = math.radians(i * 72 + 18 + k * .42); p, q = (26.4 * math.cos(w), 26.4 * math.sin(w)), (7 * math.cos(w2), 7 * math.sin(w2)); n = (-math.sin(w), math.cos(w)); L = lambda e: [(p[0] + n[0] * e, p[1] + n[1] * e), (q[0] + n[0] * e, q[1] + n[1] * e)]
            b.stroke(L(0), 3.6, 1, add=True); b.stroke(L(.9 if k > 0 else -.9), 1.1, 4.6)
    b.ring(c, 9.4, 18.2, 3.4); b.ring(c, 17.3, 18.2, 5.6, True); b.ring(c, 9.4, 10.2, 1, True)                     # the brake disc with its holes
    for i in range(18):
        for rr, off in ((15.4, 0), (12.4, 10)): w = math.radians(i * 20 + off); b.disc((rr * math.cos(w), rr * math.sin(w)), .72, .4)
    b.disc(c, 9.4, 1.4); b.ring(c, 6, 7.2, 4.4, True)
    for i in range(5): w = math.radians(i * 72 + 54); b.disc((7.9 * math.cos(w), 7.9 * math.sin(w)), .9, 5.4)
    b.disc(c, 4.4, 4.6); b.disc((-.9, 1.2), 1.7, 7); return b
def bike():
    b = Board(-156, 0, 150, 154); c = FRONT; r = REAR
    # ---- frame, far things
    b.pipe([(61, 112), (55, 70), (52, 30)], 6, DULL); b.pipe([(54, 26), (10, 17), (-40, 18), (-60, 30), (-96, 41)], 5, DULL); b.shape([(58, 116), (66, 104), (54, 78), (20, 84), (-20, 76), (-30, 60), (-60, 50), (-60, 76), (0, 92)], .4)
    b.pipe([(-100, 41), (-60, 46), (-34, 50)], [7, 9, 12], DULL)                                                 # swing arm
    # ---- rear mudguard, tail
    out, inn = arc(r, 50, 26, 158), arc(r, 37, 158, 26); m = b.shape(out + inn, .7); b.shape(arc(r, 50.2, 60, 176, 40) + arc(r, 44, 176, 60, 40), .7)
    b.stroke(arc(r, 48.2, 74, 150), [.5, 1.6, .6], 4.6); b.stroke(arc(r, 46.4, 84, 140), [.3, .9, .3], 6.4); b.stroke(arc(r, 38, 40, 156), .8, 2.4); b.stroke(arc(r, 42, 100, 150), [.3, 1, .3], 2)
    b.pipe([(-152, 57), (-143, 60)], 7, [1, 5, 7, 4, 1, .6, 2.4, 1], smooth=False); b.stroke([(-152.6, 54), (-152.6, 60)], 1.6, 3)      # its lamp
    b.stroke([(-139, 72), (-147, 77)], 1.8, 3.4, add=True); b.disc((-149, 78), 4.4, 1); b.disc((-149, 78), 3.4, 4.2); b.disc((-150, 79.4), 1.5, 7)
    # ---- shock absorber
    b.pipe([(-60, 84), (-81, 47)], 5.4, CHROME, smooth=False)
    for i in range(8): t = .12 + i * .095; x, y = -60 - 21 * t, 84 - 37 * t; b.stroke([(x - 5, y + 2.2), (x + 5, y - 3.2)], 1.7, .5, add=True); b.stroke([(x - 4.4, y + 2.8), (x + .6, y - .2)], .8, 6)
    b.disc((-60, 84), 3.4, 2); b.disc((-81, 47), 3.8, 3); b.disc((-81.6, 47.8), 1.6, 6.4)
    # ---- engine
    b.shape([(-34, 80), (50, 86), (54, 30), (44, 20), (-24, 19), (-40, 32)], .5, rim=1.4); b.shape([(-2, 84), (44, 86), (44, 74), (-2, 72)], 1.2, rim=2.4)      # block and its head
    b.stroke([(-2, 84.4), (44, 86.4)], 1.3, 5.6); b.stroke([(0, 79), (43, 81)], .7, 2.6)
    for i in range(6): b.disc((2 + i * 8, 84.9 + i * .3), 1.1, 6)
    for i in range(5): b.stroke([(-32, 72 - i * 4), (-5, 74 - i * 4)], 1.5, 2.2 if i % 2 else 3.4)                  # cooling fins
    b.shape([(45, 87), (54, 88), (57, 38), (47, 35)], 1, rim=1); b.pipe([(48.6, 86), (50, 37)], 5, [1.4, 6, 7, 6, 3.6, 1.4, 4, 5, 2], smooth=False); b.stroke([(54, 85), (55.4, 40)], 2, .4)      # the chrome side of the radiator
    for y in (80, 60, 42): b.disc((50 - (80 - y) * -.02, y), .9, .6)
    b.disc((-12, 43), 16.6, .8); b.ring((-12, 43), 14.6, 16.6, np.clip(3.4 + 3.4 * np.cos(np.arctan2(b.Y - 43, b.X + 12) - 2.2), .6, 7)); b.ring((-12, 43), 9.6, 10.6, 2.6, True); b.stroke(arc((-12, 43), 12.6, 95, 165), 1.1, 4.6); b.disc((-12, 43), 5, 2.6); b.disc((-13.2, 44.6), 2.1, 6.6)
    for i in range(6): w = math.radians(i * 60 + 20); b.disc((-12 + 13 * math.cos(w), 43 + 13 * math.sin(w)), .9, 5)
    b.disc((25, 32), 9.4, 1); b.ring((25, 32), 7.8, 9.4, np.clip(3 + 3 * np.cos(np.arctan2(b.Y - 32, b.X - 25) - 2.2), .6, 6.4)); b.disc((24, 33.4), 2.6, 4.4)
    # ---- three pipes and two silencers
    b.pipe([(-16, 31), (-40, 28), (-124, 31)], [7, 12, 15], CHROME); b.shape([(-124, 39), (-129, 38.4), (-131.6, 24), (-124, 23.6)], .4); b.stroke([(-125, 38.4), (-130.6, 37.6), (-132, 24.6)], 1.2, 5)
    for x in (38, 26, 14): b.pipe([(x + 1, 76), (x, 66), (x - 1, 52), (x - 7, 43), (x - 22, 39), (-10, 37)], [7.4, 7.4, 7.2, 7, 7, 8], [1, 4, 7, 6.4, 3.4, .8, .4, 2, 4, 1.4]); b.shape([(x - 4, 78), (x + 6, 78.6), (x + 6, 74), (x - 4, 73.4)], 3, rim=.6); b.stroke([(x - 3.4, 76.8), (x + 5.4, 77.2)], 1, 6.6); b.disc((x + 1, 63), 1.1, .6)
    b.pipe([(4, 38), (-22, 40), (-50, 44), (-132, 47)], [9, 11, 14, 17], CHROME); b.shape([(-131, 56), (-137, 55), (-139.6, 39), (-131, 38.6)], .4); b.stroke([(-132, 55.4), (-138.4, 54.2), (-140, 39.6)], 1.3, 5.4)
    for x in (-62, -104): b.stroke([(x, 53.4 + (-62 - x) * .03), (x - .4, 36.6 + (-62 - x) * .03)], 1.6, 1)
    b.shape([(-46, 53), (-30, 57), (-14, 50), (-26, 47)], 1.4, rim=3.4); b.disc((-31, 52), 1.2, 5.6)
    # ---- side cover, seat
    b.shape([(-52, 78), (-4, 86), (-4, 66), (-16, 58), (-42, 58)], .8, rim=1.6); b.stroke([(-48, 74), (-14, 80), (-7, 80)], [.4, 1.6, .5], 4.4, smooth=True); b.stroke([(-40, 61), (-18, 61), (-8, 68)], .8, 2.2)
    m = b.shape([(-2, 96), (-10, 88), (-24, 82), (-40, 82), (-54, 88), (-61, 97), (-76, 100), (-96, 98), (-104, 93), (-96, 89), (-74, 87), (-56, 78), (-34, 73), (-8, 78), (0, 86)], 1, smooth=True, rim=.4)
    b.stroke([(-6, 90), (-22, 84), (-40, 84), (-52, 89)], [.4, 1.5, 1.7, .5], 3.6, smooth=True); b.stroke([(-62, 96.6), (-76, 98.4), (-94, 96.4)], [.4, 1.5, .4], 3.8, smooth=True); b.stroke([(-8, 81), (-34, 75.6), (-58, 81), (-76, 89.4), (-98, 92)], .7, 2.2, smooth=True)
    # ---- tank
    m = b.shape([(66, 104), (62, 113), (48, 120), (30, 122), (12, 118), (-2, 108), (-9, 96), (-6, 88), (10, 85), (36, 86), (58, 91), (66, 97)], .6, smooth=True, rim=0)
    b.stroke([(-2, 104), (12, 114.4), (30, 118.4), (46, 117), (58, 111)], [.4, 2.4, 3, 2, .5], 4.6, smooth=True); b.stroke([(8, 113.2), (22, 117.4), (38, 118)], [.3, 1.5, .4], 7, smooth=True); b.stroke([(-3, 95), (8, 90), (34, 90), (56, 95)], [.3, 1.1, 1.3, .4], 2.2, smooth=True)
    b.stroke([(4, 100), (22, 105), (44, 104)], [.3, 1, .3], 1.6, smooth=True); b.shape([(24, 121), (36, 121.6), (35, 124.6), (25, 124)], 4, rim=.6); b.stroke([(26, 123.6), (33, 123.9)], .9, 7)
    # ---- front wheel's mudguard, fork, brake
    b.shape(arc(c, 46.6, 50, 146) + arc(c, 38, 146, 60), .7); b.stroke(arc(c, 45, 62, 126), [.4, 1.6, .5], 4.8); b.stroke(arc(c, 43.6, 78, 112), [.3, .9, .3], 6.8); b.stroke(arc(c, 39, 62, 144), .8, 2.4); b.stroke([(134.6, 76.4), (127, 74.6)], 2.6, 6); b.stroke([(134, 75), (127, 73.4)], .9, 2)
    b.shape([(92, 60), (84, 56), (82, 44), (90, 40), (97, 46)], 1, rim=2.6); b.stroke([(86, 54), (85.6, 46)], 1.2, 4.6); b.disc((90, 50), 1.6, 5)                  # brake calliper
    p, q = (57, 128), (104, 41); at = lambda t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t); b.pipe([at(.0), at(.5)], 5.8, [1, 4, 7, 7, 4, 1.4, .4, 2, 4, 1], smooth=False); b.pipe([at(.46), at(.98)], [8.6, 7.4], [.6, 2.4, 5, 3.4, 1.6, .8, .4, .4, 1.6, 2.6, .8], smooth=False)
    b.stroke([(at(.46)[0] - 4.4, at(.46)[1] - 2.4), (at(.46)[0] + 4.4, at(.46)[1] + 2.4)], 1.8, 5.4); b.disc(c, 5.4, 1); b.disc(c, 4, 4.4); b.disc((103, 42.4), 1.7, 7)
    b.shape([(50, 122), (68, 128), (70, 122), (53, 115)], 1, rim=2.8); b.shape([(57, 108), (72, 114), (74, 108), (60, 102)], 1, rim=2.8)                          # the two bridges of the fork
    # ---- two lamps, one beside the other: from the side the far one looks out in front
    for dx, dy, k in ((7, 3.4, .55), (0, 0, 1)):
        x, y = 79 + dx, 111 + dy; m = b.shape(curve([(x - 13, y), (x - 11, y + 5.6), (x - 5, y + 10), (x + 3, y + 11.7), (x + 9, y + 11.8)]) + curve([(x + 9, y - 11.8), (x + 3, y - 11.7), (x - 5, y - 10), (x - 11, y - 5.6), (x - 13, y)]), 0, rim=.4); v = (b.Y - y) / 11.6
        prof = np.interp(-v, np.linspace(-1, 1, len(CHROME)), CHROME) * k + (b.X - x) * .04; b.put(m, np.clip(prof, .2, 7)); b.shape([(x + 8, y + 12.2), (x + 11, y + 11), (x + 13.4, y + 5), (x + 14, y), (x + 13.4, y - 5), (x + 11, y - 11), (x + 8, y - 12.2)], 5.4 * k + .6, rim=1); b.stroke([(x + 8.4, y + 11.4), (x + 8.4, y - 11.4)], 1.3, 1.2); b.stroke([(x + 11.4, y + 7), (x + 12.4, y + 1)], 1.6, 7 * (k > .9) + 5 * (k < .9))
    b.stroke([(74, 97), (70, 106)], 2.6, 2, add=True); b.disc((82, 96), 4, 1); b.disc((82, 96), 3, 4.4); b.disc((81.2, 97.2), 1.3, 7); b.stroke([(74, 98), (79, 96.4)], 1.6, 3.4, add=True)      # indicator
    # ---- handlebar: the far half first, right behind the near one
    X, Y = FARGRIP[0] - GRIP[0], FARGRIP[1] - GRIP[1]
    b.pipe([(61 + X, 124 + Y), (60 + X, 133 + Y), (53 + X, 135 + Y), (46 + X, 127 + Y)], 3.6, DULL); b.pipe([(47 + X, 127 + Y), (26 + X, 119.6 + Y)], 6, RUBBER, smooth=False); b.disc((25.6 + X, 119.4 + Y), 3, 1)
    b.pipe([(61, 124), (59.6, 133), (53, 134.6), (45, 126.4)], 4.2, [1, 4.4, 7, 6, 3, .8, .5, 2.4, 3.6, 1]); b.stroke([(50, 131.6), (43, 131), (31, 126), (22, 124.4)], 1.4, 5.4, add=True, smooth=True); b.pipe([(47, 127), (25, 119.2)], 6.6, RUBBER, smooth=False); b.stroke([(46.4, 130.4), (48.4, 123.6)], 1.8, 5.6, add=True); b.disc((24.6, 119), 3.4, 1.6); b.disc((24, 119.9), 1.2, 5.6)
    b.stroke([(50, 131), (56, 120), (64, 108)], 1.1, 1.4, add=True, smooth=True)
    b.disc((64, 131), 5, 1); b.disc((64, 131), 3.9, 5); b.disc((63, 132.4), 1.6, 7)                                                                              # its clock
    # ---- the peg for his foot
    b.pipe([(34, 24), (54, 22.4)], 3.8, RUBBER, smooth=False); b.stroke([(34, 26.2), (53.6, 24.6)], .9, 4.6); b.stroke([(38, 22), (30, 32)], 2, 3, add=True)
    # ---- the socket in its flank for the golden handle
    b.disc(PLUG, 6.4, 1.2); b.ring(PLUG, 4.9, 6.4, np.clip(3.2 + 3.4 * np.cos(np.arctan2(b.Y - PLUG[1], b.X - PLUG[0]) - 2.2), .6, 7)); b.disc(PLUG, 3.6, 0)
    wet(b, RUNS); return b
# ------------------------------------------------------------------------------------------------ THE LIQUID
def curtain(P, tongues, thick=3.4):
    """the liquid lies along the edge P and hangs down from it in tongues: (where on P 0..1, how long, how wide)"""
    C = np.array(curve(P, 14)); L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(C, axis=0).T))]); L /= L[-1]; o = [([tuple(q) for q in C[::4]] + [tuple(C[-1])], [thick * .5, thick, thick * .8, thick * 1.1, thick, thick * .5], 0)]
    for t, l, w in tongues: x, y = (float(np.interp(t, L, C[:, k])) for k in (0, 1)); o.append(([(x, y), (x - .3, y - l * .45), (x + .2, y - l)], [w * 2.1, w * 1.05, w * .8], w * 1.45))
    return o
# each run: its way, its width along it, and how big the drop at its end is
RUNS = [([(-46, 66), (-47, 58), (-46, 49), (-47.6, 41), (-46.6, 32), (-47, 23)], [12, 8, 4.8, 5, 4, 4.4], 5.6), ([(-50, 65), (-57, 59), (-60, 51), (-59.4, 43)], [8, 5, 3.6, 3], 5), ([(-42, 64), (-35, 57), (-33, 48), (-34, 39), (-32.6, 30), (-33, 22)], [8, 5.6, 3.8, 3.6, 3.2, 3.6], 5), ([(-46, 73), (-46, 60)], [11, 13], 0),
        *curtain([(-66, 53.4), (-88, 54), (-100, 54.6)], [(.2, 13, 3.6), (.55, 7, 3), (.9, 17, 4)], 3.6), *curtain([(-114, 55.6), (-131, 56)], [(.25, 18, 4), (.8, 9, 3.4)], 3.6), *curtain([(-78, 36), (-92, 36.4)], [(.4, 10, 3.4)], 2.6), *curtain([(-106, 37), (-124, 38)], [(.2, 7, 3), (.8, 12, 3.6)], 2.6),
        *curtain([(4, 113), (18, 119.6), (32, 122), (46, 120), (58, 115)], [(.06, 8, 2.8), (.2, 15, 3), (.33, 9, 2.8), (.47, 13, 3.2), (.6, 27, 3.6), (.74, 14, 3), (.93, 32, 3.2)], 5), ([(26, 123), (36, 123.4)], [7, 7], 0),
        *curtain([(69, 118), (78, 122), (89, 122.6)], [(.1, 14, 2.6), (.34, 9, 2.6), (.6, 16, 2.8), (.86, 30, 3.2)], 4.4),
        *curtain([(-86, 89), (-104, 91), (-120, 87), (-131, 78)], [(.08, 9, 2.8), (.3, 17, 3), (.5, 11, 2.8), (.72, 20, 3), (.97, 15, 3)], 4.4), *curtain([(94, 86), (108, 88), (122, 83)], [(.1, 10, 2.6), (.42, 17, 3), (.7, 9, 2.6), (.95, 16, 2.8)], 3.8),
        *curtain([(-2, 85), (14, 86), (32, 87)], [(.1, 14, 2.8), (.4, 7, 2.4), (.66, 11, 2.6), (.92, 18, 2.8)], 2.6), ([(-70, 98), (-84, 98.6), (-85, 90), (-84, 83)], [3, 5, 3.4, 3], 4.4)]
LIGHT = np.array([-.46, .70, .55]) / math.sqrt(.46 ** 2 + .70 ** 2 + .55 ** 2)
def wet(b, runs, drops=(), soft=.62, r=2.5):
    """black liquid on the board: single runs grow together like a real liquid, their edges are round and the light from above glides over them"""
    m = np.zeros((b.h, b.w), bool); shine = np.zeros((b.h, b.w), np.float32)
    def band(C, w, off=0):
        im = Image.new('L', (b.w, b.h), 0); g = ImageDraw.Draw(im); old = None
        for i in range(len(C)):
            if w[i] <= .15: old = None; continue
            x, y = b.q((C[i][0] - off * w[i], C[i][1])); q = w[i] * K / 2; g.ellipse((x - q, y - q, x + q, y + q), fill=255)
            if old: g.line((*old, x, y), fill=255, width=max(1, int(w[i] * K)))
            old = (x, y)
        return im, g
    for j, (P, W, d) in enumerate(runs):
        C = curve(P, 14); u = np.linspace(0, 1, len(C)); w = np.interp(u, np.linspace(0, 1, len(W)), W); im, g = band(C, w)
        if d: x, y = b.q(C[-1]); q = d * K / 2; g.polygon([(x - q * .86, y - q * .2), (x, y - q * 2.5), (x + q * .86, y - q * .2)], fill=255); g.ellipse((x - q, y - q, x + q, y + q), fill=255)      # it gathers in a drop
        m |= np.asarray(im) > 0; f = (np.sin(u * len(C) * .21 + j * 1.9) > -.35) * np.minimum(1, u * 6) * np.minimum(1, (1.02 - u) * 9); lit, g = band(C, np.where((w < 7) & (d > 0), .27 * w * f, 0), .8); lit = lit.point(lambda v: int(v * .47)); g = ImageDraw.Draw(lit)      # a dim cold line on its left side, broken here and there
        if d: x, y = b.q(C[-1]); q = d * K; g.ellipse((x - q * .32, y - q * .28, x - q * .02, y + q * .04), fill=255)
        shine = np.maximum(shine, np.asarray(lit) / 255.)      # (the drop itself shines, the thread above it only a little)
    for x, y, d in drops:
        m |= ((b.X - x) ** 2 + ((b.Y - y) / 1.25) ** 2) <= (d / 2) ** 2; m |= (np.abs(b.X - x) < d * .34 * (1 - (b.Y - y) / (d * 1.5))) & (b.Y > y) & (b.Y < y + d * 1.5)      # drops in the air
        shine[((b.X - x + d * .17) ** 2 + (b.Y - y - d * .12) ** 2) < (d * .15) ** 2] = 1
    m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), soft * K / 2) > .5; d = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5) / K; h = np.sqrt(np.clip(1 - (1 - np.clip(d / r, 0, 1)) ** 2, 0, 1)) * r; h = cv2.GaussianBlur(h.astype(np.float32), (0, 0), .3 * K)
    gy, gx = np.gradient(h * K); n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); k = np.clip(n @ LIGHT, 0, 1); back = np.clip(n @ np.array([.55, -.62, .56]), 0, 1); t = .1 + .6 * k ** 3 + 3.6 * k ** 24 * (d > .4) + 2.6 * back ** 12; t = np.maximum(t, shine * 7 * (d > .25)); b.put(m, np.clip(t, 0, 7)); return m
def ribbon(b, P, W, phase, seed, licks, swing=2.2, long=1.0):
    """the black liquid running along P: it winds, swells and throws licks that travel along with it. phase 0..1 = one round, so the pictures follow each other without a jump"""
    C = np.array(curve(P, 40)); L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(C, axis=0).T))]); u = L / L[-1]; d = np.gradient(C, axis=0); d /= np.maximum(1e-6, np.hypot(d[:, 0], d[:, 1]))[:, None]; N = np.stack([-d[:, 1], d[:, 0]], 1); tau = 2 * math.pi
    calm = np.sin(np.pi * np.clip(u, 0, 1)) ** .7; C = C + N * (swing * calm * np.sin(tau * (u * 2 - phase) + seed))[:, None]; w = np.interp(u, np.linspace(0, 1, len(W)), W) * (1 + .34 * calm * np.sin(tau * (u * 5 - phase * 2) + seed * 1.7))
    A, B = C + N * (w / 2)[:, None], C - N * (w / 2)[:, None]; b.put(b.mask([tuple(q) for q in A] + [tuple(q) for q in B[::-1]]), .3)
    for k in range(licks):                                                                                  # tongues: they leave the band at a flat angle and end in a point
        v = (k + phase) / licks; i = int(np.searchsorted(u, v)); i = min(max(i, 2), len(C) - 3); side = 1 if (k + int(seed)) % 2 else -1; h = math.sin(math.pi * v) ** .6 * long; g = (7 + 6 * ((k * 37 + seed * 13) % 10) / 10) * h
        t, n = d[i], N[i] * side; root = C[i] + n * w[i] * .2; tip = root + t * g * 1.25 + n * g * .72; m1 = root + t * g * .75 + n * g * .12; e = root + t * g * .62 - n * .4; q = curve([tuple(root - t * g * .34), tuple(m1), tuple(tip)]) + curve([tuple(tip), tuple(root + t * g * .72 + n * g * .44), tuple(root + t * g * .1 + n * w[i] * .3), tuple(root - t * g * .3)])
        b.put(b.mask([tuple(z) for z in q] + [tuple(e)]), .3)
    M = C + N * (w * .16)[:, None]
    for k in range(5): a0 = (k + .15 + phase) / 5; j = (u > a0 - .055) & (u < a0 + .055); b.stroke([tuple(z) for z in M[j]], [.2, 1, .2], 3.4) if j.sum() > 3 else None          # a cold shine that runs along
# where it drips from: x, y of the place, how long the thread gets, how thick it is, when its turn is
DRIPS = [(-122, 24, 17, 3.4, .1), (-108, 23, 11, 2.8, .6), (-93, 22.6, 18, 3.8, .35), (-79, 22, 10, 2.8, .85), (-63, 21.6, 15, 3.2, .5), (-47, 21, 18, 4.6, .0), (-33, 20.6, 16, 4, .7), (-19, 19, 11, 3, .25), (-5, 18.4, 16, 3.6, .55), (9, 18, 9, 2.8, .9), (22, 18.6, 16, 4, .15), (36, 20, 10, 2.8, .45), (47, 22, 17, 3.4, .8),
         (-136, 40, 17, 3.2, .3), (-142, 57, 14, 3, .75), (-99, 38, 7, 2.8, .2), (87.6, 90, 19, 3.6, .4), (71, 101, 10, 2.8, .95), (57.6, 81, 13, 3.2, .05), (106, 66, 10, 2.8, .65), (-131.6, 61, 9, 2.8, .1)]
COLLAR = [([(-44, 68.6), (-39.6, 64)], [6, 8], 0), ([(-41, 65), (-44, 59)], [8, 8], 0)]      # it closes round the opening of his handle
def leak(i, n=4):
    """it drips: every thread grows longer, gets thin, lets its drop fall and draws back. i = 0 .. n - 1, then from the beginning"""
    b = Board(-156, -2, 150, 98); runs, drops = [], []
    for x, y, L, w, at in DRIPS:
        p = (i / n + at) % 1
        if p < .7: q = p / .7; l = L * (.25 + .75 * q ** 1.4); runs.append(([(x, y + 1.6), (x + .3, y - l * .5), (x, y - l)], [w * 1.5, w * (1 - .45 * q), w * (.8 - .3 * q)], w * (1.1 + .5 * q)))
        else: q = (p - .7) / .3; l = L * (.75 - .5 * q); runs.append(([(x, y + 1.6), (x, y - l)], [w * 1.5, w * .4], w * .8)); f = y - L - 3 - q * q * 26; drops += [(x, f, w * 1.6)] if f > .5 else []
    wet(b, runs + COLLAR, drops); return b
def blow(i, n=3):
    """it drives: the wind tears the liquid off it, long bands stream out behind"""
    b = Board(-262, -2, -20, 104); f = i / n
    ribbon(b, [(-128, 84), (-150, 86), (-172, 78), (-198, 84), (-226, 77)], [4, 6, 5, 3.4, .4], f, 1, 5, swing=3); ribbon(b, [(-138, 46), (-158, 48), (-180, 41), (-206, 46), (-236, 40)], [5, 6.4, 5.4, 4, .4], f, 3, 6, swing=3)
    ribbon(b, [(-130, 28), (-152, 26), (-176, 30), (-202, 22), (-220, 24)], [4, 5.4, 4.4, 3, .4], f, 5, 5, swing=2.4); ribbon(b, [(-46, 22), (-64, 15), (-90, 14), (-118, 9), (-140, 12)], [3.4, 5, 4.4, 3, .4], f, 2, 4, swing=1.6, long=.7); ribbon(b, [(-144, 62), (-162, 66), (-184, 61), (-204, 65)], [3, 4.4, 3.4, .4], f, 6, 3, swing=2, long=.8); return b
def cut(b, x0=None, x1=None):
    """a part of a board as a picture with 2 empty pixels round it, and where the point (0, 0) of the bike (on the ground between its wheels) lies in it, from its left top corner"""
    im = b.picture(); a = ((x0 if x0 is not None else b.x0) - b.x0) * F; e = (b.w // SS if x1 is None else (x1 - b.x0) * F); q = im.crop((a, 0, e, im.height)).getbbox(); l, t, r, d = a + q[0] // F * F, q[1] // F * F, a + -(-q[2] // F) * F, -(-q[3] // F) * F
    o = Image.new('RGBA', (r - l + 2 * F, d - t + 2 * F), (0, 0, 0, 0)); o.paste(im.crop((l, t, r, d)), (F, F)); return o, ((0 - b.x0) * F - l + F, (b.y1 - 0) * F - t + F)
def paint(out):
    """all pictures of it for the game (at most 512 px wide, so the bike itself is two halves that overlap a little). Gives for each one its size and where the bike's (0, 0) lies in it; a wheel has its axle there"""
    m, w = bike(), wheel(); o = {'bike_r': cut(m, None, 2), 'bike_f': cut(m, -2, None)}; im = w.picture(); o['wheel'] = (im, (im.width / 2, im.height / 2))
    for i in range(4): o['leak%d' % (i + 1)] = cut(leak(i))
    for i in range(3): o['blow%d' % (i + 1)] = cut(blow(i))
    for n, (im, at) in o.items(): assert im.width <= 512 and im.height <= 512, (n, im.size); im.save(os.path.join(out, n + '.png'))
    return {n: dict(w=im.width, h=im.height, at=tuple(at), fine=F) for n, (im, at) in o.items()}
if __name__ == '__main__': print(paint(sys.argv[1]))
