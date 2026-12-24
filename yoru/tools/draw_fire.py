"""THE GOLDEN FIRE of Yoru's second form, my own drawing.
  flow1..6  real flames ("his yellow aura also looks like spaghetti with the strings and not like fire"): tongues that grow out of his outline, sway, get thinner on their way up, split and go out above his
            head. White and yellow inside, a soft orange border, thin orange fire and an orange glow round them, empty space between them, a few embers.
            They come from ONE field of soft noise that only drifts upwards, and an envelope that stays where he is: a piece of the field gets hot where it comes past his body and is torn into tongues further
            up. The six pictures are six moments of it. The script moves every picture along with the flow (up by d metres and narrower by exp(-NARROW * d)) while it melts into the next one, three of
            them at a time, so nobody sees the change. After the sixth comes the first one again, but MIRRORED: the left side of the field is the mirror image of the right side, half a loop later. So six
            pictures give twelve steps
usage: draw_fire.py <textures folder> [python lines that change the numbers, for a try]"""
import os, sys, math
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
PW, PH, PXS, Y0 = 320, 512, 0.0054, -0.10
NARROW, LONG, STEPS = 0.25, 1.7, 6      # how fast the flames come together on their way up (per metre), how far they rise in the whole loop (metres), how many pictures: THE SAME NUMBERS ARE IN 8b_second.lua (34)
def ss(a, b, v): v = np.clip((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v)
def prof(y, pts, n=26):
    fine = np.linspace(-.6, 3.6, 841); p = np.array(pts, float); a = np.interp(fine, p[:, 0], p[:, 1]); k = np.hanning(2 * n + 3)[1:-1]; k /= k.sum()
    return np.interp(y, fine, np.convolve(np.pad(a, n, 'edge'), k, 'valid'))
def noise(u, w, fu, kw, seed):              # soft noise; it repeats after LONG in w (kw = how many cells that is)
    r = np.random.default_rng(seed); g = r.uniform(0, 2 * np.pi, (64, kw)); a = u * fu + 31.37; b = w / LONG * kw
    i, j = np.floor(a).astype(int), np.floor(b).astype(int); x, y = a - i, b - j; f = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
    def c(di, dj): q = g[(i + di) % 64, (j + dj) % kw]; return np.cos(q) * (x - di) + np.sin(q) * (y - dj)
    X, Y = f(x), f(y); return 1.55 * ((c(0, 0) * (1 - X) + c(1, 0) * X) * (1 - Y) + (c(0, 1) * (1 - X) + c(1, 1) * X) * Y)
# --- the numbers
SEED = 7                                                    # (which flames: eight were tried, these are the long ones on both sides with a tall one over his head)
WARP = [(1.5, 2, .13), (4.2, 5, .050)]                     # (how fine across, cells in a loop, metres) how the flames sway
MAIN = [(4.8, 2, 1.0), (9.5, 5, .68), (21, 9, .32)]       # the flames themselves: big tongues, smaller ones, frayed edges
FINE = (26, 4, .22)                                         # thin threads of light inside
AMP = 1.12                                                  # how deeply they are torn
HALF = [(-.1, .09), (0, .12), (.3, .17), (.9, .16), (1.3, .115), (1.55, .085), (1.75, .05), (1.88, 0), (3.6, 0)]       # his outline
REACH = [(-.1, .08), (0, .12), (.35, .24), (.8, .34), (1.25, .34), (1.6, .30), (1.9, .27), (2.3, .22), (2.7, .15), (3.6, .1)]   # so far out the flames get
BASE, OUTER = .50, 1.40                                     # how much burns right at his body; how quickly that ends further out
TOP = (1.72, 2.92, 1.50)                                    # the flames go out between these heights
FOOT = (-.03, .32)
EDGE = (-.02, .11)                                          # how soft their edge is
VEIL = (-.42, .10, .30)                                     # the thin orange fire round them
HEAT = (.0, 1.0)                                            # from where on they are yellow, from where on white
STOPS = np.array([0, .16, .34, .52, .74, 1.0]); COL = np.array([(255, 188, 106), (255, 211, 96), (255, 229, 90), (255, 240, 130), (255, 250, 206), (255, 255, 250)], float)      # from the border to the middle
GLOW = [(.012, .50), (.030, 1.6), (.070, 2.0), (.14, 1.1)]; GLOW_MOST = .70; GLOW_COL = np.array([(255, 198, 146), (255, 181, 108), (255, 166, 78)], float); GLOW_AT = np.array([0, .25, .50])
GAPS = (.80, .36, .68)
EMBERS = 9
LID = (2.44, 2.64)
def right(u, w):                                            # the pattern on his right side (the other side is its mirror image, half a loop later)
    s = u + sum(a * noise(u, w, f, k, SEED + 10 + i) for i, (f, k, a) in enumerate(WARP))
    n = sum(a * noise(s, w, f, k, SEED + 20 + i) for i, (f, k, a) in enumerate(MAIN)); t = 1 - 2 * np.abs(noise(s, w, FINE[0], FINE[1], SEED + 30))
    return n, t
def field(t, X, Y):
    w = Y - t * LONG / 2; u = X * np.exp(NARROW * (Y - 1)); m = ss(-.09, .09, u)
    a, b = right(u, w); c, d = right(-u, w + LONG / 2); n, th = a * m + c * (1 - m), b * m + d * (1 - m)
    out = np.clip(np.abs(X) - prof(Y, HALF), 0, None) / prof(Y, REACH)
    base = BASE - OUTER * out ** 1.25 - TOP[2] * ss(TOP[0], TOP[1], Y) ** 1.1
    F = base + AMP * n; return F + FINE[2] * (th - .45) * ss(-.1, .4, F), u, w
def spread(a, r):
    h, w = a.shape; n = int(4 * r / PXS) + 1; fy, fx = np.fft.fftfreq(h + 2 * n)[:, None], np.fft.rfftfreq(w + 2 * n)[None]
    return np.fft.irfft2(np.fft.rfft2(np.pad(a, n)) * np.exp(-2 * (np.pi * r / PXS) ** 2 * (fx ** 2 + fy ** 2)), (h + 2 * n, w + 2 * n))[n:n + h, n:n + w]
def picture(k, three=True):
    X, Y = np.meshgrid((np.arange(PW) + .5 - PW / 2) * PXS, Y0 + (PH - np.arange(PH) - .5) * PXS); t = k / STEPS
    F, u, w = field(t, X, Y); foot = ss(*FOOT, Y); side = 1 - ss(.66, .80, np.abs(X)); lid = 1 - ss(LID[0], LID[1], Y)
    solid = ss(*EDGE, F) * foot * side * lid; veil = VEIL[2] * ss(VEIL[0], VEIL[1], F) * foot * side * lid
    heat = ss(*HEAT, F) * (1 - .45 * ss(1.75, 2.45, Y)); al = solid + veil * (1 - solid)
    r = np.random.default_rng(5); spark = np.zeros_like(X)
    for i in range(EMBERS):
        c, at, z, li = r.choice([-1, 1]) * r.uniform(.12, .50), r.uniform(0, LONG), r.uniform(.0055, .0100), r.uniform(.6, 1)
        for tw in (0, 1):
            for q in range(-2, 4):
                y0 = at + (q + .5 * tw) * LONG; spark = np.maximum(spark, li * np.exp(-((u - (1 - 2 * tw) * c) ** 2 + (w - y0) ** 2) / z ** 2))
    spark *= ss(.2, .7, Y) * (1 - ss(2.0, 2.5, Y)); heat = np.where(spark > solid, .8, heat)
    lit = np.maximum(al, spark); hot = np.where(veil * (1 - solid) > solid, 0.0, heat)
    rgb = np.stack([np.interp(hot, STOPS, COL[:, i]) for i in range(3)], -1)
    shine = np.maximum(solid * (.35 + .65 * heat), spark); g = sum(q * spread(shine, rr) for rr, q in GLOW); g = GLOW_MOST * (1 - np.exp(-g / GLOW_MOST)) * (1 - ss(.66, .85, np.abs(X))) * (1 - ss(2.45, 2.65, Y)) * ss(-.10, .06, Y)
    g = g * (1 - GAPS[0] * ss(GAPS[1], GAPS[2], spread(solid, .055)) * (1 - solid)); c = np.stack([np.interp(g, GLOW_AT, GLOW_COL[:, i]) for i in range(3)], -1); a = lit + g * (1 - lit)
    rgb = (rgb * lit[..., None] + c * (g * (1 - lit))[..., None]) / np.maximum(a, 1e-4)[..., None]
    q = np.clip((1 - np.sqrt(1 - np.clip(a, 0, 1))) / .75, 0, 1) if three else a
    rgb = np.where(a[..., None] > .003, rgb, GLOW_COL[0]); rnd = np.random.default_rng(3).random(q.shape)
    out = np.zeros(q.shape + (4,)); out[..., :3] = rgb + .5; out[..., 3] = np.where(q * 255 < .3, 0, np.floor(q * 255 + rnd)); return Image.fromarray(np.clip(out, 0, 255).astype('uint8'), 'RGBA'), float((solid * (np.abs(X) > prof(Y, HALF))).mean())
def one(k): im, c = picture(k); im.save(os.path.join(sys.argv[1], 'flow%d.png' % (k + 1))); return c
if len(sys.argv) > 2: exec(sys.argv[2])
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: print('share of bright fire %.3f' % np.mean(list(ex.map(one, range(STEPS)))))
