p = '/home/user/yoru/tools/draw_fallen.py'; s = open(p).read()
a = s.index('def splat(x, y, r, lean=0.0):'); b = s.index('def run(x, y, long, wide=1):')
s = s[:a] + '''def splat(x, y, rx, ry, way, seed, n=5):
    """a stain: a torn patch that has soaked into the cloth, and on one side of it the streaks of the blood that hit him there (way: degrees, 0 = ahead, 90 = up)"""
    cx, cy = col(x), row(y); g = np.random.default_rng(seed); i, j = np.mgrid[0:H, 0:W]
    f = 1 - np.hypot((j + .5 - cx) / rx, (i + .5 - cy) / ry) + (noise(6, seed) - .5) * 1.5 + (noise(3, seed + 50) - .5) * .9
    near = np.hypot((j + .5 - cx) / rx, (i + .5 - cy) / ry) < 1.9
    v = np.where(near & (f > .34), 1.0, np.where(near & (f > .12), .80, np.where(near & (f > 0), .46, 0))); np.maximum(wet, v, out=wet)
    for _ in range(n):
        a = math.radians(way + g.uniform(-34, 34)); d0, L = g.uniform(.5, 1.1) * (rx + ry) * .5, g.uniform(4, 11); w = 2 if g.random() < .3 else 1
        for q in range(int(L)):
            v = .92 if q < L * .6 else .6
            for k in range(w): dot(cx + math.cos(a) * (d0 + q), cy - math.sin(a) * (d0 + q) + k, v)
        if g.random() < .6: d = d0 + L + g.uniform(2, 5); dot(cx + math.cos(a) * d, cy - math.sin(a) * d, .7)
    for _ in range(n + 2): a, d = g.random() * 6.28, g.uniform(1.0, 1.9); dot(cx + math.cos(a) * d * rx, cy - math.sin(a) * d * ry, g.choice([.46, .7, .9]))
''' + s[b:]
a = s.index('# ---- splashes all over him'); b = s.index('# soaked: from his mouth')
s = s[:a] + '''# ---- stains all over him: x = ahead, y = height (his pixels), how wide, how high, which way it splashed
for k, (x, y, rx, ry, way, n) in enumerate(((-6, 9, 6, 4, 150, 3), (13, 21, 7, 5, 120, 4), (37, 24, 10, 6, 60, 5), (60, 15, 8, 6, 100, 4), (79, 29, 12, 6, 130, 6), (101, 18, 8, 7, 80, 4), (121, 27, 10, 7, 110, 6), (143, 22, 8, 7, 60, 5), (158, 30, 6, 4, 90, 4), (179, 22, 6, 5, 40, 4), (201, 9, 6, 4, 20, 4))): splat(x, y, rx, ry, way, 100 + k * 7, n)
for x, y, n in ((12, 18, 9), (34, 20, 13), (41, 18, 7), (62, 11, 7), (74, 26, 16), (84, 25, 9), (99, 14, 9), (117, 23, 15), (125, 20, 8), (141, 17, 12), (180, 18, 9), (201, 7, 6)): run(x, y, n, 1 + (n > 14))
''' + s[b:]
for a, b in [('top = 13 * np.exp(-((X - 168) / 30) ** 2) + 8.5 * np.exp(-((X - 112) / 34) ** 2) + 5 * np.exp(-((X - 52) / 34) ** 2) + (N - .5) * 13\nwet = np.where((Y > 0) & (Y < top), np.maximum(wet, np.where(Y < top - 2.5, 1.0, .74)), wet)',
              'top = 11.5 * np.exp(-((X - 170) / 27) ** 2) + 6.5 * np.exp(-((X - 112) / 34) ** 2) + 3.5 * np.exp(-((X - 52) / 34) ** 2) + (N - .5) * 12\nwet = np.where((Y > 0) & (Y < top), np.maximum(wet, np.where(Y < top - 3, 1.0, np.where(Y < top - 1.4, .80, .46))), wet)'),
             ("deep = 7.6 * np.exp(-((X - 172) / 42) ** 2) + 5.2 * np.exp(-((X - 100) / 48) ** 2) + 2.2 * np.exp(-((X - 215) / 22) ** 2) - 1.0 + (noise(13, 7) - .5) * 5.0", "deep = 5.4 * np.exp(-((X - 174) / 40) ** 2) + 3.4 * np.exp(-((X - 104) / 46) ** 2) + 1.6 * np.exp(-((X - 215) / 22) ** 2) - .9 + (noise(15, 7) - .5) * 3.0"),
             ("((88, 4), (121, 7), (149, 11), (171, 6), (186, 9), (208, 4))", "((117, 4), (152, 7), (187, 10))"),
             ("PAL = np.array([(104, 3, 12, 0), (112, 4, 14, 105), (138, 7, 17, 168), (168, 12, 21, 212), (190, 14, 23, 236)], np.float32)", "PAL = np.array([(92, 2, 10, 0), (100, 3, 12, 96), (116, 4, 14, 150), (134, 6, 16, 192), (150, 8, 18, 222)], np.float32)"),
             ("np.array([62, 6, 8, 0], np.float32)", "np.array([110, 10, 14, 0], np.float32)"),
             ("o[shine] = (232, 62, 60, 245)", "o[shine] = (214, 44, 44, 240)"),
             ("pool[..., :3] = pool[..., :3] * .70", "pool[..., :3] = pool[..., :3] * .66; pool[..., 3] = np.where(G > .05, np.maximum(pool[..., 3], 205), 0)"),
             ("= (176, 14, 22, 250); pool", "= (142, 10, 18, 250); pool"), ("= (214, 48, 48, 250); o[m]", "= (206, 46, 46, 250); o[m]")]:
    assert s.count(a) == 1, (s.count(a), a[:70]); s = s.replace(a, b)
open(p, 'w').write(s)
