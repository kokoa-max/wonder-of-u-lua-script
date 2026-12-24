"""Cuts the user's skirt picture into the pieces the script moves: a top piece that stays on the waist, and 6 strips of 6 links.
Every piece is a window on the untouched picture. Neighbours overlap and show the same pixels there, so the skirt at rest is exactly
the picture; the cut edges inside the skirt fade out over one pixel, the outline of the skirt stays hard.
usage: python cut_skirt.py <skirt.png> <out dir>      (saved 4 times as big, so its pixels stay sharp in the game)"""
import sys, os
import numpy as np
from PIL import Image
SRC, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True)
K, N, M = 4, 6, 6                                   # enlargement, strips, links
TOP, STEP, BOTTOM = 4, 12, 76                       # rows (in picture pixels): first joint, link length, hem
WIN_W, WIN_H, SIDE, UP = 12, 18, 3, 3               # size of a strip's window; how far it reaches over its neighbours
YOKE = (24, 12, 9)                                  # the top piece: width, height, and the row where it starts to fade
left = lambda y: np.maximum(0, 4.6 * (1 - (np.asarray(y, float) - TOP) / 46)); right = lambda y: np.minimum(24, 22 + 2 * (np.asarray(y, float) - TOP) / 20)
im = Image.open(SRC).convert("RGBA"); assert im.size == (24, 76), im.size
A = np.array(im.resize((24 * K, 76 * K), Image.NEAREST)).astype(float); H, W = A.shape[:2]
def bleed(a):
    """give see-through pixels the colour of the nearest cloth, so no dark rim shows when the game smooths the picture"""
    rgb, ok = a[..., :3].copy(), a[..., 3] > 0
    for _ in range(40):
        if ok.all(): break
        s, n = np.zeros_like(rgb), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            r, o = np.roll(rgb, (dy, dx), (0, 1)), np.roll(ok, (dy, dx), (0, 1)); s += r * o[..., None]; n += o
        new = ~ok & (n > 0); rgb[new] = s[new] / n[new][:, None]; ok |= new
    return rgb
RGB = bleed(A); PAD = 80; big = np.zeros((H + 2 * PAD, W + 2 * PAD, 4)); big[..., :3] = np.pad(RGB, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge"); big[PAD:-PAD, PAD:-PAD, 3] = A[..., 3]
yy, xx = np.mgrid[0:big.shape[0], 0:big.shape[1]]; Y, X = (yy - PAD + .5) / K, (xx - PAD + .5) / K      # every saved pixel's place in the picture
fade = lambda d, reach: np.clip(reach - d, 0, 1)      # d = how far outside of its own part: 1 up to reach-1, 0 from reach on
def window(cx, cy, w, h, mask):
    x0, y0 = round(cx * K - w * K / 2) + PAD, round(cy * K - h * K / 2) + PAD; q = big[y0:y0 + h * K, x0:x0 + w * K].copy(); q[..., 3] *= mask[y0:y0 + h * K, x0:x0 + w * K]
    return Image.fromarray(np.round(q).astype(np.uint8), "RGBA"), (x0 - PAD, y0 - PAD)
P = {}
for i in range(1, N + 1):
    xl, xr = left(Y) + (right(Y) - left(Y)) * (i - 1) / N, left(Y) + (right(Y) - left(Y)) * i / N
    m = (1 if i == 1 else fade(xl - X, SIDE)) * (1 if i == N else fade(X - xr, SIDE))
    for j in range(1, M + 1):
        y0, y1 = TOP + (j - 1) * STEP, TOP + j * STEP; mid = lambda y: left(y) + (right(y) - left(y)) * (i - .5) / N
        mm = m * fade(y0 - Y, UP) * (1 if j == M else fade(Y - y1, UP)); P[(i, j)] = window((mid(y0) + mid(y1)) / 2, (y0 + y1) / 2, WIN_W, WIN_H, mm)
P["yoke"] = window(YOKE[0] / 2, YOKE[1] / 2, YOKE[0], YOKE[1], fade(Y - YOKE[2], 2) if False else np.clip((YOKE[2] + 2 - Y) / 2, 0, 1))
for k, (q, _) in P.items(): q.save(os.path.join(OUT, "yoke.png" if k == "yoke" else "s_%d%d.png" % k))
# put it back together, as the game would draw it at rest
c = Image.new("RGBA", (W + 200, H + 200), (0, 0, 0, 0))
for i in range(1, N + 1):
    for j in range(1, M + 1): q, (x, y) = P[(i, j)]; c.alpha_composite(q, (x + 100, y + 100))
q, (x, y) = P["yoke"]; c.alpha_composite(q, (x + 100, y + 100)); c = np.array(c).astype(int)[100:-100, 100:-100]; a = A.astype(int); on = a[..., 3] > 0
print("pieces:", len(P), "| put together again: biggest colour difference %d of 255, biggest see-through difference %d of 255, cloth outside the outline: %d pixels" % (np.abs(c - a)[on][:, :3].max(), np.abs(c - a)[on][:, 3].max(), ((c[..., 3] > 0) & ~on).sum()))
print("joints (row, left, right):", [(TOP + j * STEP, round(float(left(TOP + j * STEP)), 2), round(float(right(TOP + j * STEP)), 2)) for j in range(M + 1)])
