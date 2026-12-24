# a mock-up of the new white cut, before it is in the script: mock.py <out.png> <variant> <t,t,...> [columns] [width]
import sys, json, os, math, random
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
W, H = 1284, 576
MINE = 'yoru/v18/tex/'; _tex, MY = tex, {}
def tex(kind):
    if kind in MY: return MY[kind]
    if os.path.exists(MINE + kind + '.png'): MY[kind] = Image.open(MINE + kind + '.png').convert('RGBA'); return MY[kind]
    return _tex(kind)
T = 1 / 51.1
BASE = json.load(open('yoru/film/white.json')); B0 = BASE[120]['s']                    # (the black world of version 17: he in white, the melons in black)
FIG = [q for q in B0 if q[0] == 'fig'][0]; LIV = [q for q in B0 if q[0].startswith('melon') or q[0] == 'box']
def cl(v, a=0., b=1.): return max(a, min(b, v))
def ease(k): k = cl(k); return k * k * (3 - 2 * k)
def out(k, p=3): return 1 - (1 - cl(k)) ** p
def pw(t, *P):                                              # a value along the time: (t, v), (t, v) ...
    if t <= P[0][0]: return P[0][1]
    for (a, u), (b, v) in zip(P, P[1:]):
        if t <= b: return u + (v - u) * ease((t - a) / (b - a))
    return P[-1][1]
EF = {'smoke': (320, 208), 'shards': (320, 320), 'stain1': (68, 98), 'stain2': (46, 80), 'stain3': (44, 80), 'stain4': (44, 68), 'gore3': (243, 182), 'gore4': (404, 298), 'gore2': (154, 108), 'whirlF1': (512, 136), 'whirlB1': (512, 136), 'whirlF2': (512, 136)}
random.seed(4)
def items(t, var, f=1, x=0., y=0.):
    L = []; add = lambda k, X, Y, a, sx, sy, c, al, o: al is not None and al > .02 and L.append([k, X, Y, a, sx, sy, tuple(c), min(1, al), o])
    k_ = 1 - (1 - cl(t / .24)) ** 3; z = .17 * (Z / .17) ** k_ * (1 + .035 * t); w_ = cl((z - Z) / (.17 - Z)) if z < Z else 0
    cx, cy = lerp_(x + f * var['cam'], x + .15 * f, w_), lerp_(y + Z * UP, 1.46, w_)
    g = pw(t, (0, .96), (.42, .94), (.58, .60), (1.4, .70)); add('beam', cx, cy, 0, 3.6, 18, (g, g, g * .985), 1.0, 7890)                                  # the pale world
    I = var['ink']; al = pw(t, (0, 1), (.50, 1), (.76, 0)); grow = 1 + .10 * t                                                                             # the ink
    add('night', x + f * I[0], y + I[1], I[4], f * I[2] * grow, I[3] * grow, (.03, .03, .03), al, 7900)
    for i, (dx, dy, rot, s, fl) in enumerate(var['wisp']):                                                                                                 # its burning edge and what is left of it: the flames in black
        k = pw(t, (0, .0), (1.0, 1)); a = pw(t, (0, .9), (.55, .95), (.98 + .04 * i, 0)); s1 = s * (1 + .35 * k)
        add('flow%d' % (i + 1), x + f * (dx + .9 * k * math.cos(math.radians(rot + 90))), y + dy + .9 * k * math.sin(math.radians(rot + 90)), rot * f, s1 * .276 * fl, s1 * .276, (.03, .03, .03), a, 7941 + 2 * i)
    if t < .52:                                                                                                                                             # what is in the way: black, then gone
        for q in LIV: L.append(q[:6] + [(.02, .02, .02), q[7], 7920])
    S = var['cut']; th = pw(t, (0, 1.30), (.10, 1.10), (.26, .74), (.44, .42), (.60, .22), (1.25, .20), (1.42, .0)); a = S[2] * f; m = 36 / (504 * T)        # the cut
    add('wcut', x + f * S[0], y + S[1], a, m * f, th / (44 * T), (1, 1, 1), pw(t, (1.25, 1), (1.42, 0)), 8000)
    d = pw(t, (.44, 0), (.62, 1)); add('trail', x + f * S[0], y + S[1], a, 40 / (512 * T) * f, .20 * d / (LT * T), (.22, 1, 1), cl(d * 9) * pw(t, (1.25, 1), (1.42, 0)), 8803)
    # blue mist where the cut came down
    for i, (dx, dy, w, hh) in enumerate(var.get('mist', [])):
        k = cl((t - .10) / .85); add('smoke', x + f * (dx + 1.2 * out(k)), y + dy, 0, w * (.7 + .5 * out(k)) / (320 * T) * (1 if i else -1), hh / (208 * T), (.42, .50, 1), .95 * cl(t / .10) * (1 - k ** 1.6), 8010)
    # black strokes round him: the way his sword went
    for i, (kind, dx, dy, w, hh, rot, c, t0, t1) in enumerate(var.get('strokes', [])):
        k = cl((t - t0) / (t1 - t0)); 
        if 0 < k < 1 or t0 == 0 == t: add(kind, x + f * dx, y + dy, rot * f, f * w * (.9 + .15 * k) / (512 * T), hh / (136 * T), c, (1 - k ** 2), 8950 if kind[5] == 'F' else 7957)
    # what is left of everybody: ink that dries up
    j = 0
    for i, (vx, vy) in enumerate(BLOTS):
        k = cl((t - .50 - .03 * i) / .80)
        if 0 < k < 1:
            n = 'stain%d' % (i % 4 + 1); w, h = EF[n]; s = 1.7 / (h * T) * (.8 + .35 * out(k)); add(n, vx + .25 * out(k), vy + .1, 20 * i, s * 1.15, s, (0, 0, 0), 1 - k ** 1.5, 8890)
            if i < 2: n = 'gore%d' % (3 + i); w, h = EF[n]; s = 2.6 / (w * T) * (.6 + .7 * out(k)); add(n, vx + .9 * out(k), vy + .3, 25 * (1 - 2 * i), s, s, (0, 0, 0), 1 - k, 8950)
    k = cl((t - .30) / 1.1)
    if 0 < k < 1: add('shards', cx + 1.0, cy - .3 * k, 12 * k, 11 / (320 * T) * 1.3, 7.5 / (320 * T), (0, 0, 0), .85 * cl(k * 8) * (1 - k ** 3), 9080)
    q = list(FIG); q[1] = x + (q[1] - 0) * f; q[4] = q[4] * f; L.append(q)
    return {"cam": (cx, cy, z), "s": L, "cx": 0}
def lerp_(a, b, k): return a + (b - a) * k
Z, UP, LT = 4.9, .60, 20
BLOTS = [(3.1, .9), (5.0, .8), (1.9, .5), (-2.6, .7), (7.0, .6)]
W1 = (1, 1, 1); BK = (.02, .02, .02)
V = {
 'front': dict(cam=1.8, ink=(4.3, 3.6, 1.40, 2.7, 0), cut=(5.0, 1.4, -19), wisp=[(-1.4, 1.4, 62, 6.0, 1), (-1.5, 3.8, 48, 6.6, -1), (-.8, 6.2, 70, 6.2, 1), (9.4, 2.0, -66, 5.6, 1), (9.2, 5.0, -50, 6.0, -1), (4.0, 5.8, 10, 5.2, 1)],
     mist=[(2.6, .75, 6.5, 1.5), (5.4, .9, 6.0, 1.3)], strokes=[('whirlF1', .6, .9, 5.0, 1.4, 8, BK, 0, .55), ('whirlB1', .3, 1.2, 4.4, 1.9, 14, BK, 0, .45), ('whirlF2', .8, 1.0, 6.4, 3.4, 20, W1, 0, .32)]),
 'video': dict(cam=-1.2, ink=(-2.9, 3.6, 1.40, 2.7, 0), cut=(-2.6, 2.6, 25), wisp=[(2.4, 1.2, -62, 6.0, 1), (2.6, 3.6, -48, 6.6, -1), (1.9, 6.0, -70, 6.2, 1), (-8.0, 2.0, 66, 5.6, 1), (-7.8, 5.0, 50, 6.0, -1), (-2.6, 5.8, 20, 5.2, 1)],
     mist=[(-2.6, .75, 6.5, 1.5), (-.4, .9, 5.0, 1.3)], strokes=[('whirlF1', .9, .9, 5.0, 1.4, 8, BK, 0, .55), ('whirlB1', .6, 1.2, 4.4, 1.9, 14, BK, 0, .45), ('whirlF2', .8, 1.0, 6.4, 3.4, 20, W1, 0, .32)]),
}
if __name__ == '__main__':
    o, v, TT = sys.argv[1], sys.argv[2], [float(q) for q in sys.argv[3].split(',')]; cols = int(sys.argv[4]) if len(sys.argv) > 4 else 3; w = int(sys.argv[5]) if len(sys.argv) > 5 else 640; I = []
    for t in TT:
        im = picture(items(t, V[v]), 0, 0, 0); im = im.resize((w, H * w // W), Image.LANCZOS); label(im, '%s  %.2f s' % (v, t), small, 8, 8); I.append(im)
    r = (len(I) + cols - 1) // cols; s = Image.new('RGB', (cols * (w + 4), r * (I[0].height + 4)), (200, 30, 30))
    for k, i in enumerate(I): s.paste(i, (k % cols * (w + 4), k // cols * (i.height + 4)))
    s.save(o); print(s.size)
