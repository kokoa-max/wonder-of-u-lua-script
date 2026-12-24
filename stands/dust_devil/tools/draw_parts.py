"""DUST DEVIL's body parts: a stand of wagon wheels, desert wrappings and drills. Original design, drawn here pixel by pixel."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', '')
def save(n, p, **k): p.image(**k).save(OUT + n + '.png')

# HEAD: a skull-like bone mask with a slanted slit of light, under a helm that is a great drill swept straight back
def head():
    p = Part(62, 44); ax, ay, bx, by = 34.0, 20.0, 1.5, 7.0                    # the drill's root and its tip
    p.plate(p.cap(37, 33, 6.4, 34, 43, 6.0), 'indigo', 5, base=.34, light=.7, folds=p.crease(80, 2.2, 9, .16, 3))
    L = np.hypot(bx - ax, by - ay); ux, uy = (bx - ax) / L, (by - ay) / L; N = 7
    for i in range(N, 0, -1):                                                 # its threads, from the tip to the root, each a slanted ring
        t0, t1 = (i - 1) / N, i / N; r0 = 11.6 * (1 - t0) ** .86 + 1.0; r1 = 11.6 * (1 - t1) ** .86 + .5
        def pt(t, r, sh): return (ax + ux * L * t - uy * r + ux * sh, ay + uy * L * t + ux * r + uy * sh)
        sl = 2.6 * (1 - t0) + .4
        band = [pt(t0, r0, sl), pt(t1, r1 * 1.02, sl * .8), pt(t1, -r1 * 1.02, -sl * .8), pt(t0, -r0, -sl)]
        p.plate(p.poly(band, .3), 'steel' if i % 2 == 0 else 'copper', 3.0 * (1 - t0) + 1.6, base=.38, light=.86, shine=.5, folds=p.crease(np.degrees(np.arctan2(uy, ux)) + 84, 1.7, 8, .12, 11 + i), shade=.36)
    p.plate(p.poly([(28, 9), (40, 7.5), (49, 12), (52, 19), (44, 21), (33, 27), (29, 33), (25.5, 24)]), 'teal', 5.0, base=.40, light=.84, shine=.45, folds=p.crease(20, 2.2, 9, .17, 23), shade=.38)
    p.plate(p.poly([(34, 24), (45, 18.5), (53, 19), (55.5, 25), (55, 31), (51.5, 37.5), (45, 40), (39.5, 36.5), (36, 31)]), 'bone', 5.2, base=.54, light=.80, shine=.3, folds=p.crease(64, 2.4, 8, .20, 31), shade=.34)
    p.plate(p.poly([(37.5, 23.4), (46, 24.4), (56, 27.8), (55.6, 30.8), (47, 29.8), (39.5, 28.0)]), 'indigo', 1.6, base=.05, light=.08, shine=0, edge=0, shade=.62)        # the socket slants down to the nose
    p.plate(p.poly([(34.4, 21.2), (45, 20.6), (57, 25.6), (56, 28.0), (46, 24.8), (36, 24.4)]), 'steel', 2.0, base=.46, light=.8, shine=.4, folds=p.crease(18, 1.8, 7, .12, 37), shade=.40)    # brow
    p.dots([(46, 27), (47, 27), (48, 28), (49, 28), (50, 28)], 'glow', .55); p.dots([(48, 27), (49, 27), (50, 27)], 'glow', .9); p.dots([(49, 28), (50, 28)], 'glow', 1.0); p.dots([(45, 26), (51, 28)], 'glow', .25)
    for x, y0, y1 in ((45, 33, 36), (47, 33, 37), (49, 33, 37), (51, 33, 36), (53, 33, 35)): p.dots([(x, y) for y in range(y0, y1)], 'bone', .06)                 # clenched teeth
    p.dots([(x, 32) for x in range(44, 55)], 'bone', .16)
    save('d_head', p)

# CHEST: breastplate over a dark body, ribs at the side, a collar
def chest():
    p = Part(50, 44)
    p.plate(p.poly([(9, 7), (34, 3), (45, 13), (45, 26), (36, 42), (14, 42), (5, 28), (3, 15)]), 'indigo', 8, base=.34, light=.74, shine=.2, folds=p.crease(64, 3, 10, .20, 41))
    p.plate(p.poly([(6, 8), (20, 3.5), (37, 4), (46.5, 13), (47, 22.5), (40, 29.5), (28, 28), (20, 31), (8, 28), (3.5, 17)]), 'teal', 10, base=.42, light=.90, shine=.4, folds=p.crease(38, 3.4, 11, .24, 43), shade=.40)
    for i, (y0, x0, x1) in enumerate(((31.0, 10, 38), (35.4, 12, 36), (39.6, 14, 34))):
        p.plate(p.poly([(x0, y0 - 1.0), (x0 + 11, y0 + 1.6), (x1, y0 - 2.6), (x1 - .6, y0 + .6), (x0 + 11, y0 + 4.6), (x0 + .8, y0 + 1.8)]), 'copper', 1.9, base=.44, light=.8, shine=.4, folds=p.crease(10, 1.8, 7, .13, 47 + i), shade=.42)
    p.plate(p.poly([(26, 28), (38, 16.6), (47, 18), (47, 22.5), (40.4, 30), (30, 29.6)]), 'teal', 5, base=.38, light=.86, shine=.4, folds=p.crease(140, 2.4, 9, .18, 53), shade=.44)
    p.plate(p.poly([(13, 4.5), (24, 1), (36, 1.6), (40, 6), (30, 9.4), (16, 9.6)]), 'steel', 3, base=.46, light=.82, shine=.45, folds=p.crease(0, 2.0, 7, .15, 57), shade=.40)
    save('d_chest', p)

# MIDDLE: wound in desert cloth
def mid():
    p = Part(32, 28); G = p.poly([(5, 1), (28, 1), (28.5, 13), (27, 27), (6, 27), (3.4, 13)])
    p.plate(G, 'indigo', 8, base=.34, light=.74, folds=p.crease(70, 2.4, 8, .18, 61))
    for i, (y0, y1, a) in enumerate(((3.0, 5.0, 2.6), (9.0, 7.6, 2.9), (14.2, 17.0, 2.4), (22.0, 20.0, 2.9))):
        p.plate(p.poly([(1, y0 - a), (31, y1 - a * .8), (31, y1 + a), (1, y0 + a)]), 'cloth', 2.6, base=.44, light=.80, shine=.15, folds=p.crease(np.degrees(np.arctan2(y1 - y0, 30)), 1.8, 8, .22, 63 + i), shade=.40, inside=True, clip=G)
    save('d_mid', p)

# HIPS: a gun belt without a gun; a small wheel for a buckle
def hips():
    p = Part(38, 28)
    p.plate(p.poly([(6, 2), (32, 2), (36, 11), (32, 24), (23, 27.4), (13, 27), (5, 22), (2, 11)]), 'indigo', 8, base=.34, light=.76, folds=p.crease(60, 2.6, 9, .20, 71))
    p.plate(p.poly([(2.6, 9), (14, 8), (18, 19), (11, 27), (3.4, 21)]), 'teal', 5, base=.40, light=.86, shine=.4, folds=p.crease(66, 2.4, 9, .20, 73), shade=.40)
    p.plate(p.poly([(35.4, 9), (27, 8), (23, 18), (28.6, 27), (35, 20)]), 'teal', 5, base=.38, light=.86, shine=.4, folds=p.crease(112, 2.4, 9, .20, 75), shade=.40)
    p.plate(p.poly([(3.4, 2.4), (34.6, 2.4), (36, 8.6), (2.2, 8.6)]), 'copper', 3, base=.38, light=.78, shine=.4, folds=p.crease(4, 2.0, 8, .16, 77), shade=.40)
    p.plate(p.ell(22, 8, 6.6, 6.6), 'indigo', 3, base=.10, shine=0, shade=.42); p.plate(np.abs(p.ell(22, 8, 5.8, 5.8)) - 1.1, 'steel', 1.2, base=.60, shine=.5, edge=.14, shade=.6)
    for a in range(0, 180, 45): c, n = np.cos(np.radians(a + 12)), np.sin(np.radians(a + 12)); p.plate(p.curve([(22 - 5 * c, 8 - 5 * n), (22 + 5 * c, 8 + 5 * n)], 1.0), 'steel', .8, base=.58, edge=.05, shade=1)
    save('d_hips', p)

# THE WAGON WHEEL on each shoulder
def wheel():
    p = Part(36, 36); c0 = 18.0
    p.plate(p.ell(c0, c0, 16.0, 16.0), 'indigo', 6, base=.10, light=.35, shine=0, folds=p.crease(45, 3, 8, .06, 81))
    for a in range(8):
        an = np.radians(a * 45 + 10); c, n = np.cos(an), np.sin(an)
        p.plate(p.cap(c0 + 3 * c, c0 + 3 * n, 2.1, c0 + 13 * c, c0 + 13 * n, 1.5), 'bone', 1.7, base=.44, light=.80, shine=.25, folds=p.crease(a * 45 + 10, 1.6, 6, .16, 83 + a), edge=.18, shade=.46)
    p.plate(np.abs(p.ell(c0, c0, 14.6, 14.6)) - 2.4, 'copper', 2.4, base=.42, light=.86, shine=.5, folds=p.crease(30, 2.0, 6, .18, 93), shade=.42)
    for a in range(12):
        an = np.radians(a * 30); x, y = int(c0 + 14.6 * np.cos(an)), int(c0 + 14.6 * np.sin(an)); p.dots([(x, y)], 'copper', .08); p.dots([(x - 1, y - 1)], 'copper', .95)
    p.plate(p.ell(c0, c0, 5.6, 5.6), 'steel', 4.8, base=.44, light=.86, shine=.5, folds=p.crease(40, 1.8, 5, .12, 95), shade=.38); p.plate(p.ell(c0, c0, 2.3, 2.3), 'copper', 2, base=.5, light=.8, shine=.5, shade=.45)
    save('d_wheel', p)

# UPPER ARM: thick, with a plate
def uarm():
    p = Part(25, 38)
    p.plate(p.poly([(4, 6), (8, 2), (17, 2), (21, 7), (22, 16), (19, 27), (17.6, 36), (8, 36), (6, 27), (2.6, 16)], .4), 'indigo', 8, base=.38, light=.84, shine=.2, folds=p.crease(74, 2.8, 10, .24, 101))
    p.plate(p.poly([(3, 5), (12, 2), (21, 5), (22.6, 14), (18, 23), (10, 25), (3.4, 18)]), 'teal', 7, base=.40, light=.90, shine=.4, folds=p.crease(60, 2.6, 9, .22, 103), shade=.40)
    p.plate(p.poly([(4.8, 27.4), (19.6, 25.6), (19.4, 30.0), (5.6, 31.8)]), 'copper', 2.2, base=.44, light=.8, shine=.45, folds=p.crease(-6, 1.8, 6, .14, 105), shade=.40)
    save('d_uarm', p)

# FOREARM: a gauntlet cut like a drill, and a real fist with four knuckles and a thumb
def farm():
    p = Part(30, 60); G = p.poly([(6, 5), (11, 1.6), (20, 1.6), (25, 6), (26.4, 14), (23.6, 27), (21.6, 38), (9.4, 38), (6.6, 27), (4, 14)], .3)
    p.plate(G, 'copper', 8, base=.26, light=.74, shine=.25, folds=p.crease(60, 2.2, 8, .14, 111))
    for i in range(6):
        y = 6.2 + i * 5.7
        p.plate(p.poly([(0, y + 4.4), (30, y - 3.2), (30, y + .6), (0, y + 8.0)]), 'steel' if i % 2 else 'copper', 2.2, base=.44, light=.86, shine=.5, folds=p.crease(-14, 1.7, 8, .16, 113 + i), shade=.34, inside=True, clip=G)
    p.plate(p.poly([(7.4, 36.6), (22.8, 35.0), (23.8, 39.6), (7.0, 41.0)]), 'teal', 2.2, base=.42, light=.8, shine=.4, folds=p.crease(-4, 1.8, 6, .14, 121), shade=.38)
    p.plate(p.poly([(6.4, 41.6), (21.6, 39.8), (26.6, 45.6), (25.8, 54.0), (21.6, 58.4), (8.4, 58.8), (4.6, 53.4), (4.4, 46.4)], .3), 'bone', 6, base=.52, light=.88, shine=.3, folds=p.crease(76, 2.6, 9, .16, 123), shade=.36)
    for x in (9.4, 13.8, 18.2): p.plate(p.curve([(x + .4, 50.6), (x, 59.0)], 1.0), 'bone', .6, base=.10, light=.1, edge=0, shine=0, shade=1, inside=True)              # between the fingers
    for x in (7.0, 11.6, 16.0, 20.6): p.dots([(int(x), 49), (int(x) + 1, 49)], 'bone', .98)                                                                       # knuckles
    p.plate(p.poly([(17.4, 42.0), (24.6, 43.4), (27.6, 48.4), (24.4, 52.6), (19.0, 50.0), (16.4, 46.0)], .2), 'bone', 3, base=.60, light=.86, shine=.3, folds=p.crease(50, 2, 6, .10, 127), shade=.40)
    save('d_farm', p)

# THIGH, SHIN, BOOT
def legs():
    p = Part(29, 50)
    p.plate(p.poly([(4, 9), (8, 2.6), (19, 2), (25, 8), (26, 18), (22.4, 32), (20.4, 47), (9.4, 47.6), (7.0, 33), (3, 19)], .4), 'indigo', 9, base=.38, light=.86, shine=.2, folds=p.crease(76, 3.0, 12, .26, 131))
    p.plate(p.poly([(4, 6), (14, 2), (24, 6), (26, 16), (20, 28), (10.4, 25), (3.6, 16)]), 'teal', 7, base=.38, light=.88, shine=.4, folds=p.crease(62, 2.8, 9, .22, 133), shade=.40)
    save('d_thigh', p)
    p = Part(26, 56); G = p.poly([(5, 7), (10, 2), (17, 2), (21.4, 8), (22.4, 20), (18.8, 36), (17.6, 53), (8.6, 53), (7, 36), (3.6, 20)], .3)
    p.plate(G, 'indigo', 8, base=.32, light=.78, folds=p.crease(78, 2.6, 10, .20, 141))
    for i in range(5):
        y = 23 + i * 6.7; p.plate(p.poly([(0, y + 2.6), (26, y - 3.4), (26, y + .4), (0, y + 6.6)]), 'cloth', 2.2, base=.42, light=.82, shine=.15, folds=p.crease(-13, 1.8, 8, .22, 143 + i), shade=.38, inside=True, clip=G)
    p.plate(p.poly([(4.4, 3), (13, .8), (21.6, 3.4), (24, 11), (17.6, 20), (8.4, 19), (2.6, 11)]), 'copper', 5.4, base=.40, light=.88, shine=.45, folds=p.crease(56, 2.4, 8, .20, 151), shade=.38)
    p.plate(p.curve(spiral(13, 9.6, .4, 5.0, 1.6, 200), 1.3), 'copper', .6, base=.08, light=.1, edge=0, shine=0, shade=1, inside=True)
    save('d_shin', p)
    p = Part(42, 23)
    p.plate(p.poly([(7, 2), (21, 1.4), (23.4, 8), (33, 12.0), (41, 18.0), (40, 21.2), (6, 21.2), (4.6, 10)], .3), 'indigo', 6, base=.36, light=.84, shine=.25, folds=p.crease(24, 2.6, 9, .22, 161))
    p.plate(p.poly([(28, 10.0), (36, 13.4), (41.6, 18.4), (40, 21), (28.6, 21)]), 'copper', 4, base=.42, light=.86, shine=.5, folds=p.crease(28, 2.2, 7, .16, 163), shade=.40)
    p.plate(p.poly([(4.6, 19.4), (41, 19.4), (40.4, 22), (5, 22)]), 'copper', 1.2, base=.16, light=.5, shine=.1, shade=.5)
    p.plate(p.poly([(6, 3.4), (22, 2.6), (22.6, 6.6), (5.6, 7.6)]), 'steel', 2, base=.42, light=.8, shine=.4, folds=p.crease(-3, 1.8, 6, .14, 165), shade=.42)
    for a in range(0, 360, 60): c, n = np.cos(np.radians(a + 15)), np.sin(np.radians(a + 15)); p.plate(p.cap(5 + 2 * c, 13 + 2 * n, 1.2, 5 + 4.6 * c, 13 + 4.6 * n, .3), 'steel', 1, base=.56, light=.7, shine=.3, edge=.1, shade=.6)       # the spur
    p.plate(p.ell(5, 13, 2.2, 2.2), 'copper', 1.8, base=.55, light=.8, shine=.5, shade=.6)
    save('d_boot', p)

# THE TAILS of its coat: three torn strips that hang from the belt and whirl about it
def strips():
    for k, (w, seed) in enumerate(((17, 171), (16, 181), (14, 191))):
        p = Part(w, 60); L = [(1.6 + 1.1 * np.sin(y / 8 + k), y) for y in range(1, 51, 5)]; R = [(w - 1.8 + 1.1 * np.sin(y / 7 + k * 2), y) for y in range(50, 0, -5)]
        tip = [(1.8, 55), (w * .26, 58.6), (w * .40, 52), (w * .56, 57.6), (w * .72, 51.4), (w - 2, 55.6)]
        p.plate(p.poly(L + tip + R), 'wine', 5, base=.40, light=.84, shine=.1, folds=p.crease(86 + 4 * k, 2.2, 20, .34, seed))
        p.plate(p.poly([(0, 42.6), (w, 41), (w, 45), (0, 46.6)]), 'cloth', 1.8, base=.42, light=.7, shine=.1, folds=p.crease(-3, 1.6, 6, .2, seed + 5), shade=.46, inside=True); p.plate(p.poly([(0, 48.6), (w, 47.2), (w, 49), (0, 50.6)]), 'cloth', 1.2, base=.40, light=.5, shine=.1, shade=.5, inside=True)
        save('d_strip%d' % (k + 1), p)
if __name__ == '__main__':
    for f in (head, chest, mid, hips, wheel, uarm, farm, legs, strips): f()
    print('drawn')
