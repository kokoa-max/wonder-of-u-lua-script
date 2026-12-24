"""Draws my own cape, collar and wide sleeves: small pixels (half as big as a pixel of the melon), vertical streaks of light and shade,
strong blue on top and a pale hem, so they go with the user's blue skirt. All shapes are listed here and are the ones the script uses.
usage: python draw_clothes.py <out dir>"""
import sys, os, json
import numpy as np
from PIL import Image
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
# every cloth: canvas, the column over its middle line, rows of the joints for every strip, and its left and right edge from the top joint
# to the hem (all in picture pixels). A strip's own hem can be lower than its neighbour's: "hems"
CLOTH = {
    "cape":   dict(size=(26, 98), axis=19.0, strips=4, links=7, top=3, hems=[94, 94, 94, 94], left=(8.6, 0.0), right=(19.0, 23.0), bulge=1.6),
    "sleeve": dict(size=(24, 38), axis=11.0, strips=3, links=3, top=3, hems=[35, 31, 26], left=(5.0, 0.0), right=(17.0, 21.5), bulge=0.8),
}
def lerp(a, b, u): return a + (b - a) * u
def smooth(u): u = np.clip(u, 0, 1); return u * u * (3 - 2 * u)
def edge(c, k, y):
    """where the cloth's left or right edge is in row y: it opens quickly under the top and then more slowly, like cloth that hangs"""
    a, b = c[k]; u = np.clip((np.asarray(y, float) - c["top"]) / (max(c["hems"]) - c["top"]), 0, 1); s = -1 if k == "left" else 1
    return lerp(a, b, u) + s * c["bulge"] * np.sin(np.pi * u) * (1 if k == "left" else .4)
def noise(rng, h, w, ky, kx):
    """soft noise: ky, kx = how many pixels one patch is high and wide"""
    g = rng.random((int(h / ky) + 3, int(w / kx) + 3)); y, x = np.mgrid[0:h, 0:w]; fy, fx = y / ky, x / kx; iy, ix = fy.astype(int), fx.astype(int); uy, ux = smooth(fy - iy), smooth(fx - ix)
    return (g[iy, ix] * (1 - uy) + g[iy + 1, ix] * uy) * (1 - ux) + (g[iy, ix + 1] * (1 - uy) + g[iy + 1, ix + 1] * uy) * ux
def ramp(P, v):
    P = np.array(P, float); v = np.clip(v, 0, 1) * (len(P) - 1); i = np.clip(v.astype(int), 0, len(P) - 2); u = (v - i)[..., None]; return P[i] * (1 - u) + P[i + 1] * u
BLUE = [(26, 36, 70), (40, 58, 106), (62, 90, 162), (84, 122, 214), (122, 166, 255)]; PALE = [(66, 78, 114), (92, 106, 146), (122, 137, 178), (152, 167, 210), (186, 199, 236)]
NAVY = [(18, 24, 48), (30, 42, 80), (44, 64, 118), (60, 88, 160), (90, 126, 212)]
def paint(size, inside, u, v, seed, top, folds, pale_from, hem_dark=0):
    """u = 0..1 across the cloth, v = 0..1 from the top to the hem"""
    w, h = size; rng = np.random.default_rng(seed); f = np.zeros((h, w))
    for amp, n, ph, bend in folds: f += amp * np.sin(2 * np.pi * (n * u + ph + bend * v))
    streak = noise(rng, h, w, 13, 1.0) - .5; patch = noise(rng, h, w, 20, 4.5) - .5
    val = .48 + .24 * f + .42 * streak + .30 * patch - .10 * smooth((v - .35) / .2) * (1 - smooth((v - .6) / .25))
    # the rim is darker, so the cloth looks round
    val -= .26 * np.exp(-((u) / .10) ** 2) + .20 * np.exp(-((1 - u) / .10) ** 2)
    m = smooth((v - pale_from + .16 * (noise(rng, h, w, 9, 1.6) - .5)) / .30)
    rgb = ramp(top, val) * (1 - m[..., None]) + ramp(PALE, val + .06) * m[..., None]
    rgb *= (1 - .16 * smooth((v - .93) / .07))[..., None]
    a = np.dstack([rgb, np.where(inside, 255, 0)]); return Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8), "RGBA")
def cloth(name, seed, top, folds, pale_from):
    c = CLOTH[name]; w, h = c["size"]; y, x = np.mgrid[0:h, 0:w] + .5; l, r = edge(c, "left", y), edge(c, "right", y); u = np.clip((x - l) / (r - l), 0, 1)
    # the hem of every column: the strips' own hems joined by a slanted line, with small notches where the folds are
    rng = np.random.default_rng(seed + 1); n = c["strips"]; mids = [(i + .5) / n for i in range(n)]; cols = (np.arange(w) + .5); base = np.interp((cols - l[-1]) / (r[-1] - l[-1]), mids, c["hems"])
    hem = np.floor(base + 1.4 * np.sin(cols * 1.9 + seed) * rng.random(w)); hem = np.minimum(hem, h - .5)
    inside = (x > np.floor(l + .5)) & (x < np.floor(r + .5)) & (y < hem[None, :]); v = np.clip((y - c["top"]) / (hem[None, :] - c["top"]), 0, 1)
    im = paint((w, h), inside, u, v, seed, top, folds, pale_from); im.save(os.path.join(OUT, name + ".png")); return im
cloth("cape", 11, NAVY, [(.75, 2.6, .10, .22), (.35, 5.2, .55, -.15)], .66)
cloth("sleeve", 23, BLUE, [(.70, 1.7, .12, .15), (.35, 3.9, .40, .0)], .56)
# the upper sleeve: a tube round the upper arm, with a round shoulder
w, h = 13, 33; y, x = np.mgrid[0:h, 0:w] + .5; top = 5.5; r = 6.4 - .5 * smooth(y / h); half = np.where(y < top, np.sqrt(np.clip(1 - ((top - y) / top) ** 2, 0, 1)) * r, r); d = np.abs(x - w / 2)
im = paint((w, h), d < half, np.clip((x - w / 2 + r) / (2 * r), 0, 1), y / h * .5, 31, BLUE, [(.7, 1.2, .16, .1), (.3, 3.1, .5, .0)], 2); im.save(os.path.join(OUT, "upper.png"))
# the collar: a short shoulder cape with a pale rim and a gold clasp on the chest
w, h = 26, 15; y, x = np.mgrid[0:h, 0:w] + .5; u = (x - w / 2) / (w / 2); rise = 4.2 * np.abs(u) ** 1.7; low = 12.6 - 3.4 * np.abs(u) ** 2.2 + .9 * np.sin(x * 1.3); on = (y > 1.2 + rise) & (y < low) & (np.abs(u) < .97)
im = paint((w, h), on, (u + 1) / 2, y / h * .5, 47, NAVY, [(.7, 3.1, .05, .2), (.3, 6.3, .4, .0)], 2); A = np.array(im)
rim = on & ~(np.roll(on, -1, 0)); A[rim, :3] = (150, 166, 212); up = on & ~(np.roll(on, 1, 0)); A[up, :3] = (96, 116, 172)
GOLD = {"o": (92, 62, 22), "m": (206, 158, 58), "l": (252, 222, 128), "d": (150, 104, 34)}
for j, row in enumerate(("oooo", "omlo", "omdo", "oooo")):
    for i, ch in enumerate(row): A[5 + j, 17 + i] = (*GOLD[ch], 255)
Image.fromarray(A, "RGBA").save(os.path.join(OUT, "collar.png"))
json.dump({k: {q: v for q, v in c.items()} for k, c in CLOTH.items()}, open(os.path.join(OUT, "shapes.json"), "w"))
print("drawn:", sorted(os.listdir(OUT)))
