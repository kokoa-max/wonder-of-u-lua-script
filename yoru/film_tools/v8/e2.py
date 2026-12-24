# the light around his middle, second drawing: ragged flames that stand off his body in tongues, never the same on both sides (before: two closed bright leaves, too much like an egg)
p = '/home/user/yoru/tools/draw_fire.py'; s = open(p).read()
a = s.index("# (his body: the coat reaches back to x = -31"); b = s.index("def young(seed=4, S=2):")
new = r'''# THE LIGHT AROUND HIS MIDDLE. On both sides of his body flames stand off his clothes: each one begins at the body, swells out like a hook, and runs up into a pointed tip. Close to the body the light
# is nearly white, outwards it gets softer; the outer line is a thin bright rim; in some there is a dark hole. One side always burns stronger than the other
# (the edge of his body, x at the height y: behind the coat, in front the white robe)
EDGE = {-1: [(-6, 10), (20, 19), (40, 27), (65, 31), (95, 24), (122, 16), (150, 14), (166, 13), (180, 8), (200, 6)], 1: [(-6, 9), (12, 13), (30, 16), (110, 15), (124, 14), (150, 13), (166, 11), (180, 8), (200, 6)]}
#   side: + in front of him, - behind him | y where it begins, where it is widest, where its tip is | how far it stands off there, how far the tip | light, rim | hole (0 = none) | how far the light reaches in it
SIDE = {
 'S1': [(1, 2, 44, 116, 27, 33, .85, .75, .0, 15), (1, 50, 92, 170, 25, 25, 1.10, .85, .35, 16), (1, 112, 134, 188, 11, 15, .85, .55, 0, 9),
        (-1, 24, 60, 146, 15, 15, .70, 1.20, .0, 9), (-1, 70, 92, 136, 26, 38, .30, .80, .55, 12), (-1, 120, 142, 186, 8, 13, .70, .55, 0, 7), (-1, 0, 20, 64, 11, 14, .55, .50, 0, 8)],
 'S2': [(-1, 4, 36, 98, 20, 27, .70, .65, .0, 12), (-1, 46, 94, 172, 30, 27, 1.10, .90, .30, 17), (-1, 114, 142, 190, 13, 20, .85, .60, 0, 10),
        (1, 8, 42, 122, 16, 10, .60, 1.15, .0, 9), (1, 82, 106, 158, 23, 33, .38, .90, .55, 12), (1, 128, 148, 186, 8, 10, .70, .50, 0, 7)],
}
SW, SH = 256, 336; SX, SY = -SW * PX / 2, -6
def side_(job, S=2):
    name, seed = job; w, h = SW * S, SH * S; yy, xx = np.mgrid[0:h, 0:w]; X = SX + (xx + .5) * PX / S; Y = SY + (h - yy - .5) * PX / S
    N = [Noise(seed + i, 400, 700, q) for i, q in enumerate((34, 34, 13, 13, 6, 9))]; f = lambda i, k: N[i].at(X + 200, Y * k + 200)
    U = X + 3.0 * f(0, .55) + 1.5 * f(2, .6) + .5 * f(4, .6); V = Y + 3.4 * f(1, .6) + 1.4 * f(3, .7); fill = np.zeros(X.shape); rim = np.zeros(X.shape)
    for (sd, y0, ym, y2, bul, tip, li, ri, hole, reach) in SIDE[name]:
        e = np.interp(V, [q[0] for q in EDGE[sd]], [q[1] for q in EDGE[sd]]); a = sd * U - e; t = np.clip((V - y0) / (ym - y0), 0, 1); u = np.clip((V - ym) / (y2 - ym), 0, 1)
        out = bul * np.sin(np.pi / 2 * t) ** .75 * (1 - u) ** 1.7 + tip * u ** 1.5; inn = -6 + (tip + 6) * u ** 1.9          # its outer line, its inner line; they meet in the tip
        live = ss(V, y0 - 2, y0 + 7) * (1 - ss(V, y2 - .10 * (y2 - ym), y2)); d = out - a; soft = 1.3 + .16 * reach * (.4 + .6 * u)
        body = (1 / (1 + np.exp(-np.clip(d / soft, -30, 30) * 2.2))) / (1 + np.exp(-np.clip((a - inn) / (1.2 + 2.0 * (1 - u)) + 1.2, -30, 30) * 2)); v = body * (.24 + .76 * np.exp(-np.maximum(0, a - np.maximum(0, inn)) / reach)) * (1 - .35 * u)
        if hole: yh, hh = y0 + .52 * (y2 - y0), .19 * (y2 - y0); v = v * (1 - hole * 1.6 * np.exp(-(((a - out * .56) / (.24 * bul + .5)) ** 2 + ((V - yh) / hh) ** 2) ** 1.4)).clip(0, 1)
        q = 1 + .45 * f(5, .5); r = np.exp(-(np.abs(d) / (.55 + .75 * (1 - u) * np.sin(np.pi / 2 * t))) ** 1.6) + .35 * np.exp(-np.abs(d) / 2.6)
        fill = 1 - (1 - fill) * (1 - np.clip(li * v * live, 0, .96)); rim = np.maximum(rim, ri * r * live * np.clip(q, .5, 1.4) * (.35 + .65 * np.sin(np.pi * np.clip((V - y0) / (y2 - y0), 0, 1)) ** .6))
    mid = np.exp(-(np.abs(U + 7.5) / (24 + 3 * f(0, .4))) ** 4) * ss(V, -5, 14) * (1 - ss(V, 150, 184)) * (.50 + .16 * f(3, .4))       # (behind him: it shines through every gap)
    halo = .16 * np.exp(-((np.abs(X + 7.5) / 47) ** 2.4 + (np.abs(Y - 86) / 82) ** 3.2)); L = 1 - (1 - fill) * (1 - .92 * mid); L = L * (1 + .12 * f(4, .16)) + .72 * rim + halo; L = L * ss(Y, -6, 10)
    q = lambda v: v.reshape(SH, S, SW, S).mean((1, 3)); c = blur(q(L), .45); g = blur(c, 5); g2 = blur(c, 14); I = np.clip(.98 * c ** 1.05 + .10 * g + .14 * g2, 0, .97); return colour(I, np.clip(.88 * c ** 1.25 + .10 * g, 0, 1))
'''
open(p, 'w').write(s[:a] + new + s[b:])
