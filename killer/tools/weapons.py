"""Outis' nine weapons are the user's own pictures (see finished()). They come out of the opening of his golden handle: a weapon lies along x, x = 0 is the opening, + x = away from his hand,
+ y = the side of his knuckles (there is the sharp edge).
Shape and curve are the drawing board for my own effect pictures (draw_fx.py): everything is drawn 8 times as large and then turned into his pixels, so all outlines are clean steps."""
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
# ------------------------------------------------------------------------------------------------ the user's own nine weapons
HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "your_pictures")
def finished(n):
    """weapon n (8e = the whip stretched out) as the user drew it, lying along x: the picture, where its left top corner is (in his pixels, from the opening of the handle), and how many
    of its pixels are one of his (written by cut_weapons.py)"""
    t = json.load(open(os.path.join(HOME, "weapons.json")))[str(n)]; return Image.open(os.path.join(HOME, "weapon_%s.png" % n)).convert("RGBA"), tuple(t["corner"]), t["fine"]
