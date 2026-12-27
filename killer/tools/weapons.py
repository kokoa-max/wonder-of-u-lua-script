"""The nine weapons of Outis: black liquid that comes out of the opening of his handle (the user's picture) and takes a shape.
My own shapes, in the pixel size of his body. A weapon lies along x: x = 0 is the opening of the handle, + x = away from his hand,
+ y = the side of his knuckles (there is the sharp edge), - y = the back of the blade, where the liquid trails.
Everything is drawn 8 times as large and then turned into his pixels, so all outlines are clean steps."""
import math
import numpy as np
from PIL import Image, ImageDraw
SS = 8
TONE = [(7, 7, 12), (14, 14, 24), (24, 25, 42), (40, 43, 72), (70, 78, 124), (118, 132, 188), (182, 198, 238), (244, 248, 255)]      # black liquid with a cold shine
NAMES = {1: "hand axe", 2: "broad blade", 3: "lance", 4: "needle sword", 5: "rapier", 6: "greatsword", 7: "scythe", 8: "straight sword", 9: "longsword"}
def curve(P, n=14, closed=False):
    """a smooth line through all points (Catmull-Rom)"""
    P = [np.array(p, float) for p in P]; m = len(P); O = []
    for i in range(m if closed else m - 1):
        a, b, c, d = (P[(i + k) % m] if closed else P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2))
        for j in range(n): t = j / n; O.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: O.append(P[-1])
    return O
class Shape:
    """a drawing board in weapon coordinates; body = the liquid, edge = lines that shine because they are sharp"""
    def __init__(s, x0, y0, x1, y1): s.o = (x0, y0); s.w, s.h = x1 - x0, y1 - y0; s.body = Image.new("L", (s.w * SS, s.h * SS), 0); s.d = ImageDraw.Draw(s.body); s.sharp = Image.new("L", s.body.size, 0); s.e = ImageDraw.Draw(s.sharp); s.lines = []
    def p(s, q): return ((q[0] - s.o[0]) * SS, (q[1] - s.o[1]) * SS)
    def poly(s, P, smooth=False, cut=False): s.d.polygon([s.p(q) for q in (curve(P, closed=True) if smooth else P)], fill=0 if cut else 255)
    def dot(s, x, y, r, cut=False, sy=1): a, b = s.p((x - r, y - r * sy)), s.p((x + r, y + r * sy)); s.d.ellipse((*a, *b), fill=0 if cut else 255)
    def line(s, P, W, cut=False, n=14):
        """a stream: line through P whose width follows W"""
        C = curve(P, n); w = np.interp(np.linspace(0, 1, len(C)), np.linspace(0, 1, len(W)), W)
        for (a, b, u, v) in zip(C, C[1:], w, w[1:]):
            k = max(1, int(np.hypot(*(b - a)) * 3))
            for j in range(k + 1): q = a + (b - a) * j / k; r = (u + (v - u) * j / k) / 2; s.dot(q[0], q[1], r, cut)
        return C
    def edge(s, P, w=1.3, smooth=True, n=14): s.e.line([s.p(q) for q in (curve(P, n) if smooth else P)], fill=255, width=int(w * SS), joint="curve")
    def drop(s, x, y, r, tail=(0, 0)):
        """a drop that has come loose; tail = where its thin end points"""
        s.dot(x, y, r); s.line([(x, y), (x + tail[0], y + tail[1])], [r * 1.6, .3]) if tail != (0, 0) else None
def back(s, P, tongues, side=0):
    """the back of a blade: tongues of liquid that trail behind and end in a drop. tongues = (place 0-1 along P, height, how far it trails, thickness, size of its drop, gap before the drop)"""
    C = curve(P, 30)
    for u, h, trail, w, r, gap in tongues:
        i = min(int(u * (len(C) - 1)), len(C) - 2); q, t = C[i], C[i + 1] - C[i]; t = t / (np.hypot(*t) or 1); n = np.array((t[1], -t[0]))
        if n[1] > 0 and not side: n = -n
        e = q + n * h - t * trail; s.line([q - n * 2 + t * w * 1.1, q + n * h * .30 + t * w * .25, q + n * h * .72 - t * trail * .38, e], [w * 2.3, w * 1.25, w * .85, .9 if gap else r * 1.2])
        if r: s.dot(*(e - t * gap + n * gap * .12), r)
def wave(s, P, W, side=0):
    """little waves on the back: swellings of different length, so the line never looks straight or like a comb. W = (place, length, height)"""
    C = curve(P, 30)
    for u, l, h in W:
        i = min(int(u * (len(C) - 1)), len(C) - 2); q, t = C[i], C[i + 1] - C[i]; t = t / (np.hypot(*t) or 1); n = np.array((t[1], -t[0]))
        if n[1] > 0 and not side: n = -n
        s.poly(curve([q - t * l * .5, q - t * l * .22 + n * h * .8, q + t * l * .06 + n * h, q + t * l * .30 + n * h * .35, q + t * l * .5]) + [tuple(q - n * 3)])
# ------------------------------------------------------------------------------------------------ the nine shapes
def axe():
    s = Shape(-4, -20, 72, 38)
    s.line([(-2, 0), (14, -1.2), (32, .8), (52, 0)], [3.6, 3.2, 4.2, 5.6])
    s.poly(curve([(56, -3), (61, 4), (66, 13), (69, 22)]) + curve([(69, 22), (60, 29), (47, 32.5), (34, 31), (25, 26)]) + curve([(25, 26), (33, 20), (39, 11), (42, 1), (44, -3)]))
    s.dot(50, 9, 2.6, cut=True); s.edge([(69, 21.5), (60, 28.4), (47, 31.9), (34, 30.4), (25.5, 25.9)], 1.7)
    back(s, [(42, -1.5), (50, -2.5), (57, -2)], [(.92, 12, 13, 3.6, 1.9, 0)]); wave(s, [(6, -1.2), (40, -1.2)], [(.25, 9, 1.6), (.72, 13, 2.2)]); s.lines = [("flow", [(56, 2), (60, 10), (58, 20), (46, 27)], 2.2, .24), ("flow", [(45, 15), (42, 21), (35, 26)], 1.8, .18)]; return s
def broad():
    s = Shape(-4, -24, 70, 22)
    s.line([(-2, 0), (6, 0), (12, .5)], [3.6, 4.6, 9])
    s.poly(curve([(6, -2), (16, -5), (30, -6.5), (44, -8.5), (54, -8)]) + curve([(54, -8), (60, -2), (65, 8)]) + curve([(65, 8), (52, 12.6), (38, 11.2), (22, 7.4), (8, 3)]))
    s.dot(48, -.5, 3, cut=True); s.dot(39.5, -1, 1.8, cut=True); s.edge([(65, 7.7), (52, 12.1), (38, 10.7), (22, 6.9), (11, 3.6)], 1.7)
    back(s, [(12, -4), (30, -6), (54, -8)], [(.93, 11, 13, 3.8, 2, 0)]); wave(s, [(12, -4), (30, -6), (54, -8)], [(.24, 12, 2), (.62, 15, 2.4)]); s.lines = [("flow", [(14, 1.5), (28, 4), (42, 6.5), (56, 6)], 2, .24), ("flow", [(20, -2.5), (32, -3)], 1.6, .16)]; return s
def lance():
    s = Shape(-22, -24, 184, 24)
    s.line([(-2, 0), (8, 0), (16, 0)], [3.6, 5, 9])
    s.poly([(14, -7.5), (60, -5.4), (120, -2.9), (180, 0), (120, 2.9), (60, 5.4), (14, 7.5)])
    for y, l, k in ((-1, 25, 15), (1, 25, 15), (-1, 15, 20), (1, 15, 20)): s.line([(17, y * 4), (17 + 1, y * k * .55), (13 - l * .1, y * k * .85), (12 - l * .62, y * k)], [8, 5.4, 3, .5])      # a splash as hand guard
    s.edge([(16, 7.2), (60, 5.1), (120, 2.6), (179, 0)], 1.2, smooth=False); s.lines = [("twist", 20, 170, 13, 6.4, .2)]; return s
def needle():
    s = Shape(-8, -16, 120, 16)
    s.line([(-2, 0), (8, 0)], [3.6, 3.4]); s.poly([(6, -1.7), (60, -1.1), (116, -.4), (116, .4), (60, 1.1), (6, 1.7)])
    for y in (-1, 1): s.line([(7, 0), (7, y * 5), (5.6, y * 9), (3, y * 11)], [4, 2.8, 2.2, 1.6]); s.dot(2.4, y * 11.4, 1.7)
    for x, r in ((33, 2.5), (62, 2.1), (88, 1.7)): s.dot(x, 0, r, sy=.92); s.line([(x, 0), (x - 7, 0)], [r * 1.5, .8])
    s.edge([(8, 1.0), (116, 0)], .9, smooth=False); return s
def rapier():
    s = Shape(-26, -22, 122, 22)
    s.line([(-2, 0), (8, 0)], [3.6, 4]); s.poly([(6, -2.3), (60, -1.7), (118, 0), (60, 1.7), (6, 2.3)])
    s.line([(9, 0), (9, 7), (4, 13), (-6, 16.5), (-17, 15)], [5, 4.4, 3.6, 2.4, .6]); s.line([(9, 0), (9.5, -6), (5, -11), (-3, -13.5), (-10, -12)], [5, 4, 3, 2, .6])      # two waves that break around his hand
    s.line([(4, 13), (9, 16.5), (16, 16)], [3, 2, .5]); s.line([(5, -11), (10, -14.5), (17, -13.5)], [2.8, 1.9, .5]); s.line([(-6, 16.2), (-3, 19.6), (2, 20)], [2, 1.4, .4])
    s.edge([(8, 1.7), (60, 1.2), (117, 0)], 1.0, smooth=False); return s
def great():
    s = Shape(-6, -48, 226, 32)
    s.line([(-2, 0), (8, 0), (18, 0), (28, 1)], [3.6, 5, 9, 18])
    s.poly(curve([(16, -3), (24, -12), (34, -14), (70, -15), (120, -17), (170, -18.5), (198, -18)]) + curve([(198, -18), (208, -6), (220, 13)]) + curve([(220, 13), (196, 17.5), (150, 17), (90, 15), (40, 13.5), (26, 14.5), (17, 4)]))
    s.poly(curve([(44, -3), (52, -7), (90, -8), (132, -8.6), (146, -4)]) + curve([(146, -4), (132, 1), (90, 1.4), (54, 2), (44, -3)]), cut=True)
    for a, b, w in ((57, 63, 1.8), (76, 71, 2.6), (92, 99, 1.6), (113, 108, 3), (127, 131, 1.7)): s.line([(a, -9.5), ((a + b) / 2 - 1.5, -3.4), (b, 3)], [w * 2.4, w * .8, w * 2.4])      # threads of liquid across the gap
    s.edge([(220, 12.7), (196, 17), (150, 16.5), (90, 14.5), (42, 13.1)], 2)
    B = [(26, -12), (70, -15), (120, -17), (170, -18.5), (198, -18)]
    back(s, B, [(.98, 19, 26, 6.5, 2.7, 0), (.60, 13, 20, 5, 2.1, 0), (.17, 9, 13, 4, 1.7, 0)]); wave(s, B, [(.08, 16, 2.4), (.32, 30, 3.4), (.47, 17, 2.2), (.73, 34, 4), (.88, 15, 2.4)])
    s.lines = [("flow", [(150, -10), (172, -9), (192, -2), (208, 9)], 2.6, .26), ("flow", [(150, 2), (168, 5), (186, 11), (200, 13)], 2.2, .20), ("flow", [(28, -6), (36, 4), (52, 7.5), (80, 8), (118, 8.5), (150, 11)], 2.4, .24), ("flow", [(40, -11), (80, -11.8), (130, -12.6)], 1.6, .14)]; return s
def scythe():
    s = Shape(-6, -30, 204, 108)
    A, B = [], []
    for x in range(0, 169, 6): a = math.sin(x / 11.0) * 2.5 * min(1, x / 14) * min(1, (174 - x) / 16); A.append((x, a)); B.append((x, -a))
    s.line([(-2, 0), (4, 0)], [3.6, 3.6]); s.line(A, [2.6, 3.2, 3.2, 3.2, 3.6], n=6); s.line(B, [2.4, 2.6, 2.6, 2.6, 3], n=6)      # the shaft: two strands wound round each other
    s.poly(curve([(163, -4), (174, -7), (182, -2), (185, 12), (181, 34), (170, 56), (151, 76), (124, 92), (92, 98)]) + curve([(92, 98), (119, 85), (139, 67), (153, 46), (161, 24), (162, 6), (160, 0)]))
    s.edge([(92.6, 97.6), (119, 85.2), (139, 67.4), (153, 46.3), (161.2, 24), (162.4, 8)], 1.8)
    B = [(174, -7), (182, -2), (185, 12), (181, 34), (170, 56), (151, 76), (124, 92), (100, 97)]
    back(s, B, [(.40, 10, 15, 4.8, 2, 0), (.76, 6, 11, 3.2, 1.5, 0)], 1); wave(s, B, [(.16, 24, 3), (.29, 13, 1.8), (.56, 24, 3), (.88, 18, 1.8)], 1); back(s, [(150, -2), (166, -5), (176, -7)], [(.72, 12, 18, 4.6, 2, 0)])
    s.lines = [("flow", [(170, 0), (176, 14), (172, 34), (160, 54), (142, 72), (118, 86)], 2.6, .25), ("flow", [(166, 26), (156, 48), (140, 66)], 1.8, .15)]; return s
def straight():
    s = Shape(-8, -18, 104, 18)
    s.line([(-2, 0), (8, 0)], [3.6, 5]); s.poly(curve([(6, -3), (30, -3.6), (62, -3.9), (86, -3.6)]) + [(100, 0)] + curve([(86, 3.6), (62, 3.9), (30, 3.6), (6, 3)]))
    for y in (-1, 1): s.line([(7, 0), (7.6, y * 5), (10, y * 9.5), (15.5, y * 12.5), (21, y * 12)], [6, 4.4, 3.6, 2.2, .5])      # two wave crests as cross guard
    s.edge([(17, 3.3), (62, 3.5), (86, 3.2), (99.6, 0)], 1.2, smooth=False); s.edge([(86, -3.2), (99.6, 0)], .9, smooth=False)
    back(s, [(24, -3.4), (86, -3.6)], [(.55, 6, 11, 2.4, 1.4, 0)]); wave(s, [(24, -3.4), (86, -3.6)], [(.15, 14, 1.5), (.86, 16, 1.7)]); return s
def long():
    s = Shape(-8, -24, 152, 24)
    s.line([(-2, 0), (6, .2), (12, -.2), (18, 0)], [3.6, 4.2, 3.6, 4.6])
    X = np.arange(20, 141, 2.0); m = lambda x: 5.2 * (1 - max(0, (x - 40) / 104) ** 1.5 * .92); f = lambda x: math.sin((x - 20) / 6.3) * 1.35 * min(1, (x - 20) / 12) * max(0, 1 - max(0, x - 112) / 30)
    s.poly([(18, -4.4)] + [(x, f(x) - m(x)) for x in X] + [(147, 0)] + [(x, f(x) + m(x)) for x in X[::-1]] + [(18, 4.4)])      # a wave runs through the blade
    for y in (-1, 1): s.line([(18, 0), (18.6, y * 7), (17, y * 13), (13, y * 17)], [6, 4.4, 3.2, 2.4]); s.dot(12, y * 17.8, 2.4)
    s.edge([(x, f(x) + m(x) - .45) for x in X[1:]] + [(146.4, 0)], 1.2, smooth=False); return s
MAKE = {1: axe, 2: broad, 3: lance, 4: needle, 5: rapier, 6: great, 7: scythe, 8: straight, 9: long}
