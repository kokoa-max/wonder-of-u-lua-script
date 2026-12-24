# RIBBONS OF LIGHT that wind up round him. Every ribbon is a smooth curve x(w) in a pattern that only drifts upwards (w = height - way), so neighbouring pictures lie on each other.
# After half of its loop the pattern is its own mirror image: ribbons made of odd waves (1, 3, 5 per loop) are that by themselves; every lick gets a mirrored twin half a loop further.
import numpy as np
PW, PH, PXS, Y0 = 256, 512, 0.0054, -0.10
TAU = 2 * np.pi
def grid(q=1): return np.meshgrid((np.arange(PW // q) + .5 - PW / q / 2) * PXS * q, Y0 + (PH - (np.arange(PH // q) + .5) * q) * PXS)
def ss(a, b, v): v = np.clip((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v)
def prof(y, pts, n=30):
    fine = np.linspace(-.6, 3.6, 841); p = np.array(pts, float); a = np.interp(fine, p[:, 0], p[:, 1]); k = np.hanning(2 * n + 3)[1:-1]; k /= k.sum()
    return np.interp(y, fine, np.convolve(np.pad(a, n, 'edge'), k, 'valid'))
def blur(a, s):
    r = int(3 * s + 1); k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum()
    a = np.apply_along_axis(lambda q: np.convolve(np.pad(q, r), k, 'valid'), 0, a); return np.apply_along_axis(lambda q: np.convolve(np.pad(q, r), k, 'valid'), 1, a)
K = dict(L=1.7, C=.25,
  # ribbons that wind from side to side: waves {how many a loop (odd): (reach, turn)}, half thickness (m), how much it breathes, its turn, light, which way
  R=[({1: (.31, .0), 3: (.055, .6), 5: (.010, 2.)}, .019, .35, .3, 1.0, 'main'), ({1: (.41, 1.30), 3: (.060, 5.0), 5: (.016, 4.)}, .0085, .4, 4.0, .85, 'thread')],
  # ribbons that stay on their side (each has a mirrored twin on the other side, half a loop further): distance, waves {1, 2, 3 ..}
  Q=[(.20, {1: (.09, .9), 2: (.070, 2.1), 3: (.030, .4)}, .017, .35, 2.2, 1.0, 'main'), (.31, {1: (.06, 3.6), 2: (.075, .3), 3: (.030, 2.0)}, .0075, .4, 1.0, .75, 'thread')],
  # licks: from which ribbon, where it leaves it (part of the loop), how long (m), how far it swings away (+ = to the right), half thickness, light
  K=[('R', 0, .08, .55, .17, .0085, .85), ('Q', 0, .54, .50, .15, .0080, .8), ('R', 0, .40, .50, -.15, .0075, .75)],
  # how far the ribbons lie from his middle at every height: out at the hips, in at the neck, out of the crown again
  way=dict(main=[(-.6, .74), (0, .82), (.35, .94), (.8, 1.05), (1.2, .92), (1.55, .60), (1.8, .43), (2.1, .48), (2.45, .60), (3.0, .66), (3.6, .66)],
           thread=None),        # (None: exactly along the flow, exp(-C (height - 1)): a fine line would be seen twice for a moment otherwise)
  # how thick at every height: broad where the tongues grow out of the crown, fine at the end
  fat=dict(main=[(-.6, .6), (0, .7), (.6, 1.0), (1.2, 1.15), (1.6, 1.9), (1.85, 2.1), (2.1, 1.35), (2.4, .75), (2.7, .55), (3.6, .5)], thread=[(-.6, .7), (0, .8), (.8, 1), (1.6, 1), (2.2, .85), (2.6, .6), (3.6, .6)]),
  top=(1.92, 2.54), foot=(-.02, .50), threadfoot=(.08, .85), cool=(1.74, 2.46), licks=.060, lickh=(1.15, 1.75), embers=.8, body=1.0, halo=.30, rim=1.0, back=.045)
def waves(m, w, L): return sum(a * np.sin(TAU * j * w / L + f) for j, (a, f) in m.items())
def tooth(q): q = q - np.floor(q); return ss(0, .72, q) * (1 - ss(.72, 1.0, q))      # a lick: grows slowly, turns in quickly
def light(t, X, Y, k=K):
    """t = 0..1: through the seven pictures; 1..2 the same mirrored"""
    L = k['L']; w = Y - t * L / 2; h = abs(float(Y[0, 0] - Y[1, 0])); left = np.ones_like(X); soft = np.zeros_like(X); y1 = Y[:, 0]; w1 = w[:, 0]
    way = {n: prof(y1, q) if q else np.exp(-k['C'] * (y1 - 1)) for n, q in k['way'].items()}; fat = {n: prof(y1, q) for n, q in k['fat'].items()}
    def lay(x, th, li):                                 # x(y), half thickness (y), light (y) of one curve
        nonlocal left, soft
        sl = np.gradient(x, -h); d = np.abs(X - x[:, None]) / np.sqrt(1 + sl ** 2)[:, None]; th = np.maximum(th, 1e-4)[:, None]; li = li[:, None]
        left = left * (1 - li * np.exp(-(d / th) ** 2 * .9)); soft = 1 - (1 - soft) * (1 - .55 * li * np.exp(-(d / (th * 1.15 + .024)) ** 2))
    C_ = []                                             # every curve as (x(w), thickness(w), light(w), way), the twins too
    def curve(c, m, th, br, tu, li, way_, half, w): sg = 1 - 2 * half; v = w + half * L / 2; return sg * (c + waves(m, v, L)), th * (1 + br * np.sin(2 * TAU * v / L + tu)), li * (.80 + .20 * np.sin(2 * TAU * v / L + tu + .8)), way_
    for m, th, br, tu, li, wy in k['R']: C_.append(curve(0, m, th, br, tu, li, wy, 0, w1))
    for c, m, th, br, tu, li, wy in k['Q']: C_ += [curve(c, m, th, br, tu, li, wy, h_, w1) for h_ in (0, 1)]
    for x, th, li, wy in C_: lay(x * way[wy], th * fat[wy], li * (ss(*k['threadfoot'], y1) if wy == 'thread' else 1))
    for kind, i, at, ln, out, th, li in k['K']:
        r = k['R'][i] if kind == 'R' else k['Q'][i]; c, m, wy = (0, r[0], r[5]) if kind == 'R' else (r[0], r[1], r[6])
        for half in range(2):                           # (the lick and its mirrored twin half a loop further)
            sg = 1 - 2 * half
            for n in range(-3, 5):
                a0 = (at + n - .5 * half) * L; u = (w1 - a0) / ln; q = np.clip(u, 0, 1)
                if u.max() < -.02 or u.min() > 1.02: continue
                f = lambda w_: sg * (c + waves(m, w_ + half * L / 2, L))
                x = (f(w1) * (1 - ss(0, .9, q)) + (f(a0 + 0 * w1) + sg * out * .55) * ss(0, .9, q) + sg * out * .45 * np.sin(np.pi * q ** 1.3)) * way[wy]      # (leaves the ribbon along it, swings out, comes back a little)
                on = ss(0, .22, u) * (1 - ss(.45, 1.0, u)); lay(x, th * (1.25 - .45 * q) * np.sqrt(fat[wy]), li * on * ss(*k['lickh'], y1))
    # embers: tiny round sparks that drift up with it
    r = np.random.default_rng(5); narrow = np.exp(-k['C'] * (Y - 1)); u_ = X / narrow
    for i in range(7):
        c, at, z, li = r.choice([-1, 1]) * r.uniform(.16, .46), r.uniform(0, L), r.uniform(.0055, .0095), k['embers'] * r.uniform(.6, 1)
        for half in (0, 1):
            for n in range(-2, 4):
                y0 = at + (n + .5 * half) * L; d2 = ((u_ - (1 - 2 * half) * c) ** 2 + (w - y0) ** 2) / z ** 2
                if abs(y0 - (w1.max() + w1.min()) / 2) < 1.7: left = left * (1 - li * np.exp(-d2)); soft = 1 - (1 - soft) * (1 - .4 * li * np.exp(-d2 / 6))
    core = 1 - left
    # the light at his body: soft tongues that lick up along him; bright at him, orange where they end, and empty space beside them
    half = prof(Y, [(-.6, .04), (0, .09), (.45, .16), (.9, .19), (1.35, .15), (1.62, .10), (1.80, .05), (2.0, .0), (3.6, 0)])
    q = w / L * 3 + (X < 0) * 1.5; lick = .35 + .65 * tooth(q + .15) + .35 * tooth(q * 2 / 3 + .5) * 0
    near = np.clip(np.abs(X) - half * .90, 0, None) / (k['licks'] * prof(Y, [(-.6, .5), (0, .6), (.5, 1), (.95, 1.15), (1.35, 1), (1.7, .8), (2.1, .5), (3.6, .5)]) * lick)
    high = prof(Y, [(-.6, 0), (0, .25), (.35, .85), (.7, 1), (1.15, 1), (1.5, .9), (1.75, .5), (1.95, 0), (3.6, 0)], 30)
    body = k['body'] * np.exp(-near ** 2 * .9) * high
    halo = k['halo'] * np.exp(-((X / .17) ** 2 + ((Y - 1.76) / .24) ** 2))
    return core, soft, body, halo
#            orange border ........................... gold ................. nearly white
STOPS = np.array([0, .14, .34, .56, .80, 1.0]); COL = np.array([(255, 96, 22), (255, 124, 34), (255, 168, 62), (255, 208, 104), (255, 236, 164), (255, 251, 220)], float)
def paint(core, soft, body, halo, X, Y, k=K):
    fade = ss(*k['foot'], Y) * (1 - ss(*k['top'], Y)) * (1 - ss(.56, .67, np.abs(X)))
    cool = .25 + .75 * (1 - ss(*k['cool'], Y)) * ss(k['foot'][0], k['foot'][1] + .1, Y); core = core * (.55 + .45 * cool); soft = soft * (.5 + .5 * cool)
    c = core; L = [(ss(.10, .42, c), np.clip(c * 1.02 - .02, 0, 1) * cool), (np.clip(k['rim'] * 1.0 * soft, 0, .85), .02 + .30 * soft), (np.clip(1.1 * ss(0, .8, body), 0, 1), np.clip(.06 + .74 * body, 0, 1)), (np.clip(halo, 0, .6), .05 + .2 * halo)]
    left, al, bb = 1.0, 0.0, 0.0
    for q, w in L: bb = bb + left * q * w; al = al + left * q; left = left * (1 - q)
    bb = np.where(al > 1e-4, bb / np.maximum(al, 1e-4), 0); rgb = np.stack([np.interp(bb, STOPS, COL[:, i]) for i in range(3)], -1) / 255
    return np.concatenate([rgb, np.clip(al * fade, 0, 1)[..., None]], -1)
def picture(t, k=K, q=1): X, Y = grid(q); return paint(*light(t, X, Y, k), X, Y, k)
