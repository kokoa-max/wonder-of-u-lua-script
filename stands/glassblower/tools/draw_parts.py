"""GLASSBLOWER's body parts: a stand of green bottle glass, black iron and a furnace. Original design, drawn here pixel by pixel."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint import *
RAMP.update({
    'glass':   [(4, 20, 16), (8, 44, 34), (16, 82, 56), (38, 130, 82), (94, 184, 120), (178, 232, 176), (246, 255, 244)],
    'amber':   [(50, 14, 4), (110, 40, 8), (176, 84, 14), (226, 140, 34), (252, 198, 90), (255, 238, 176), (255, 255, 238)],
    'ember':   [(60, 6, 4), (140, 20, 6), (220, 62, 10), (255, 122, 24), (255, 190, 70), (255, 240, 170), (255, 255, 240)],
    'iron':    [(6, 6, 9), (18, 18, 24), (36, 36, 46), (62, 62, 76), (104, 104, 120), (170, 172, 186), (240, 244, 250)],
    'leather': [(18, 8, 6), (46, 22, 14), (84, 44, 26), (128, 74, 42), (176, 116, 70), (222, 172, 120)],
})
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', '')
def save(n, p, **k): p.image(**k).save(OUT + n + '.png')
def union(*d): return np.minimum.reduce(d)
def tube(p, T): return union(*[p.cap(a[0], a[1], a[2], b[0], b[1], b[2]) for a, b in zip(T[:-1], T[1:])])
def glass(p, d, rnd, seed, ang=72, col='glass', base=.33, **k): return p.plate(d, col, rnd, base=base, light=.94, shine=.8, folds=p.crease(ang, 3.4, 15, .10, seed), edge=.16, shade=.42, **k)
def iron(p, d, rnd, seed, ang=20, base=.34, **k): return p.plate(d, 'iron', rnd, base=base, light=.88, shine=.5, folds=p.crease(ang, 1.9, 7, .13, seed), shade=.38, **k)
def line(p, pts, w=1.1, v=.95, col='glass'): p.plate(p.curve(pts, w), col, .6, base=v, light=.05, shine=0, edge=0, shade=1, inside=True)
def twist(p, G, y0, y1, step, rise, w=1.7, col='amber', v=.50):         # threads of amber glass turned round a limb
    y = y0
    while y < y1:
        p.plate(p.poly([(-1, y + rise), (p.w + 1, y - rise), (p.w + 1, y - rise + w), (-1, y + rise + w)]), col, 1.0, base=v, light=.6, shine=.5, edge=.05, shade=.74, inside=True, clip=G); y += step

# HEAD: one drop of glass whose tail was pulled out thin and curls up behind; an iron furnace door for a face
def head():
    p = Part(62, 44)
    iron(p, p.cap(36, 34, 4.8, 34.6, 42.6, 5.6), 4, 3)
    for y in (37.4, 40.8): line(p, [(29, y), (41, y - .8)], .9, .06, 'iron')
    drop = union(p.ell(37.5, 20.5, 13.4, 14.2), tube(p, [(32, 15, 9.4), (25, 10, 6.6), (18, 7.4, 4.7), (11.4, 8, 3.4), (6.4, 11.4, 2.5), (4.6, 16.2, 1.9), (7.0, 19.8, 1.4), (10.4, 18.8, 1.0)]))
    glass(p, drop, 9, 7, 30)
    p.plate(p.ell(33.6, 23, 6.6, 7.6, 14), 'ember', 6, base=.34, light=.5, shine=0, folds=p.crease(100, 2.2, 7, .22, 11), edge=0, shade=1, inside=True)
    p.plate(p.ell(34.6, 24.6, 3.2, 4.4, 14), 'ember', 3, base=.70, light=.4, shine=0, folds=p.crease(100, 1.8, 6, .14, 13), edge=0, shade=1, inside=True)
    line(p, [(27.4, 13.6), (30.6, 10.2), (34.6, 8.6)], 1.6, .98); line(p, [(26.4, 18), (26.6, 20.4)], 1.2, .86); line(p, [(20, 5.6), (14, 5.4)], 1.1, .86); line(p, [(30, 32.4), (35, 33.6)], 1.1, .66)
    door = p.poly([(41.4, 7.6), (48.6, 9.4), (53, 16), (53.2, 26), (49.6, 33.6), (42.2, 35), (39.4, 27.4), (39.2, 15)], .2)
    iron(p, door, 4, 17, 80, base=.38)
    for y, x0, x1, v in ((16, 43, 52, .84), (17, 42, 52, .96), (18, 43, 51, .62), (22, 43, 52, .50), (25, 43, 52, .44), (28, 43, 51, .36)): p.dots([(x, y) for x in range(x0, x1)], 'ember', v)
    p.dots([(47, 17), (48, 17)], 'ember', 1.0)
    for x, y in ((42, 11), (48, 12), (42, 32), (48, 31)): p.dots([(x, y)], 'iron', .92); p.dots([(x + 1, y + 1)], 'iron', .02)
    save('g_head', p)

# CHEST: a flask in iron hoops, with the furnace door open at its front
def chest():
    p = Part(50, 44)
    G = p.poly([(7, 9), (17, 4.6), (33, 3.6), (43.6, 9), (47, 19), (43, 29), (35, 36.4), (33, 42.4), (16.6, 42.4), (15.4, 37), (7.4, 30), (3, 19)], .3)
    glass(p, G, 12, 21, 60)
    line(p, [(8, 19), (9.4, 13), (13.6, 9.4)], 1.8, .98); line(p, [(8.8, 23), (10.4, 27)], 1.3, .80); line(p, [(37, 33), (42.6, 26.6)], 1.3, .66)
    for i, (y0, y1, dip) in enumerate(((6.4, 9.4, 3.0), (29.6, 32.8, 3.4))):
        iron(p, p.poly([(0, y0), (14, y0 + dip), (32, y0 + dip), (50, y0), (50, y1), (32, y1 + dip), (14, y1 + dip), (0, y1)]), 1.9, 23 + i, 5, inside=True, clip=G)
    iron(p, p.poly([(13.6, 38.2), (36, 38.2), (35, 43.4), (14.6, 43.4)]), 2.4, 27, 4)
    iron(p, p.ell(31, 21, 11.2, 11.2), 4.4, 29, 40, base=.42)
    p.plate(p.ell(31, 21, 8, 8), 'ember', 7, base=.40, light=.5, shine=0, folds=p.crease(64, 2.4, 7, .24, 31), edge=.2, shade=.5); p.plate(p.ell(30.6, 22.4, 4.6, 4.4), 'ember', 4, base=.78, light=.4, shine=0, folds=p.crease(70, 1.8, 5, .16, 33), edge=0, shade=1)
    for x in (27, 31, 35): line(p, [(x + .5, 12.6), (x + .5, 29.4)], 1.2, .10, 'iron')
    for a in range(0, 360, 60): c, n = np.cos(np.radians(a + 20)), np.sin(np.radians(a + 20)); p.dots([(int(31 + 9.6 * c), int(21 + 9.6 * n))], 'iron', .95)
    save('g_chest', p)

# MIDDLE: the thin neck of the flask, wound with threads of amber
def mid():
    p = Part(32, 28); G = p.poly([(8, .6), (24, .6), (21.4, 8), (20.6, 14), (22, 20), (25.4, 27.4), (6.6, 27.4), (10, 20), (11.4, 14), (10.6, 8)], .3)
    glass(p, G, 7, 41, 80); twist(p, G, 1, 27, 5.2, 3.0); line(p, [(12.4, 6), (13, 13), (11.8, 20)], 1.1, .92)
    save('g_mid', p)

# HIPS: an iron pan with the belt of its apron, a drop of hot glass for a buckle
def hips():
    p = Part(38, 28)
    iron(p, p.poly([(7, 3), (31, 3), (34.6, 10), (31, 21), (23, 27), (14.4, 27), (7, 21), (3.4, 10)], .3), 8, 51, 60, base=.36)
    for x0, x1, y in ((9, 15, 23.4), (23, 29, 23.4)): line(p, [(x0, y - 4), (x1, y)], 1.0, .05, 'iron')
    p.plate(p.poly([(3.4, 3), (34.6, 3), (35.6, 9.4), (2.4, 9.4)]), 'leather', 3, base=.42, light=.8, shine=.25, folds=p.crease(3, 2.0, 9, .16, 53), shade=.38)
    p.dots([(x, 4) for x in range(5, 34, 3)], 'leather', .95)
    iron(p, p.ell(24, 7, 6.2, 6.0), 2.6, 55); p.plate(p.ell(24, 7, 4.0, 4.0), 'ember', 3.4, base=.52, light=.7, shine=.6, edge=.12, shade=.6)
    save('g_hips', p)

# SHOULDER: a bull's-eye, the round pane that a glassblower spins out, with the scar of the rod in its middle
def roundel():
    p = Part(36, 36); r = np.hypot(p.x - 18, p.y - 18); a = np.arctan2(p.y - 18, p.x - 18)
    p.plate(p.ell(18, 18, 15.6, 15.6), 'amber', 9, base=.42, light=.86, shine=.5, folds=.15 * np.cos(r * 1.55 + .8 * np.sin(a * 2)) + p.crease(45, 3, 9, .06, 61), edge=.2)
    iron(p, np.abs(p.ell(18, 18, 14.8, 14.8)) - 1.7, 1.7, 63, 30)
    p.plate(p.ell(18, 18, 4.2, 4.2), 'glass', 3.8, base=.40, light=.95, shine=.9, edge=.14, shade=.40)
    line(p, [(9, 13), (12, 9.4), (15.4, 7.8)], 1.5, .98, 'amber')
    save('g_round', p)

# ARMS: thin blown glass between iron collars; the hands in thick leather gloves
def uarm():
    p = Part(25, 38)
    glass(p, p.poly([(6.4, 6), (9.4, 2), (16, 2), (19.4, 7), (20, 14), (17.4, 24), (15.8, 35), (9.6, 35), (8, 24), (5.4, 14)], .4), 7, 71, 78); line(p, [(8.4, 8), (8, 14), (9.8, 22)], 1.4, .95); line(p, [(16.4, 21), (17.6, 15)], 1.0, .62)
    iron(p, p.poly([(7.2, 28.6), (18.2, 27.6), (18.4, 33.2), (7.6, 34.4)], .3), 2.6, 73)
    save('g_uarm', p)
def farm():
    p = Part(30, 60); G = p.poly([(8, 6), (12, 2), (18.6, 2), (22.4, 7), (22, 17), (19.6, 28), (19, 38), (11, 38), (10, 28), (7.4, 16)], .3)
    glass(p, G, 7, 81, 80); twist(p, G, 7, 34, 6.0, 3.4); line(p, [(10.4, 9), (10.4, 17), (12, 26)], 1.3, .95)
    iron(p, p.ell(15, 6.6, 6.0, 5.4), 4, 83)
    p.plate(p.poly([(7.4, 33.4), (22.4, 32.2), (24.6, 40.6), (6.4, 42)], .3), 'leather', 3.6, base=.44, light=.86, shine=.25, folds=p.crease(84, 2.2, 7, .18, 85), shade=.38)
    p.dots([(x, 34) for x in range(9, 22, 3)], 'leather', .97)
    p.plate(p.poly([(6.4, 41.6), (21.6, 39.8), (26.6, 45.6), (25.8, 54.0), (21.6, 58.4), (8.4, 58.8), (4.6, 53.4), (4.4, 46.4)], .3), 'leather', 6, base=.40, light=.92, shine=.25, folds=p.crease(76, 2.6, 9, .16, 87), shade=.36)
    for x in (9.4, 13.8, 18.2): line(p, [(x + .4, 50.6), (x, 59)], 1.0, .06, 'leather')
    for x in (7, 11.6, 16, 20.6): p.dots([(int(x), 49), (int(x) + 1, 49)], 'leather', .98)
    p.plate(p.poly([(17.4, 42.0), (24.6, 43.4), (27.6, 48.4), (24.4, 52.6), (19.0, 50.0), (16.4, 46.0)], .2), 'leather', 3, base=.50, light=.9, shine=.25, folds=p.crease(50, 2, 6, .10, 89), shade=.40)
    save('g_farm', p)

# LEGS: the same glass, an iron ball for a knee, iron clogs with a turned-up toe
def legs():
    p = Part(29, 50)
    glass(p, p.poly([(6, 8), (10, 2.4), (18.6, 2), (23, 8), (24, 17), (20.6, 31), (18.6, 47), (11, 47), (9, 32), (5, 18)], .4), 8, 91, 80); line(p, [(8.6, 9), (8, 17), (10.6, 29)], 1.6, .96); line(p, [(20, 26), (21.4, 18)], 1.1, .62)
    iron(p, p.poly([(5.2, 7.6), (23.6, 5.8), (24.4, 11), (5, 13)], .3), 2.6, 93)
    save('g_thigh', p)
    p = Part(26, 56); G = p.poly([(7, 8), (18.8, 8), (20.4, 18), (17, 34), (16, 53), (10, 53), (9, 34), (5.6, 19)], .3)
    glass(p, G, 7, 101, 82); twist(p, G, 24, 50, 6.4, 2.8); line(p, [(8.8, 16), (9.2, 24), (10.8, 34)], 1.3, .95)
    iron(p, p.ell(13, 9, 7.6, 7.4), 6, 103, 40, base=.40); p.plate(p.ell(14.4, 9.4, 2.4, 2.4), 'ember', 2.2, base=.62, light=.6, shine=.4, edge=.1, shade=.5)
    iron(p, p.poly([(8, 47.4), (18, 47.4), (18.8, 53.6), (7.4, 53.6)], .2), 2.2, 105)
    save('g_shin', p)
    p = Part(42, 23)
    iron(p, p.poly([(8, 2), (19.4, 1.6), (22.4, 8), (30.6, 11.4), (36.4, 10.8), (39.6, 5.4), (41, 9), (39.4, 16), (34.4, 21), (6.4, 21), (5, 10)], .3), 6, 111, 24, base=.38)
    p.plate(p.poly([(5, 17.8), (37, 17.8), (34.2, 21.6), (6, 21.6)]), 'leather', 1.8, base=.34, light=.6, shine=.1, shade=.45); line(p, [(9, 14.4), (29, 14.8)], 1.0, .56, 'ember')
    save('g_boot', p)

# THE APRON: long torn strips of leather, scorched at the ends
def strips():
    for k, (w, seed) in enumerate(((17, 121), (16, 131), (14, 141))):
        p = Part(w, 66); L = [(1.6 + .9 * np.sin(y / 8 + k), y) for y in range(1, 57, 5)]; R = [(w - 1.8 + .9 * np.sin(y / 7 + k * 2), y) for y in range(56, 0, -5)]
        G = p.poly(L + [(2, 60), (w * .30, 64.4), (w * .44, 58), (w * .60, 63), (w * .78, 57), (w - 2, 61)] + R)
        p.plate(G, 'leather', 5, base=.40, light=.88, shine=.15, folds=p.crease(86 + 4 * k, 2.4, 20, .30, seed)); burn = np.clip((p.y - 48 - 3 * np.sin(p.x * .9 + k)) / 11, 0, 1)[..., None]
        p.rgb = p.rgb * (1 - .82 * burn)
        for x, y in ((int(w * .30), 62), (int(w * .60), 61), (int(w * .30), 60), (w - 4, 58)): p.dots([(x, y)], 'ember', .60)
        p.dots([(3, y) for y in range(4, 46, 4)] + [(w - 4, y) for y in range(6, 46, 4)], 'leather', .95)
        save('g_strip%d' % (k + 1), p)

# ITS BUBBLES (see-through) and the shards they burst into
def bubble():
    N = 96; y, x = np.mgrid[0:N, 0:N] + .5; u, v = (x - 48) / 46, (y - 48) / 46; r = np.hypot(u, v); on = r <= 1
    rim = np.clip((r - .66) / .34, 0, 1) ** 1.8; low = np.clip((u * .5 + v * .86 - .1) / .8, 0, 1); swirl = .5 + .5 * np.cos(9 * r + 3 * np.arctan2(v, u))
    val = np.round(np.clip(.52 + .30 * rim * (.6 - v) + .10 * swirl, 0, 1) * 12) / 12; c = ramp('glass', val); hot = ramp('ember', np.round(np.clip(.45 + .4 * low, 0, 1) * 12) / 12); q = np.round(np.clip(low * rim * 1.7, 0, 1) * 6)[..., None] / 6; c = c * (1 - q) + hot * q
    a = .16 + .72 * rim + .05 * swirl
    for cx, cy, rx, ry, t, s in ((-.46, -.50, .30, .11, -44, .95), (-.72, -.12, .06, .15, 12, .7), (.50, .56, .20, .06, -46, .6)):
        n, m = np.cos(np.radians(t)), np.sin(np.radians(t)); d = (((u - cx) * n + (v - cy) * m) / rx) ** 2 + ((-(u - cx) * m + (v - cy) * n) / ry) ** 2; h = d < 1; c[h] = (250, 255, 246); a[h] = s
    Image.fromarray(np.dstack([np.clip(c, 0, 255), np.where(on, np.clip(a, 0, 1), 0) * 255]).astype(np.uint8), 'RGBA').save(OUT + 'x_bubble.png')
    for i, P in enumerate(([(2, 12), (17, 2), (12, 18)], [(3, 4), (18, 9), (6, 17)], [(9, 1), (13, 11), (7, 19), (4, 10)])):
        p = Part(20, 20); glass(p, p.poly(P), 3, 151 + i, 40, base=.55); save('x_shard%d' % (i + 1), p)
if __name__ == '__main__':
    for f in (head, chest, mid, hips, roundel, uarm, farm, legs, strips, bubble): f()
    print('drawn:', len(os.listdir(OUT)), 'pictures')
