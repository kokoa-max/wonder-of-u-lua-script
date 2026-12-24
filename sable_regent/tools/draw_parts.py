"""SABLE REGENT's parts: a centaur king in black steel, built like a castle. Original design, strict side view, facing right."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint import *
RAMP.update({
    'black': [(5, 6, 10), (15, 17, 25), (32, 36, 48), (58, 64, 80), (102, 110, 126), (168, 178, 190), (240, 247, 250)],
    'pewter': [(20, 20, 26), (52, 54, 62), (92, 96, 104), (138, 142, 148), (186, 190, 192), (226, 230, 230), (255, 255, 255)],
    'robe':  [(18, 3, 9), (48, 8, 20), (86, 15, 32), (128, 28, 46), (176, 58, 68), (226, 128, 122)],
    'fur':   [(56, 52, 62), (108, 102, 112), (166, 160, 168), (212, 208, 210), (242, 240, 238), (255, 255, 255)],
    'ice':   [(6, 22, 50), (16, 62, 122), (52, 134, 206), (126, 200, 246), (206, 240, 255), (255, 255, 255)],
})
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', '')
def save(n, p, **k): p.image(**k).save(OUT + n + '.png')
def steel(p, d, rnd, seed, ang=30, base=.36, col='black', **k): return p.plate(d, col, rnd, base=base, light=.90, shine=.55, folds=p.crease(ang, 2.6, 10, .13, seed), shade=.36, **k)
def line(p, pts, w=1.1, v=.86, col='pewter'): p.plate(p.curve(pts, w), col, .6, base=v, light=.05, shine=0, edge=0, shade=1, inside=True)
def rect(p, x0, y0, x1, y1, r=.2): return p.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], r)

# HEAD: a great helm with a gate for a visor, cold light behind its bars; a low crown like the top of a tower
def head():
    p = Part(50, 56)
    steel(p, p.cap(21, 45, 6.6, 20, 53, 7.6), 5, 3, 90, base=.24)
    for y in (48, 51): line(p, [(13, y), (28, y)], .9, .10, 'black')
    steel(p, p.poly([(9, 22), (11, 17), (37, 15), (41, 20), (42.6, 31), (39, 43), (32, 48), (16, 47.6), (9.4, 40), (7.4, 30)], .3), 10, 5, 70)
    p.plate(p.poly([(25, 25), (41.6, 23.4), (42, 33), (39, 41.4), (28, 42.4)]), 'ice', 5, base=.34, light=.5, shine=0, folds=p.crease(80, 2.4, 8, .20, 7), edge=.1, shade=.5)
    p.dots([(x, y) for x in (34, 35, 38, 39) for y in (28, 29)], 'ice', .98); p.dots([(35, 27), (38, 27), (35, 30), (39, 30)], 'ice', .80)
    for x in (27.6, 32.2, 36.8, 41.0): line(p, [(x, 23), (x - 1.2, 42.6)], 1.7, .20, 'black'); line(p, [(x - .6, 24), (x - 1.6, 41)], .6, .52, 'black')
    for y in (32, 37.4): line(p, [(26, y), (42, y - .6)], 1.3, .17, 'black')
    steel(p, p.poly([(14.6, 26), (25.4, 25), (28.4, 42), (23, 47.4), (15, 46), (10.6, 36)], .2), 5, 9, 70, base=.42)
    line(p, [(25.6, 26.4), (28.2, 41.4)], 1.0, .80)
    for x, y in ((17, 31), (18, 41)): p.dots([(x, y)], 'pewter', .95); p.dots([(x + 1, y + 1)], 'black', .03)
    for i in range(4):
        x = 7.2 + i * 9.4; y = 4.4 - i * .8; steel(p, rect(p, x, y, x + 6.6, y + 9), 2.4, 11 + i, 80, base=.40, col='pewter')
    steel(p, p.poly([(6.4, 12), (42.4, 9), (43.6, 17.4), (7.4, 20.6)], .2), 3, 17, 4, base=.38, col='pewter')
    line(p, [(8, 18.6), (43, 15.6)], .9, .22); p.plate(rect(p, 35.4, 10.6, 39.4, 15.4), 'ice', 1.6, base=.52, light=.8, shine=.5, edge=.16, shade=.5)
    steel(p, p.poly([(22, 20), (42.8, 18), (45, 22.6), (41.6, 26), (24, 27)], .2), 3, 19, 6, base=.46)
    save('r_head', p)

# CHEST: a deep breastplate in profile, back plate behind it, three lames down to the waist
def chest():
    p = Part(52, 52)
    steel(p, p.poly([(11, 9), (20, 5), (31, 6), (39, 12), (42, 22), (40, 33), (33, 42), (31, 49), (13, 49), (11, 40), (8, 26)], .3), 12, 21, 80, base=.30)
    for i, y in enumerate((37, 41.4, 45.6)): steel(p, p.poly([(11.4, y), (22, y + 1.6), (36 - i * 1.6, y - .8), (34.6 - i * 1.4, y + 4), (22, y + 6), (11.8, y + 4.6)]), 2.2, 23 + i, 4, base=.36)
    steel(p, p.poly([(22, 8), (32, 7), (41, 13), (45.4, 23), (43, 32), (35, 39.4), (26.6, 36), (23, 24)], .3), 9, 29, 60, base=.42)
    line(p, [(23, 9), (23.8, 23), (27.4, 35.4), (34.8, 38.8)], 1.2, .84); line(p, [(33, 8), (41, 14.6), (44.6, 23)], 1.1, .74)
    p.plate(p.poly([(30, 17), (36, 17), (38.6, 21), (38.6, 30), (29, 30.6), (28.4, 21)], .2), 'black', 2, base=.12, light=.3, shine=0, shade=.7); line(p, [(29, 30), (28.8, 21.4), (31, 17.6), (36, 17.4), (38.4, 21.4), (38.4, 29.4)], 1.0, .70)     # a gate in relief
    for x in (31.4, 34.0, 36.6): line(p, [(x, 19.4), (x, 29.4)], .8, .42, 'ice')
    save('r_chest', p)

# HIPS: a wine-red sash, a skirt of plates with one big plate over the thigh
def hips():
    p = Part(44, 40)
    steel(p, p.poly([(10, 4), (32, 4), (36.6, 14), (37, 29), (30, 34), (13, 34), (6.4, 28), (7, 14)], .3), 9, 31, 70, base=.28)
    for i, y in enumerate((11, 17.4, 23.8)): steel(p, p.poly([(8 - i * .8, y), (22, y + 2), (36 + i * .5, y - .4), (37 + i * .4, y + 5), (22, y + 8), (7 - i * .8, y + 6)]), 2.8, 33 + i, 4, base=.36)
    steel(p, p.poly([(13, 13), (29, 12.4), (31.6, 28), (22.4, 38.4), (12, 29)], .3), 5, 37, 70, base=.44); line(p, [(13.4, 14), (12.6, 28.6), (22.4, 37.6), (31, 27.6), (28.6, 13.4)], 1.0, .78)
    p.plate(p.poly([(8.6, 3), (33.4, 3), (35, 10.4), (7.4, 11)]), 'robe', 3, base=.42, light=.84, shine=.15, folds=p.crease(4, 2, 10, .24, 39), shade=.36)
    steel(p, rect(p, 28, 2.6, 34.6, 10.6), 2, 41, 60, base=.44, col='pewter'); p.dots([(31, 6), (32, 6), (31, 7), (32, 7)], 'ice', .75)
    save('r_hips', p)

# THE SHOULDER: three round lames under a rim like a battlement
def pad():
    p = Part(46, 42)
    for i, (cy, rx, ry) in enumerate(((27, 13.4, 12), (22.6, 15.6, 12.6), (18.6, 17.4, 12.4))):
        steel(p, np.maximum(p.ell(22, cy, rx, ry), p.Y - (cy + ry * (.92 - .1 * i))), 7, 43 + i, 20, base=.34 + .04 * i); line(p, [(22 - rx * .86, cy + ry * .42), (22 - rx * .4, cy + ry * .74), (22, cy + ry * .80), (22 + rx * .4, cy + ry * .74), (22 + rx * .86, cy + ry * .42)], 1.0, .74)
    for x, y in ((6.6, 8.6), (15, 3.4), (24, 3.0), (32.6, 7.6)): steel(p, rect(p, x, y, x + 5.6, y + 8.4), 2.2, 47 + int(x), 80, base=.44)
    steel(p, p.poly([(4.6, 17.6), (9, 12), (17, 8.6), (27, 8.4), (35, 11.4), (40, 17), (38.4, 20.4), (33.6, 15.4), (26.6, 12.8), (17.6, 13), (10.4, 16), (6.6, 20.8)]), 2.6, 53, 10, base=.44, col='pewter')
    save('r_pad', p)

def arms():
    p = Part(26, 42)
    steel(p, p.poly([(6, 7), (10, 3), (17, 3), (20.6, 8), (20.4, 20), (18.6, 32), (7.6, 32), (5.6, 20)], .4), 7, 61, 80); line(p, [(8, 12), (8.4, 26)], 1.2, .60, 'black')
    steel(p, p.ell(13, 33, 8.6, 7.6), 6, 63, 40, base=.42); line(p, [(6, 31), (13, 28.6), (20, 31)], 1.0, .76); p.plate(p.ell(13, 33.6, 2.6, 2.6), 'pewter', 2.4, base=.5, light=.8, shine=.6, shade=.5)
    save('r_uarm', p)
    p = Part(30, 54)
    steel(p, p.poly([(8, 7), (13, 3), (18, 3.4), (22, 9), (22.6, 18), (20, 30), (9, 30), (6, 18)], .4), 7, 65, 78); line(p, [(9, 11), (8.6, 18), (10.8, 27)], 1.3, .66, 'black'); line(p, [(18.4, 9), (19.4, 18), (17.6, 27)], .9, .80)
    steel(p, p.poly([(5.4, 26.4), (23.4, 25), (25.4, 34), (4.4, 36)], .3), 3.4, 67, 84, base=.42); line(p, [(5, 34.6), (25, 32.8)], 1.1, .84)
    steel(p, p.poly([(6.6, 36), (21, 34.6), (25.8, 39.6), (25, 47.6), (20, 51.6), (8.6, 51.8), (5, 46.6), (4.8, 40)], .3), 5.4, 69, 80, base=.40)
    for y in (39.4, 43, 46.6): line(p, [(15, y), (26, y - .2)], 1.0, .10, 'black'); p.dots([(23, int(y) - 2)], 'black', .95)
    save('r_farm', p)

# THE HORSE BODY: a castle wall along its spine, a gate on its breast, a red cloth with a hem cut like battlements
def barrel():
    p = Part(156, 88)
    steel(p, p.poly([(8, 36), (12, 22), (24, 13), (42, 11), (64, 15), (88, 16), (106, 11), (120, 7), (136, 10), (146, 22), (149, 38), (145, 54), (134, 64), (118, 68), (96, 70), (72, 67), (54, 60), (40, 62), (24, 60), (12, 52)], .4), 20, 141, 60, base=.26)
    for i in range(8): x = 26 + i * 9.6; y = 6.6 + 3.2 * np.sin(np.pi * i / 7); steel(p, rect(p, x, y, x + 5.8, y + 9), 2.2, 143 + i, 80, base=.40, col='pewter')
    hem = [(98, 58), (98, 74)]
    for i in range(5): x = 98 - i * 9; hem += [(x - 4.6, 74), (x - 4.6, 67), (x - 9, 67), (x - 9, 74)]
    p.plate(p.poly([(53, 13), (74, 16), (97, 13)] + hem + [(53, 60)]), 'robe', 12, base=.40, light=.88, shine=.10, folds=p.crease(86, 3.6, 34, .34, 151, sharp=4.0), shade=.36); line(p, [(54, 62.4), (97.4, 62.4)], 1.4, .84); line(p, [(54, 59.6), (97.4, 59.6)], .8, .40)
    croup = [(9, 36), (13, 22), (25, 13), (44, 11), (57, 15), (57, 46), (47, 58), (29, 62), (13, 52)]; steel(p, p.poly(croup, .3), 13, 153, 50, base=.38); line(p, [(56, 16), (56, 45.6), (46.6, 57), (29, 60.8), (14, 51.4)], 1.3, .84)
    for a, b in (((25, 15), (21, 56)), ((41, 13), (40, 57))): line(p, [a, ((a[0] + b[0]) / 2 - 2.4, (a[1] + b[1]) / 2), b], 1.1, .10, 'black'); line(p, [(a[0] + 1.3, a[1]), ((a[0] + b[0]) / 2 - 1.1, (a[1] + b[1]) / 2), (b[0] + 1.3, b[1])], .8, .62, 'black')
    front = [(94, 16), (108, 10), (122, 7), (137, 10), (147, 22), (150, 38), (146, 55), (134, 66), (116, 69), (98, 64)]; steel(p, p.poly(front, .3), 13, 157, 60, base=.40); line(p, [(95.4, 17), (99, 63), (116, 67.4), (133.4, 64.6), (144.6, 54)], 1.3, .84)
    gate = p.poly([(127, 28), (132, 22), (139, 22), (144, 28), (145.4, 40), (142, 53), (127, 55)], .2); p.plate(gate, 'ice', 5, base=.26, light=.5, shine=0, folds=p.crease(80, 2.4, 8, .18, 159), edge=.1, shade=.5)
    for x in (130.6, 135.2, 139.8): line(p, [(x, 21), (x, 55)], 1.5, .18, 'black')
    for y in (31, 38, 45): line(p, [(126, y), (146, y)], 1.3, .16, 'black')
    line(p, [(126.6, 55), (126.2, 28), (131.6, 21.2), (139.2, 21.2), (144.6, 27.4), (146, 40), (142.6, 54)], 1.3, .84)
    for x, y in ((104, 22), (107, 58), (17, 32), (50, 22), (49, 48)): p.dots([(x, y)], 'pewter', .98); p.dots([(x + 1, y + 1)], 'black', .02)
    save('r_barrel', p)
def horselegs():
    p = Part(36, 58)                                                      # front, shoulder to knee
    steel(p, p.poly([(6, 10), (12, 3), (24, 3), (30, 11), (30, 22), (24, 37), (22, 52), (13, 52), (11, 37), (6, 22)], .4), 9, 161, 80)
    for i, y in enumerate((6, 14, 22)): steel(p, p.poly([(5.4 + i, y), (18, y + 3), (30.8 - i, y - .6), (30 - i * 1.6, y + 7), (18, y + 11), (6.6 + i * 1.4, y + 7.6)]), 3, 163 + i, 10, base=.40); line(p, [(7 + i * 1.2, y + 7), (18, y + 10), (29.6 - i * 1.6, y + 6.4)], .9, .80)
    steel(p, p.ell(17.5, 50, 7.8, 6.8), 5.6, 167, 40, base=.44); p.plate(p.ell(18, 50, 2.5, 2.5), 'pewter', 2.2, base=.5, light=.8, shine=.6, shade=.5); save('r_fup', p)
    def low(name, w, seed, hind):
        p = Part(w, 66); steel(p, p.poly([(9, 5), (20, 5), (21.4, 16), (19.4, 38), (20.6, 48), (11, 48), (10.6, 38), (8, 16)], .4), 6, seed, 82); line(p, [(18.6, 9), (19.4, 17), (17.8, 40)], 1.0, .82); line(p, [(11, 10), (10.4, 17), (12.4, 38)], 1.2, .58, 'black')
        for y in (16, 27): steel(p, p.poly([(7.6, y), (21.8, y - 1), (21.4, y + 4), (8.2, y + 5)]), 1.8, seed + y, 4, base=.42)
        steel(p, p.poly([(8, 53), (21, 52), (26.4, 62.4), (6.4, 63.4)], .2), 3.6, seed + 3, 70, base=.34, col='pewter'); line(p, [(7, 61.8), (26, 61)], 1.0, .20)
        d = np.minimum.reduce([p.ell(8 + i * 2.7, 47 + (i % 2) * 2.2, 3.6, 7.4, -14 + 5 * i) for i in range(6)]); p.plate(d, 'fur', 4, base=.48, light=.74, shine=.1, folds=p.crease(92, 1.6, 7, .28, seed + 5), edge=.26, shade=.42)
        save(name, p)
    low('r_flow', 30, 171, False); low('r_hlow', 30, 181, True)
    p = Part(46, 60)                                                      # back, hip to hock
    steel(p, p.poly([(6, 16), (12, 5), (30, 3), (39, 12), (40, 25), (32, 38), (28.6, 54), (17.6, 54), (16, 42), (8, 30)], .4), 11, 191, 70, base=.36)
    for i, y in enumerate((8, 18, 28)): steel(p, p.poly([(7 + i * 1.4, y + 2), (22, y + 5), (39 - i * 2, y), (37.6 - i * 2.6, y + 8), (22, y + 13), (9 + i * 2, y + 9)]), 3.4, 193 + i, 8, base=.42); line(p, [(9.4 + i * 1.8, y + 8.6), (22, y + 12), (37 - i * 2.6, y + 7.4)], .9, .80)
    steel(p, p.poly([(16, 47), (29.6, 46), (31, 53), (27, 58), (18, 58), (14.6, 53)], .3), 4, 197, 40, base=.44); save('r_hup', p)
def tail():
    p = Part(44, 96); G = p.poly([(30, 2), (38, 5), (38, 22), (33, 46), (25, 74), (17, 93), (14.6, 82), (9, 92), (8, 78), (4.6, 80), (8, 56), (15, 30), (22, 10)], .3)
    p.plate(G, 'black', 8, base=.30, light=.84, shine=.2, folds=p.crease(106, 2.4, 40, .34, 201, sharp=4.0)); red = np.clip((p.y - 56) / 34, 0, 1)[..., None] * .55; wine = ramp('robe', np.clip(p.rgb.mean(-1) / 190 + .18, 0, 1)); p.rgb = p.rgb * (1 - red) + wine * red
    steel(p, p.poly([(26, 4), (39, 6), (38.4, 13), (23.6, 11)]), 2.2, 203, 10, base=.44, col='pewter'); save('r_tail', p)

# THE SWORD OF THE JUDGE: a slab without a point (it was never made to stab), cold light in its groove
def sword():
    p = Part(38, 166)
    p.plate(p.poly([(9.6, 6), (12, 3), (27.6, 2), (28.6, 4), (28.6, 120), (9.6, 120)], .2), 'steel', 5, base=.40, light=.90, shine=.5, folds=p.crease(88, 3, 26, .16, 81), edge=.16)
    line(p, [(27.6, 5), (27.6, 118)], 1.2, .96, 'steel'); line(p, [(10.6, 8), (10.6, 118)], 1.0, .74, 'steel')
    p.plate(rect(p, 16.6, 24, 21.4, 119), 'steel', 1.4, base=.12, light=.3, shine=0, edge=.06, shade=.9, inside=True); line(p, [(19, 27), (19, 118)], 2.2, .44, 'ice'); line(p, [(19, 30), (19, 117)], 1.0, .84, 'ice')
    for y0, h in ((40, 3), (62, 3), (84, 3), (106, 3)): p.plate(rect(p, 15.4, y0, 22.6, y0 + h), 'steel', 1.2, base=.5, light=.7, shine=.3, shade=.7, inside=True)
    for x, y in ((28, 34), (28, 35), (27, 35), (28, 71), (9, 56), (9, 57), (10, 57)): p.on[y, x] = False                        # old nicks in its edge
    for x in (2.4, 28.6): steel(p, rect(p, x, 113, x + 7, 122), 2.2, 83 + int(x), 80, base=.44, col='pewter')
    steel(p, rect(p, 2, 119, 36, 127, .3), 3, 87, 4, base=.40); line(p, [(3, 125.6), (35, 125.6)], .9, .72)
    p.plate(rect(p, 14.4, 127, 23.6, 153, .3), 'robe', 3.4, base=.42, light=.86, shine=.2, folds=p.crease(20, 1.6, 6, .16, 89), shade=.4)
    for y in range(129, 152, 4): line(p, [(14.6, y + 1.6), (23.4, y - .4)], 1.1, .62, 'pewter')
    steel(p, rect(p, 11.4, 152, 26.6, 163.6, .5), 4, 91, 40, base=.44, col='pewter'); p.plate(rect(p, 16.6, 155, 21.6, 160), 'ice', 1.8, base=.5, light=.8, shine=.6, shade=.5)
    save('r_sword', p)

# THE CLOAK: three long panels (they are cut into links later, so that they can swing), and a collar of white fur
def cloak():
    for k, (w, seed) in enumerate(((26, 101), (28, 111), (24, 121))):
        H = 116; p = Part(w, H); L = [(2.2 + 1.4 * np.sin(y / 15 + k) - 1.2 * y / H, y) for y in range(1, 106, 6)]; R = [(w - 2.4 + 1.2 * np.sin(y / 13 + 2 * k) + 1.2 * y / H, y) for y in range(103, 0, -6)]
        tip = [(1.4, 110), (w * .22, 114.4), (w * .34, 106), (w * .52, 113), (w * .64, 105), (w * .82, 112.6), (w - 1.2, 107)]
        p.plate(p.poly(L + tip + R), 'robe', 8, base=.40, light=.88, shine=.10, folds=p.crease(88 + 2 * k, 3.0, 44, .40, seed, sharp=4.0) + p.crease(84, 6.0, 60, .16, seed + 3), shade=.4)
        dark = np.clip((p.y - 78) / 40, 0, 1)[..., None]; p.rgb = p.rgb * (1 - .55 * dark); save('r_cloak%d' % (k + 1), p)
    p = Part(58, 32); d = np.minimum.reduce([p.ell(6.4 + i * 3.5, 18 - 6.6 * np.sin(np.pi * i / 13) + (i % 2) * 1.8, 4.6, 8.4 + (i % 3) * .9, -26 + 4 * i) for i in range(14)])
    p.plate(d, 'fur', 6, base=.46, light=.74, shine=.12, folds=p.crease(96, 1.7, 8, .30, 131), edge=.24)
    for x, y in ((9, 18), (16, 12), (23, 17), (30, 10), (37, 17), (44, 13), (50, 20)): p.dots([(x, y), (x, y + 1), (x + 1, y + 2)], 'black', .10)
    save('r_fur', p)
if __name__ == '__main__':
    for f in (head, chest, hips, pad, arms, barrel, horselegs, tail, sword, cloak): f()
    print('drawn:', sorted(n for n in os.listdir(OUT) if n.endswith('.png')))
