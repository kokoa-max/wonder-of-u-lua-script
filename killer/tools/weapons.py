"""The nine weapons of Outis: black liquid that comes out of the opening of his handle (the user's picture) and takes a shape.
My own shapes, in the pixel size of his body. A weapon lies along x: x = 0 is the opening of the handle, + x = away from his hand,
+ y = the side of his knuckles (there is the sharp edge), - y = the back of the blade, where the liquid trails.
Everything is drawn 8 times as large and then turned into his pixels, so all outlines are clean steps.
THE USER'S OWN WEAPONS: a picture your_pictures/weapon_1.png ... weapon_9.png takes the place of my shape of that number (see OWN)."""
import json, math, os
import numpy as np
from PIL import Image, ImageDraw
SS = 8
TONE = [(8, 8, 11), (16, 16, 21), (27, 28, 35), (45, 47, 57), (79, 82, 97), (128, 133, 152), (190, 196, 214), (246, 248, 255)]      # black liquid steel with a cold shine
NAMES = {1: "lance", 2: "hatchet", 3: "stiletto", 4: "bastard sword", 5: "rapier", 6: "hammer", 7: "greatsword", 8: "whip", 9: "scythe"}      # the user's list, in the user's order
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
    def __init__(s, x0, y0, x1, y1): s.o = (x0, y0); s.w, s.h = x1 - x0, y1 - y0; s.body = Image.new("L", (s.w * SS, s.h * SS), 0); s.d = ImageDraw.Draw(s.body); s.sharp = Image.new("L", s.body.size, 0); s.e = ImageDraw.Draw(s.sharp); s.lines = []; s.pic = None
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
REAR = -20      # the other end of his handle: there a second, smaller part of every weapon comes out
def rear(s, P, W, tip=True): """the part behind his hand"""; s.line(P, W)
def spike(s, x1, w=6, neck=2.6):
    """a slim spike behind the handle: a thin neck, a swelling, a long point"""
    L = x1 - REAR; s.poly(curve([(REAR + 1, -neck / 2), (REAR + L * .10, -neck / 2), (REAR + L * .26, -w / 2), (REAR + L * .50, -w * .24), (x1, 0)]) + curve([(x1, 0), (REAR + L * .50, w * .24), (REAR + L * .26, w / 2), (REAR + L * .10, neck / 2), (REAR + 1, neck / 2)]))
def bar(s, x0, x1, w, rings=()):
    """a straight bar of steel with sharp steps; rings = (place, width) where it is thicker and comes to an edge"""
    s.poly([(x0, -w / 2), (x1, -w / 2), (x1, w / 2), (x0, w / 2)])
    for x, r in rings: s.poly([(x - r * .62, -w / 2), (x, -r / 2), (x + r * .62, -w / 2), (x + r * .62, w / 2), (x, r / 2), (x - r * .62, w / 2)])
def both(s, P): """an outline that is the same above and below"""; s.poly([(x, -y) for x, y in P] + [(x, y) for x, y in P[::-1]])
def lance():      # a jousting lance: a big round cone, a steel rim behind it, a long point at the other end
    s = Shape(-86, -28, 184, 28); bar(s, -2, 12, 4.4)
    N = [(10, 0), (12, 10), (10, 17), (15, 19.4), (22, 18), (60, 12.6), (110, 7), (150, 3), (180, 0)]; both(s, N)
    both(s, [(REAR + 1, 1.6), (-26, 1.8), (-31, 6.6), (-38, 3.4), (-58, 1.5), (-82, 0)])
    s.lines = [("rim", 22, 180), ("cone", [(14, 19), (22, 18), (60, 12.6), (110, 7), (150, 3), (180, 0)])]; return s
def hatchet():      # a bearded hatchet
    s = Shape(-50, -20, 74, 36); bar(s, -2, 60, 3.8, [(12, 6), (34, 5.4)])
    s.poly(curve([(40, -3), (46, -6), (56, -6.4), (63, -3)]) + curve([(63, -3), (66, 8), (71, 20)]) + curve([(71, 20), (60, 27.6), (46, 30), (32, 27)]) + curve([(32, 27), (38, 18), (41, 8), (41, 0)]))
    s.poly([(44, -4), (47, -12), (52, -15), (54, -11), (59, -4)]); both(s, [(58, 2), (64, 2.6), (72, 0)])
    s.edge([(70.6, 20), (60, 27), (46, 29.4), (32.6, 26.6)], 1.9); both(s, [(REAR + 1, 1.6), (-26, 1.8), (-30, 4.4), (-36, 2), (-47, 0)])
    s.lines = [("strokes", .15), ("flow", [(47, 0), (52, 10), (50, 20), (42, 25)], 2, .2)]; return s
def stiletto():      # a real stiletto: a needle with three edges, a short straight guard with a knob at each end
    s = Shape(-62, -16, 138, 16); bar(s, -2, 8, 4); both(s, [(6, 3.6), (12, 3.6), (16, 3.1), (70, 2.0), (134, 0)])
    s.poly([(4, -10), (7.4, -10), (7.8, 10), (3.6, 10)]); s.dot(5.6, -11, 2.5); s.dot(5.6, 11, 2.5)
    both(s, [(REAR + 1, 1.6), (-25, 1.8), (-29, 4.2), (-36, 2), (-58, 0)]); s.lines = [("ridge", 9, 134, 0), ("rim", 14, 134)]; return s
def bastard():      # a bastard sword: a broad blade with straight edges and a short point, a grip long enough for the second hand
    s = Shape(-42, -22, 140, 22); bar(s, -2, 20, 4.6, [(6, 6.2), (13, 6.2)])
    both(s, [(20, 7.2), (26, 8.4), (112, 7.4), (134, 0)])
    s.poly([(17, -17), (21, -18), (22.6, -8), (22.6, 8), (21, 18), (17, 17), (18.4, 7), (18.4, -7)]); both(s, [(REAR + 1, 1.6), (-24, 2), (-29, 6), (-38, 0)])
    s.edge([(112, -6.8), (133.4, 0)], 1.0, smooth=False); s.lines = [("ridge", 23, 114, 0), ("strokes", .17), ("rim", 24, 134)]; return s
def rapier():      # a rapier: long and thin, a straight cross guard and a bow before his fingers
    s = Shape(-46, -26, 134, 26); bar(s, -2, 12, 4.4); both(s, [(10, 3.0), (16, 2.7), (70, 1.9), (130, 0)])
    s.poly([(8.6, -21), (10.4, -22.6), (12.2, -21), (12.8, -4), (12.8, 4), (12.2, 21), (10.4, 22.6), (8.6, 21), (8, 4), (8, -4)])
    s.line([(10, 12), (0, 16), (-12, 15), (-20, 8), (-22, 1)], [2.8, 2.6, 2.4, 2.3, 2.3]); both(s, [(REAR + 1, 1.8), (-25, 4.4), (-31, 2), (-42, 0)])
    s.lines = [("ridge", 14, 130, 0), ("rim", 14, 130)]; return s
def hammer():      # a maul: a heavy block of steel with two faces, held by bands
    s = Shape(-72, -46, 140, 46); bar(s, -2, 96, 4.4, [(10, 7), (44, 6.2), (80, 7.4)]); both(s, [(84, 2.4), (92, 5), (96, 9), (98, 9)])
    s.poly([(95, -14), (92, -20), (90, -36), (93, -40), (127, -40), (130, -36), (128, -20), (125, -14), (125, 14), (128, 20), (130, 36), (127, 40), (93, 40), (90, 36), (92, 20), (95, 14)])
    both(s, [(124, 6), (130, 5), (137, 0)]); both(s, [(REAR + 1, 1.7), (-27, 1.9), (-32, 5.6), (-40, 2.2), (-68, 0)])
    for y in (-1, 1): s.edge([(93.6, y * 39.2), (126.4, y * 39.2)], 1.5, smooth=False)
    s.lines = [("strokes", .15), ("bands", [(-41, -35), (-22, -18), (-3, 3), (18, 22), (35, 41)], 91, 129)]; return s
def great():      # a two-handed sword: a blade as broad as his chest, cross guard, and two parrying hooks in front of it
    s = Shape(-54, -34, 230, 34); bar(s, -2, 24, 5, [(7, 7), (15, 7)])
    both(s, [(24, 6.4), (40, 6.8), (44, 15), (60, 14.6), (130, 13.4), (196, 11), (226, 0)])
    s.poly([(20, -29), (24, -30.6), (27, -28), (28, -7), (28, 7), (27, 28), (24, 30.6), (20, 29), (22, 7), (22, -7)])
    for y in (-1, 1): s.poly([(38, y * 5), (43, y * 12), (39, y * 21), (47, y * 17), (54, y * 13)])
    both(s, [(REAR + 1, 1.8), (-26, 2.2), (-32, 7), (-39, 3), (-50, 0)]); s.edge([(196, -10.4), (225.4, 0)], 1.2, smooth=False)
    s.lines = [("ridge", 30, 206, 0), ("strokes", .20), ("rim", 46, 226)]; return s
RODS, ROD, RING = 9, 26.0, 7.4      # a nine-section whip: nine rods of steel, joined by round rings
def chain(s, way):
    """the whip along a way (a function: how far -> place), from his hand to the dart at its end"""
    C = [np.array(way(u), float) for u in np.linspace(0, 1, 500)]; L = np.concatenate([[0], np.cumsum([np.hypot(*(b - a)) for a, b in zip(C, C[1:])])]); at = lambda l: np.array((np.interp(l, L, [c[0] for c in C]), np.interp(l, L, [c[1] for c in C]))); l = 0.0
    for i in range(RODS):
        a, b = at(l), at(l + ROD); t = (b - a) / np.hypot(*(b - a)); n = np.array((-t[1], t[0])); w = 2.5 - .09 * i
        s.poly([tuple(a - n * w * .62), tuple(a + t * 5 - n * w * .62), tuple(a + t * 8 - n * w), tuple(b - t * 8 - n * w), tuple(b - t * 5 - n * w * .62), tuple(b - n * w * .62), tuple(b + n * w * .62), tuple(b - t * 5 + n * w * .62), tuple(b - t * 8 + n * w), tuple(a + t * 8 + n * w), tuple(a + t * 5 + n * w * .62), tuple(a + n * w * .62)])
        c = at(l + ROD + RING / 2 - .6); s.dot(c[0], c[1], RING / 2 - .1 * i / 2); s.dot(c[0], c[1], RING / 2 - 1.75, cut=True); l += ROD + RING - 1.2
    a = at(l); b = at(l + 6); t = (b - a) / max(1e-6, np.hypot(*(b - a))); n = np.array((-t[1], t[0])); s.poly([tuple(a - n * 1.6), tuple(a + t * 5 - n * 4.6), tuple(a + t * 11 - n * 3), tuple(a + t * 26), tuple(a + t * 11 + n * 3), tuple(a + t * 5 + n * 4.6), tuple(a + n * 1.6)]); s.edge([tuple(a + t * 5 + n * 3.6), tuple(a + t * 25)], 1.0, smooth=False); s.lines = [("strokes", .18)]
WHIP = RODS * (ROD + RING - 1.2)
def whip():
    """as he holds it: it falls out of his hand and lies in a wave behind it"""
    s = Shape(-42, -58, 266, 66); P = curve([(0, 0), (26, 2), (52, 12), (76, 34), (100, 50), (128, 44), (146, 22), (164, -8), (186, -30), (212, -34), (232, -18), (246, 6), (254, 34), (256, 60), (258, 90)], 40); L = np.concatenate([[0], np.cumsum([np.hypot(*(b - a)) for a, b in zip(P, P[1:])])])
    chain(s, lambda u: (np.interp(u * (WHIP + 30), L, [q[0] for q in P]), np.interp(u * (WHIP + 30), L, [q[1] for q in P]))); both(s, [(REAR + 1, 1.6), (-25, 1.8), (-30, 5), (-38, 0)]); return s
def lash():
    """...and as it strikes: stretched out, a last wave runs to its end"""
    s = Shape(-42, -22, 330, 22); W = WHIP + 30; chain(s, lambda u: (u * W * .985, 5 * math.sin(u * 8) * (1 - u) * min(1, u * 5) - 8 * math.exp(-((u - .80) / .08) ** 2))); both(s, [(REAR + 1, 1.6), (-25, 1.8), (-30, 5), (-38, 0)]); return s
def scythe():      # a scythe: a long steel pole with knots, a big blade, a point at each end
    s = Shape(-160, -36, 214, 118); bar(s, -2, 172, 4.4, [(16, 7.4), (62, 7), (108, 7.2), (150, 8.6)]); bar(s, -126, REAR + 2, 4.2, [(-34, 7), (-80, 6.8)]); both(s, [(-122, 2), (-128, 5.4), (-136, 2.4), (-157, 0)])
    s.poly(curve([(158, -4), (164, -8), (178, -9), (190, -3)]) + curve([(190, -3), (193, 14), (189, 38), (177, 62), (156, 85), (126, 102), (88, 110)]) + curve([(88, 110), (120, 92), (141, 72), (155, 49), (161, 26), (161, 6), (156, 0)]))
    s.poly([(168, -7), (176, -17), (180, -33), (186, -16), (192, -5), (186, 0)]); both(s, [(184, 4), (194, 3), (211, 0)])      # its points
    s.edge([(89, 109.2), (120.4, 92.2), (141.4, 72.2), (155.4, 49.2), (161.4, 26), (161.6, 8)], 2)
    s.poly([(188, 40), (199, 48), (184, 52)]); s.poly([(168, 74), (177, 84), (160, 83)])      # two teeth on its back
    s.lines = [("strokes", .10), ("flow", [(174, 0), (184, 14), (180, 36), (167, 58), (147, 78), (120, 95)], 3, .24), ("flow", [(168, 20), (165, 42), (151, 64), (133, 81)], 2, .17), ("flow", [(172, 6), (175, 26), (169, 44)], 1.6, .14)]; return s
MAKE = {1: lance, 2: hatchet, 3: stiletto, 4: bastard, 5: rapier, 6: hammer, 7: great, 8: whip, 9: scythe}
MORE = {"8e": lash}      # another picture of the same weapon
# ------------------------------------------------------------------------------------------------ the user's own nine weapons
HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "your_pictures")
OWN = {}      # number: dict(turn = degrees against the clock until it points to the right, with the end he holds on the left; flip = True: upside down after that, so that the sharp edge is below; size = his pixels for one drawn pixel; hold = (x, y) of the end he holds in the turned picture, None = the middle of its left end)
if os.path.exists(os.path.join(HOME, "weapons.json")): OWN.update({int(k): v for k, v in json.load(open(os.path.join(HOME, "weapons.json"))).items()})      # (written by cut_weapons.py)
def own(n):
    """the user's picture of weapon n as a Shape (body = its outline, pic = the picture itself), or None while there is none"""
    p = os.path.join(HOME, "weapon_%d.png" % n)
    if not os.path.exists(p): return None
    o = dict(turn=0, flip=False, size=1.0, hold=None); o.update(OWN.get(n, {})); im = Image.open(p).convert("RGBA"); im = im.crop(im.getbbox())
    if o["turn"]: im = im.rotate(o["turn"], Image.NEAREST, expand=True)
    if o["flip"]: im = im.transpose(Image.FLIP_TOP_BOTTOM)
    if o["size"] != 1: im = im.resize((max(1, round(im.width * o["size"])), max(1, round(im.height * o["size"]))), 0)
    im = im.crop(im.getbbox()); a = np.asarray(im); on = a[..., 3] > 127; ys = np.nonzero(on[:, :max(2, im.width // 40)].any(1))[0]; hx, hy = o["hold"] or (0, int(round((ys.min() + ys.max()) / 2)))
    s = Shape(-int(hx) - 2, -int(hy) - 2, im.width - int(hx) + 2, im.height - int(hy) + 2); m = np.zeros((s.h, s.w), np.uint8); m[2:2 + im.height, 2:2 + im.width] = on * 255; s.body = Image.fromarray(np.kron(m, np.ones((SS, SS), np.uint8)), "L"); s.d = ImageDraw.Draw(s.body)
    s.pic = np.zeros((s.h, s.w, 4), np.uint8); s.pic[2:2 + im.height, 2:2 + im.width] = a * on[..., None]; return s
def space(s):
    """one pixel of space between the golden handle and each of the two pieces (as the user wants it)"""
    (x0, y0), (x1, y1) = s.p((REAR, -8)), s.p((1, 8)); s.d.rectangle((x0, y0, x1 - 1, y1), fill=0); s.e.rectangle((x0, y0, x1 - 1, y1), fill=0); return s
def make(n): return space(MORE[n]()) if n in MORE else own(n) or space(MAKE[n]())
