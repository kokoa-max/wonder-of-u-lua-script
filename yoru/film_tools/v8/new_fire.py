# writes the new half of tools/draw_fire.py (the shapes); the light itself (draw, colour, blur, Noise) stays as it was
p = '/home/user/yoru/tools/draw_fire.py'; old = open('/tmp/claude-0/s/411227670288/scratchpad/yoru/p8/draw_fire_old.py').read()
head = old[old.index('import math, os, random, sys'):old.index('CROWN = {')]
doc = '''"""THE GOLDEN LIGHT of Yoru's second form, every picture my own drawing.
  fire1..4  what burns above his head: one to three slim pointed tongues that stand right on the crown of his head, one of them forked; thin threads leave them, loop out beside his head and
            shoulders and come back to his body. fire0: the first moments of such a flame, still soft and closed
  side1, 2  THE LIGHT AROUND HIS MIDDLE: nearly white right beside his waist and hips, soft gold round it, widest there, narrower at the shoulders and the ankles; on its outer side a thin
            bright rim that bulges out like a leaf
  swirlB, F THE SLASHES AROUND HIM: fine pale lines that circle flat round him; the half behind him and the half in front of him
All numbers in pixels of the user's pictures; x: + = forwards, y: up. A flame's zero point is right behind his head (FOOT pixels above its picture's lower edge), that of a side picture is the
ground under his hips, that of a swirl its middle. One pixel of the pictures = PX of the user's (a swirl: SPX).
  a strand: p = [(x, y, half its thickness, its light), ...], i = on which side of it the light lies softly (0: both) ; v = veils: (strand, side, how far, light, from y, to y)
usage: draw_fire.py <textures folder> [only these pictures ...]"""
'''
new = r'''
# (the crown of his head is at y = 20, his head is 28 wide)
CROWN = {
 # three horns, the middle one tall
 'A': dict(s=[dict(p=[(0, -34, 9, .7), (0, 0, 9.5, 1.1), (1, 20, 7.6, 1.15), (2, 36, 4.6, 1.1), (3, 52, 2.2, 1.0), (4, 68, 1.0, .8), (5, 86, .6, .42), (7, 106, .4, 0)]),
              dict(p=[(-9, -24, 6, .7), (-11, 6, 5.6, 1.05), (-14, 23, 3.4, 1.05), (-19, 38, 1.6, .95), (-26, 53, .8, .68), (-33, 68, .5, .26), (-37, 82, .4, 0)]),
              dict(p=[(9, -24, 6, .7), (12, 8, 5, 1.05), (16, 23, 2.7, 1.0), (23, 35, 1.3, .92), (33, 45, .8, .7), (43, 52, .5, .3), (53, 55, .4, 0)]),
              dict(i=1, p=[(-15, 25, 1.4, .8), (-27, 25, .8, .7), (-38, 13, .7, .66), (-43, -6, .8, .7), (-39, -26, 1.2, .8), (-31, -44, 1.8, .4), (-28, -52, 1, 0)]),
              dict(i=-1, p=[(17, 22, 1.2, .8), (29, 13, .8, .74), (36, -5, .9, .8), (34, -24, 1.4, .85), (28, -44, 2, .4), (27, -52, 1, 0)])],
           v=[(3, 1, 8, .12, -30, 24), (4, -1, 8, .14, -34, 14)], patch=[(0, 22, 17, 8, .42)]),
 # one that forks at its tip like an antler, and a short one beside it
 'B': dict(s=[dict(p=[(-3, -34, 9, .7), (-3, 2, 9.4, 1.1), (-2, 22, 6.4, 1.15), (0, 39, 3.3, 1.1), (0, 54, 2.0, 1.05), (-1, 64, 2.1, 1.0)]),
              dict(p=[(-1, 63, 1.7, 1.0), (-8, 72, 1.0, .75), (-17, 77, .7, .45), (-28, 78, .4, 0)]), dict(p=[(-1, 63, 1.8, 1.0), (6, 74, 1.1, .85), (14, 88, .7, .5), (20, 104, .4, 0)]),
              dict(p=[(9, -24, 5.5, .7), (12, 10, 4.2, 1.05), (17, 24, 2.0, 1.0), (24, 36, 1.0, .8), (31, 48, .6, .4), (37, 62, .4, 0)]),
              dict(i=1, p=[(-9, 23, 1.8, .85), (-22, 34, .9, .74), (-36, 29, .7, .66), (-45, 11, .7, .64), (-46, -12, .8, .7), (-39, -32, 1.3, .7), (-32, -52, 1.4, 0)]),
              dict(i=-1, p=[(15, 18, 1.3, .8), (27, 10, .8, .7), (34, -8, .9, .78), (32, -28, 1.4, .75), (27, -52, 1.4, 0)])],
           v=[(4, 1, 9, .13, -28, 30), (5, -1, 7, .13, -36, 12)], patch=[(0, 21, 15, 8, .40), (-1, 63, 5, 4, .30)]),
 # two horns like a V; a thread falls off the tip of the front one
 'C': dict(s=[dict(p=[(-5, -34, 8, .7), (-7, 4, 8, 1.1), (-11, 22, 5.2, 1.15), (-16, 39, 2.5, 1.05), (-19, 55, 1.2, .9), (-20, 71, .7, .5), (-18, 90, .4, 0)]),
              dict(p=[(6, -34, 8, .7), (8, 6, 7.6, 1.1), (14, 22, 4.9, 1.15), (21, 38, 2.6, 1.05), (29, 54, 1.3, .95), (36, 71, .7, .55), (41, 90, .4, 0)]),
              dict(i=1, p=[(29, 54, 1.0, .85), (38, 42, .7, .62), (44, 22, .6, .56), (44, 0, .8, .62), (38, -22, 1.2, .75), (30, -46, 1.8, .35), (29, -52, 1, 0)]),
              dict(i=1, p=[(-15, 37, 1.1, .8), (-27, 37, .8, .66), (-38, 23, .7, .6), (-43, 2, .7, .64), (-39, -20, 1.1, .75), (-31, -46, 1.8, .4), (-30, -52, 1, 0)])],
           v=[(2, 1, 8, .12, -26, 44), (3, 1, 8, .12, -26, 34)], patch=[(0, 24, 15, 7, .46)]),
 # a tongue that has opened in the middle: two bright rims that meet in one thin tip, a wisp on each side
 'D': dict(s=[dict(p=[(-11, -34, 6, .7), (-13, 4, 5.4, 1.1), (-13, 24, 3.4, 1.15), (-9, 42, 2.0, 1.1), (-2, 57, 1.6, 1.05)]), dict(p=[(11, -34, 7, .7), (12, 4, 6.8, 1.1), (12, 23, 5.2, 1.15), (8, 41, 3.0, 1.1), (-1, 58, 1.8, 1.05)]),
              dict(p=[(-1, 56, 2.0, 1.05), (1, 70, 1.1, .8), (4, 87, .7, .4), (7, 106, .4, 0)]), dict(p=[(-14, 18, 2.2, 1.0), (-22, 30, 1.3, .9), (-29, 45, .8, .6), (-33, 62, .4, 0)]),
              dict(i=1, p=[(-21, 29, 1.0, .75), (-33, 22, .7, .62), (-41, 4, .7, .62), (-40, -18, 1.0, .72), (-32, -42, 1.7, .5), (-30, -52, 1, 0)]),
              dict(i=-1, p=[(14, 20, 1.6, .9), (26, 24, .8, .72), (37, 14, .7, .64), (42, -6, .8, .68), (37, -28, 1.3, .7), (30, -52, 1.4, 0)])],
           v=[(4, 1, 8, .12, -30, 24), (5, -1, 8, .13, -36, 20)], patch=[(0, 18, 14, 7, .34), (-1, 57, 5, 4, .26)]),
}
# (his body: the coat reaches back to x = -31 at y = 65 and to -16 at the belt (y = 122); in front the white robe ends at x = +16; shoulders at y = 166)
SIDE = {
 # the bright light low, beside hips and thighs; in front it bulges out like a leaf, at the back there is a thorn
 'S1': dict(s=[dict(p=[(17, -6, 3, .2), (19, 10, 5, .9), (22, 34, 7.5, 1.05), (24, 60, 8.6, 1.15), (22, 88, 7.6, 1.15), (19, 114, 5.0, 1.0), (18, 138, 2.6, .8), (20, 160, 1.2, .5), (24, 184, .5, 0)]),
               dict(i=-1, p=[(22, -2, .8, 0), (32, 14, 1.0, .85), (43, 34, 1.1, .95), (48, 58, 1.0, .95), (43, 82, 1.0, .95), (33, 103, 1.4, .95), (23, 122, 1.6, .7), (20, 134, 1, 0)]),
               dict(p=[(-24, -6, 2.4, .2), (-29, 14, 4, .9), (-35, 40, 6.4, 1.05), (-38, 66, 7.4, 1.12), (-34, 94, 6.4, 1.1), (-26, 118, 3.8, .95), (-22, 142, 2.0, .75), (-24, 166, 1.0, .4), (-29, 190, .5, 0)]),
               dict(i=1, p=[(-32, 20, .8, .3), (-44, 34, .9, .85), (-52, 56, .8, .9), (-46, 74, 1.0, .92), (-45, 92, 1.0, .85), (-38, 112, 1.2, .8), (-28, 132, 1, 0)]), dict(p=[(-51, 57, 1.0, .85), (-60, 62, .7, .5), (-69, 70, .4, 0)]),
               dict(p=[(42, 84, 1.0, .85), (49, 97, .7, .5), (52, 114, .4, 0)]), dict(p=[(30, 104, 1.0, .8), (39, 122, .7, .55), (42, 142, .5, .3), (39, 164, .4, 0)])],
             v=[(1, -1, 13, .40, 6, 112), (3, 1, 12, .36, 24, 120)], glow=(-4, 78, 44, 62, .30)),
 # the bright light high, beside belt and chest; the legs only have a thin loop
 'S2': dict(s=[dict(p=[(15, -6, 2.2, .2), (17, 12, 3.4, .85), (19, 40, 4.4, .95), (21, 72, 6.6, 1.05), (23, 102, 8.4, 1.15), (22, 128, 7.4, 1.15), (19, 150, 4.6, 1.0), (19, 170, 2.0, .7), (23, 190, .7, 0)]),
               dict(i=-1, p=[(20, 58, .9, 0), (32, 72, 1.1, .9), (42, 92, 1.0, .95), (43, 116, .9, .95), (36, 137, 1.1, .95), (27, 154, 1.4, .8), (22, 170, 1, 0)]), dict(p=[(43, 114, 1.0, .85), (52, 124, .7, .5), (57, 140, .4, 0)]),
               dict(i=-1, p=[(20, 0, 1, 0), (31, 12, .9, .8), (37, 32, .8, .85), (32, 52, .9, .8), (22, 66, 1, 0)]),
               dict(p=[(-23, -6, 2, .2), (-27, 14, 3.4, .85), (-32, 44, 5, .95), (-33, 78, 7, 1.08), (-29, 108, 8, 1.15), (-24, 134, 5.8, 1.08), (-20, 156, 3.0, .85), (-22, 178, 1.2, .4), (-26, 194, .5, 0)]),
               dict(i=1, p=[(-30, 62, 1, 0), (-43, 76, 1.0, .9), (-50, 98, .9, .92), (-46, 122, .9, .9), (-36, 142, 1.1, .85), (-25, 158, 1, 0)]), dict(p=[(-49, 100, .9, .8), (-58, 92, .7, .5), (-66, 78, .4, 0)]),
               dict(i=1, p=[(-28, 6, .9, 0), (-40, 18, .9, .75), (-45, 38, .8, .8), (-38, 58, .9, .7), (-31, 70, .9, 0)])],
             v=[(1, -1, 12, .40, 62, 158), (5, 1, 12, .38, 66, 150)], glow=(-3, 104, 42, 58, .32)),
}
SW, SH = 256, 336; SX, SY = -SW * PX / 2, -6
def side_(job, S=2):
    name, seed = job; D = SIDE[name]
    return draw(SW, SH, SX, SY, D['s'], D['v'], seed, S=S, hairs=1, sparks=0, wob=(2.6, 1.6, .6), extra=lambda X, Y: middle(X, Y, seed, D['glow']), fade=lambda X, Y: ss(Y, -6, 14))
def middle(X, Y, seed, G):              # THE GOLDEN LOOK AROUND HIS MIDDLE: soft light that stands a hand's breadth out from his body, widest at waist and hips; it is never even: it climbs in tongues
    cx, cy, rx, ry, li = G; n = Noise(seed, 400, 700, 26).at(X + 200, Y * .45 + 200); m = Noise(seed + 3, 400, 700, 11).at(X + 200, Y * .3 + 200)
    pts = [(-6, 8), (12, 20), (46, 34), (cy, 38), (cy + 34, 30), (166, 20), (196, 6)]; hw = np.interp(Y, [q[0] for q in pts], [q[1] for q in pts]) * (1 + .20 * n + .07 * m); d = np.maximum(0, np.abs(X - cx) - hw)
    return (.34 + .10 * n) * np.exp(-(d / 7.5) ** 1.5) * ss(Y, -5, 14) * (1 - ss(Y, 150, 190)) + li * np.exp(-(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2) ** 1.5) + .10 * np.exp(-(d / 19) ** 1.6) * ss(Y, -5, 20) * (1 - ss(Y, 140, 186))
def young(seed=4, S=2):
    """THE FIRST MOMENTS OF A FLAME: closed and soft, close round his head; its upper edge hangs in curves between three tips (like the skin between fingers), and the tips go on upwards as wisps"""
    w, h = W * S, H * S; yy, xx = np.mgrid[0:h, 0:w]; X = X0 + (xx + .5) * PX / S; Y = Y0 + (h - yy - .5) * PX / S
    n1, n2, n3 = [Noise(seed + i, 400, 700, q).at(X + 200, Y * .5 + 200) for i, q in enumerate((40, 16, 26))]; U = X + 2.6 * n1 + 1.0 * n2 + .03 * np.maximum(0, Y) * n3
    #        x at the root, how far it leans (per pixel of height), how high the light is pulled up there, how sharp, how high the wisp goes, its light
    F = [(-15, -.24, 16, 4.6, 66, .50), (1, .03, 30, 5.0, 104, .66), (15, .30, 14, 4.6, 60, .48)]
    base = 27 * np.exp(-(U / 23) ** 4) - 34 * (np.abs(U) / 44) ** 3; top = base.copy(); light = np.zeros(X.shape)
    for x0, le, up, sh, hi, li in F:
        d = np.abs(U - x0 - le * np.maximum(0, Y)); top = np.maximum(top, base + up * np.exp(-d / sh) * 1.25); t = np.clip(Y / hi, 0, 1.2); light = np.maximum(light, li * np.exp(-(d / (1.4 + 2.4 * (1 - t).clip(0, 1))) ** 1.35) * np.clip(1 - t, 0, 1) ** .8)
    e = top - Y; soft = 4.6 + .07 * np.maximum(0, Y); plate = 1 / (1 + np.exp(-e / soft * 2.4)); side = np.exp(-(np.abs(U) / (34 + 4 * n1)) ** 4); below = ss(Y, -50, -4)
    body = plate * side * (.66 + .10 * n3 + .30 * np.exp(-(U / 15) ** 2)); L = (body ** 1.6 + light ** 1.6) ** (1 / 1.6) * below + .10 * np.exp(-((Y - 26) / 46) ** 2) * np.exp(-(U / 34) ** 4)
    q = lambda v: v.reshape(H, S, W, S).mean((1, 3)); L = blur(q(L), 1.1); g = blur(L, 9); I = np.clip(1.08 * L + .16 * g, 0, .95); return colour(I, np.clip(.70 * L + .12 * g, 0, 1))
W, H = 256, 400; X0, Y0 = -W * PX / 2, -50
def crown(job, S=2):
    name, seed = job; D = CROWN[name]; r = random.Random(seed); j = lambda v: r.uniform(-v, v); at = {}
    def move(p):                       # points that several threads share stay together
        k = (round(p[0] / 4), round(p[1] / 5)); at.setdefault(k, (j(1.2), j(1.8))); return (p[0] + at[k][0], p[1] + at[k][1], p[2], p[3])
    st = [dict(q, p=[move(p) for p in q['p']]) for q in D['s']]
    base = [(0, -6, 17, 20, .9)] + list(D.get('patch', ()))
    return draw(W, H, X0, Y0, st, D.get('v', ()), seed, S=S, patch=base, sparks=2, wob=(2.4, 1.4, .5), fade=lambda X, Y: ss(Y, -50, -14))
# THE SLASHES AROUND HIM
SPX, RW, RH = 0.5, 512, 176             # (256 x 88 pixels of the user's pictures = 2.15 x 0.74 m)
def swirl(front, seed=11, S=4):
    """fine lines on a flat circle that lies round him, seen from the side: every line runs along a part of the circle, comes out of nothing, is brightest near its end and stops in a sharp tip.
    What of it lies behind him (the upper half) is in swirlB, what lies in front of him in swirlF, so together they go round him"""
    from PIL import ImageDraw
    r = random.Random(seed); w, h = RW * S, RH * S; RX, RY = 118.0, 25.0; core = np.zeros((h, w), 'float32'); at = lambda R, a: (w / 2 + R * RX * math.cos(a) / SPX * S, h / 2 - R * RY * math.sin(a) / SPX * S)
    #      where it begins and ends (degrees, against the clock), how far out, how many fine lines, how wide the bundle is, its light
    B = [(172, 350, .97, 5, .055, 1.0), (205, 372, .80, 4, .050, .85), (150, 262, .88, 3, .035, .70), (268, 398, .64, 3, .045, .75), (-24, 128, .95, 4, .050, .80), (20, 176, .78, 4, .050, .75), (62, 214, .99, 3, .030, .60), (100, 232, .62, 3, .045, .60)]
    for a0, a1, R, n, wide, li in B:
        for k in range(n):
            u = (k / max(1, n - 1) - .5) * 2; ra = R + u * wide + r.uniform(-.006, .006); b0 = a0 + r.uniform(0, 44); b1 = a1 - r.uniform(0, 26) * abs(u); N = 90; q = li * r.uniform(.55, 1.0) * (1 - .35 * abs(u)); th = r.uniform(.45, 1.25) * (1.5 if k == n // 2 else 1)
            im = Image.new('F', (w, h), 0); d = ImageDraw.Draw(im); last = None
            for m in range(N + 1):
                t = m / N; a = math.radians(b0 + (b1 - b0) * t); x, y = at(ra * (1 + .05 * (1 - t)), a); e = t ** 1.5 * (1 - ss_(t, .90, 1.0))
                if last and (math.sin(a) < 0) == front: d.line([last, (x, y)], fill=float(q * (.10 + .90 * e) * min(1, m / 12)), width=max(1, int(round(S * (.35 + 1.5 * th * e)))))
                last = (x, y)
            core = np.maximum(core, np.asarray(im))
    c = core.reshape(RH, S, RW, S).mean((1, 3)); c = blur(c, .35); g = blur(c, 2.4); g2 = blur(c, 7); I = np.clip(1.25 * c + .75 * g + .55 * g2, 0, 1); heat = np.clip(c * 1.5, 0, 1)
    out = np.zeros((RH, RW, 4)); X = np.arange(RW); edge = np.clip(np.minimum(X, RW - 1 - X) / 12.0, 0, 1)
    for k, (a, b) in enumerate(((150, 246), (164, 248), (255, 255))): out[..., k] = a + (b - a) * heat
    out[..., 3] = 255 * I * edge; out[out[..., 3] < 3] = 0; return Image.fromarray(np.clip(out + .5, 0, 255).astype('uint8'), 'RGBA')
def ss_(t, a, b): t = min(1, max(0, (t - a) / (b - a))); return t * t * (3 - 2 * t)
JOBS = [('fire0', None, 4), ('fire1', 'A', 23), ('fire2', 'B', 21), ('fire3', 'C', 27), ('fire4', 'D', 5), ('side1', 'S1', 5), ('side2', 'S2', 8), ('swirlB', 'back', 11), ('swirlF', 'front', 11)]
def one(j):
    name, kind, seed = j; im = young(seed) if not kind else side_((kind, seed)) if kind[0] == 'S' else swirl(kind == 'front', seed) if len(kind) > 2 else crown((kind, seed)); p = os.path.join(sys.argv[1], name + '.png'); im.save(p, optimize=True); return '%s %d x %d %d KB' % ((name,) + im.size + (os.path.getsize(p) // 1024,))
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print(', '.join(ex.map(one, [j for j in JOBS if len(sys.argv) < 3 or j[0] in sys.argv[2:]])))
'''
open(p, 'w').write(doc + head + new.lstrip('\n'))
