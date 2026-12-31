"""SAIKAI: the clone of Outis, made of the black liquid of his handle. Every piece of it is the user's own picture of that piece of him, cast in the liquid: black and wet, the folds of the suit only just to be seen, a cold line of
light along its edges, a few bright wet spots. So it is as big as he is, bends in the same joints, and the script can copy each piece of him one to one (src/9a_clone.lua turns it over).
It has far fewer pieces than he has, ten in all: a head, one trunk for all views, and two for each arm and leg. Its hands are one with its forearms, its legs end in drops of the liquid instead of shoes (so they stand on
the ground whichever way it leans), and there are no corners at knees and elbows (its limbs are round there) and no shoulder pads. For its weapons there are four shapes of the liquid, a blade, an axe, a whip and a scythe:
the script draws them out to the size of the weapon he holds just now.
Usage: python clone.py <textures> [sheet.png]"""
import math, os, sys
import numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig, views
views.add(); P, BIG = rig.P, rig.BIG
DEEP, BLACK, DARK, MID, COLD, SHINE = (3, 3, 8), (11, 12, 20), (22, 25, 39), (44, 52, 82), (98, 120, 180), (226, 236, 255); TONES = np.array([DEEP, BLACK, DARK, MID, COLD, SHINE], np.uint8)
# piece of the clone: (the user's picture it is made of; another one that is joined to it: which, and where its left top corner lies; round places [x, y, radius] added to its outline; how far it grows to the left, right and
# down so that they fit), all in his pixels. FAR ones are a little darker
PIECES = {
    'c_head': ('head', None, (), (0, 0, 0)), 'c_trunk': ('half', None, (), (0, 0, 0)),
    'c_arm': ('arm', None, ((10, 9.5, 8.4), (10, 36, 7.2)), (0, 0, 0)), 'c_fore': ('fore', ('hand', 3, 45), ((9, 9, 7.2), (10, 46, 5.0)), (0, 3, 15)),
    'c_thigh': ('thigh', None, ((11, 11, 10.4), (9, 62, 8.4)), (0, 0, 0)), 'c_shin': ('shin', None, ((10, 9, 8.4), (8, 77, 9.6), (9, 70, 7.4)), (3, 2, 10))}
FAR = {'c_arm_far': 'c_arm', 'c_fore_far': 'c_fore', 'c_thigh_far': 'c_thigh', 'c_shin_far': 'c_shin'}
def liquid(im, fine, rounds=(), far=False, seed=0):
    """the picture cast in black liquid"""
    a = np.array(im.convert('RGBA')).astype(np.float32); h, w = a.shape[:2]; inside = a[..., 3] > 100; lum = np.where(inside, (a[..., 0] * .30 + a[..., 1] * .59 + a[..., 2] * .11) / 255, 0)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); cell = lambda v: np.floor(v / fine) + .5
    for cx, cy, r in rounds: inside |= np.hypot(cell(x) - cx, cell(y) - cy) < r
    # everything is worked out for his own big pixels, so that it stays as chunky as his drawing
    sm = lambda m: cv2.resize(m.astype(np.float32), (w // fine, h // fine), interpolation=cv2.INTER_AREA); m = (sm(inside) >= .5); L = sm(lum); H, W = m.shape
    pad = np.pad(m, 2).astype(np.uint8); d = cv2.distanceTransform(pad, cv2.DIST_L2, 5)[2:-2, 2:-2]; R = 5.0; z = np.sqrt(np.clip(1 - (1 - np.clip(d / R, 0, 1)) ** 2, 0, 1)) * R; z = cv2.GaussianBlur(z, (0, 0), 1.0)
    gx, gy = cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=3) / 8; n = np.dstack([-gx * 1.6, -gy * 1.6, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    def shine(lx, ly, lz, power): v = np.array([lx, ly, lz + 1.0]); v = v / np.linalg.norm(v); return np.clip((n * v).sum(2), 0, 1) ** power
    base = np.clip(L, 0, 1); near = cv2.GaussianBlur(base, (0, 0), 2.0); fold = np.clip(base - near, -.3, .3)                 # (his folds, strands and seams, not how light the cloth is)
    t = np.full((H, W), 1.0, np.float32) + fold * 5.0 + np.clip(base - .55, 0, .45) * 1.6                                    # white things of his (shirt, gloves, skin) are a shade lighter
    edge = lambda dx, dy: m & ~np.roll(np.pad(m, 1), (dy, dx), (0, 1))[1:-1, 1:-1]
    back, front, top = edge(1, 0), edge(-1, 0), edge(0, 1)
    # the light runs down in him like in something wet: a broken bright band inside of his back edge, a dim one near his front edge
    r = np.random.default_rng(seed); flow = cv2.GaussianBlur(r.normal(0, 1, (H + 40, W + 40)).astype(np.float32), (0, 0), sigmaX=1.5, sigmaY=5.5)[20:-20, 20:-20]; flow = flow / (flow.std() + 1e-6)
    lit, dim = shine(-.80, -.30, .35, 7), shine(.85, .05, .25, 8); lit = np.where(d > 1.3, lit, 0); dim = np.where(d > 1.3, dim, 0)
    t += np.clip(lit - .42, 0, 1) * 4.6 * np.clip(.72 + .62 * flow, 0, 1.5) + np.clip(dim - .45, 0, 1) * 2.6 * np.clip(.55 + .5 * flow, 0, 1.2)
    t = np.where(back, np.maximum(t, 3.0), t); t = np.where(top, np.maximum(t, 3.0), t); t = np.where(front & ~back, np.maximum(t, 2.0), t)
    ok = np.argwhere(m & (d > 1.4) & (d < 3.4) & (gx > .1)); 
    for k in range(max(1, int(m.sum() / 420))):                                                                             # the wet spots: short, two or three pixels high, one of them white
        if not len(ok): break
        cy, cx = ok[r.integers(len(ok))]
        for j in range(int(r.integers(2, 5))):
            if cy + j < H and m[cy + j, cx]: t[cy + j, cx] = 5.4 if j == 1 else 4.2
    if far: t -= .75
    q = np.clip(np.floor(t), 0, 5).astype(int); o = np.zeros((H, W, 4), np.uint8); o[..., :3] = TONES[q]; o[..., 3] = m * 255
    return Image.fromarray(o).resize((w, h), Image.NEAREST)
def curve(P, n=14):
    P = [np.array(q, float) for q in P]; m = len(P); O = []
    for i in range(m - 1):
        a, b, c, d = (P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2))
        for j in range(n): t = j / n; O.append(tuple(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return O + [tuple(P[-1])]
def shape(x0, y0, x1, y1, fine, draw, seed):
    """one of its weapons: x along it from the opening of the handle, y to its sharp side, in his pixels; draw(poly, line, dot) fills it in"""
    Z = 8; W, H = x1 - x0, y1 - y0; m = np.zeros((H * Z, W * Z), np.uint8); q = lambda p: (int(round((p[0] - x0) * Z)), int(round((p[1] - y0) * Z)))
    def poly(P, on=255): cv2.fillPoly(m, [np.int32([q(p) for p in P])], on)
    def line(P, ws):
        ws = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(ws)), ws)
        for i in range(len(P)):
            cv2.circle(m, q(P[i]), max(1, int(ws[i] * Z / 2)), 255, -1)
            if i: cv2.line(m, q(P[i - 1]), q(P[i]), 255, max(1, int(ws[i] * Z)))
    def dot(x, y, r, ry=None): cv2.ellipse(m, q((x, y)), (int(r * Z), int((ry or r) * Z)), 0, 0, 360, 255, -1)
    draw(poly, line, dot); on = cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA) > 110; o = np.zeros((H, W, 4), np.uint8); o[on] = (60, 60, 60, 255)
    im = Image.fromarray(o, 'RGBA').resize((W * fine, H * fine), Image.NEAREST); return liquid(im, fine, (), False, seed)
def drops(line, dot, L):
    """threads of the liquid that hang down from its edge, each with a drop at its end: (x, y, how long, how thick)"""
    for x, y, l, w in L: line([(x, y - 2), (x + .4, y + l * .6), (x + .2, y + l)], (w * 1.7, w * .7, w)); dot(x + .2, y + l, w * .85)
def blade(poly, line, dot):
    poly([(-39, 0), (-31, -5), (-24, 0), (-31, 5)]); line([(-26, 0), (6, 0)], (3.2, 3.6)); poly([(2, 0), (8, -11), (13, 0), (8, 11)])
    poly([(9, -16), *curve([(14, -17), (50, -12.5), (100, -7), (140, -2.6), (159, 0)]), *curve([(159, 0), (140, 3.4), (100, 7.6), (50, 12.2), (14, 16)]), (9, 14)]); drops(line, dot, ((30, 14, 5, 2.6), (62, 11, 7, 3), (88, 9, 4, 2.4), (118, 6, 6, 2.4)))
def axe(poly, line, dot):
    poly([(-59, 0), (-50, -5), (-42, 0), (-50, 5)]); line([(-46, 0), (92, 0)], (3.4, 5, 5.4)); poly([(2, 0), (8, -6), (15, 0), (8, 6)])
    poly([(66, 3), *curve([(66, 6), (61, 22), (50, 34), (40, 40)]), *curve([(40, 40), (60, 47), (82, 48), (97, 43)]), *curve([(97, 43), (92, 26), (91, 10)]), (91, 2)])                                                              # the blade, to its sharp side
    poly([(68, -2), (67, -14), (60, -19), (61, -45), (66, -49), (93, -49), (98, -45), (97, -19), (90, -14), (90, -2)]); drops(line, dot, ((52, 44, 4, 2.6), (72, 47, 2.5, 2.4)))                                               # the heavy block on its back
def whip(poly, line, dot):
    poly([(-47, 0), (-36, -6), (-26, 0), (-36, 6)]); line([(-30, 0), (36, 0)], (3.4, 4.6)); P = [(36 + k * 6.2, 5.2 * math.sin(k * .62) * min(1, k / 6)) for k in range(50)]; line(P, (6.4, 5.4, 4.6, 3.6)); poly([(336, -1), (343, -7), (360, 0), (343, 7)])
    for k in range(5, 48, 7): dot(P[k][0], P[k][1], 5.4, 4.6)
    drops(line, dot, ((74, 3, 6, 2.2), (152, 4, 5, 2), (238, 3, 6, 2)))
def scythe(poly, line, dot):
    line(curve([(-177, 0), (-150, 1), (-118, -4), (-84, 6), (-50, -2), (-20, 0), (20, 0), (52, 5), (80, -5), (112, 0), (146, 0)]), (2.4, 5, 5.4, 5, 5.6, 6)); poly([(140, -4), (166, 0), (140, 4)])
    poly(curve([(132, -41), (143, -18), (148, 16), (142, 62), (127, 108), (108, 142), (89, 162)]) + curve([(89, 162), (104, 122), (113, 82), (114, 44), (108, 12), (106, -8), (120, -18), (128, -30), (132, -41)]))
    line(curve([(48, 4), (44, -14), (32, -22), (18, -20)]), (5, 4, 1.6)); drops(line, dot, ((-96, 5, 7, 2.6), (-36, 2, 5, 2.2), (70, 0, 7, 2.6)))
ARMS = {'c_blade': (-40, -20, 160, 20, 2, blade, 61), 'c_axe': (-60, -50, 100, 52, 2, axe, 62), 'c_whip': (-48, -14, 362, 14, 1, whip, 63), 'c_scythe': (-178, -42, 168, 164, 1, scythe, 64)}
def pictures(T):
    """(name, picture, { at = where its joint lies in the picture, fine = so many of its pixels are one of his })"""
    def one(k, far, seed):
        src, more, rounds, (l, r, d) = PIECES[k]; q = P[src]; f = int(q.get('fine', BIG)); im = Image.open(os.path.join(T, src + '.png')).convert('RGBA'); o = Image.new('RGBA', (im.width + (l + r) * f, im.height + d * f), (0, 0, 0, 0)); o.alpha_composite(im, (l * f, 0))
        if more: h = Image.open(os.path.join(T, more[0] + '.png')).convert('RGBA'); assert int(P[more[0]].get('fine', BIG)) == f; o.alpha_composite(h, ((more[1] + l) * f, more[2] * f))
        return liquid(o, f, [(x + l, y, z) for x, y, z in rounds], far, seed), dict(at=((q['at'][0] + l) * f, q['at'][1] * f), fine=f)
    for i, k in enumerate(PIECES): yield (k, *one(k, False, 5 + i))
    for i, (k, own) in enumerate(FAR.items()): yield (k, *one(own, True, 40 + i))
    for k, (x0, y0, x1, y1, f, draw, seed) in ARMS.items(): yield k, shape(x0, y0, x1, y1, f, draw, seed), dict(at=(-x0 * f, -y0 * f), fine=f)
def main():
    T = sys.argv[1]; L = list(pictures(T))
    for k, im, q in L: im.save(os.path.join(T if len(sys.argv) < 4 else sys.argv[3], k + '.png'))
    print(len(L), 'pictures', {k: im.size for k, im, q in L})
    if len(sys.argv) > 2:
        o = Image.new('RGBA', (1500, 900), (125, 123, 118, 255)); x, y, tall = 10, 10, 0
        for k, im, q in L:
            f = q['fine']; z = 3 if k not in ARMS else 2; s = im.resize((im.width * z // f, im.height * z // f), Image.NEAREST)
            if x + s.width > 1490: x, y, tall = 10, y + tall + 10, 0
            o.alpha_composite(s, (x, y)); x += s.width + 12; tall = max(tall, s.height)
        o.convert('RGB').save(sys.argv[2])
if __name__ == '__main__': main()
