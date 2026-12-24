"""Cuts the cape and the sleeve into the pieces the script moves: strips side by side, each a chain of links. Every piece is a window on the
picture; neighbours overlap and show the same pixels there, so the cloth at rest is exactly the picture. Inner edges fade over one pixel,
the outline stays hard. Saved 4 times as big, so the pixels stay sharp in the game.
usage: python cut_clothes.py <art dir> <textures dir>"""
import sys, os, json
import numpy as np
from PIL import Image
ART, OUT = sys.argv[1], sys.argv[2]; os.makedirs(OUT, exist_ok=True); K, SIDE, UP = 4, 3, 3; PAD = 80
SHAPES = json.load(open(os.path.join(ART, "shapes.json"))); WINDOW = {"cape": (14, 19), "sleeve": (16, 18)}; LETTER = {"cape": "c", "sleeve": "v"}
fade = lambda d, reach: np.clip(reach - d, 0, 1)
def bleed(a):
    """give see-through pixels the colour of the nearest cloth, so no dark rim shows when the game smooths the picture"""
    rgb, ok = a[..., :3].copy(), a[..., 3] > 0
    for _ in range(60):
        if ok.all(): break
        s, n = np.zeros_like(rgb), np.zeros(ok.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)): r, o = np.roll(rgb, (dy, dx), (0, 1)), np.roll(ok, (dy, dx), (0, 1)); s += r * o[..., None]; n += o
        new = ~ok & (n > 0); rgb[new] = s[new] / n[new][:, None]; ok |= new
    return rgb
for name, c in SHAPES.items():
    im = Image.open(os.path.join(ART, name + ".png")).convert("RGBA"); assert list(im.size) == list(c["size"]); w, h = im.size
    A = np.array(im.resize((w * K, h * K), Image.NEAREST)).astype(float); RGB = bleed(A); big = np.zeros((h * K + 2 * PAD, w * K + 2 * PAD, 4))
    big[..., :3] = np.pad(RGB, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge"); big[PAD:-PAD, PAD:-PAD, 3] = A[..., 3]
    yy, xx = np.mgrid[0:big.shape[0], 0:big.shape[1]]; Y, X = (yy - PAD + .5) / K, (xx - PAD + .5) / K; N, M = c["strips"], c["links"]; W, H = WINDOW[name]
    def edge(k, y):
        a, b = c[k]; u = np.clip((np.asarray(y, float) - c["top"]) / (max(c["hems"]) - c["top"]), 0, 1); return a + (b - a) * u + (-1 if k == "left" else .4) * c["bulge"] * np.sin(np.pi * u)
    left, right = (lambda y: edge("left", y)), (lambda y: edge("right", y)); P = {}; worst = 0
    for i in range(1, N + 1):
        xl, xr = left(Y) + (right(Y) - left(Y)) * (i - 1) / N, left(Y) + (right(Y) - left(Y)) * i / N; m = (1 if i == 1 else fade(xl - X, SIDE)) * (1 if i == N else fade(X - xr, SIDE)); step = (c["hems"][i - 1] - c["top"]) / M
        for j in range(1, M + 1):
            y0, y1 = c["top"] + (j - 1) * step, c["top"] + j * step; mid = lambda y: left(y) + (right(y) - left(y)) * (i - .5) / N; mm = m * (1 if j == 1 else fade(y0 - Y, UP)) * (1 if j == M else fade(Y - y1, UP))
            cx, cy = (mid(y0) + mid(y1)) / 2, (y0 + y1) / 2; bx, by = round(cx * K - W * K / 2) + PAD, round(cy * K - H * K / 2) + PAD; q = big.copy(); q[..., 3] *= mm; lost = q[..., 3].copy(); lost[by:by + H * K, bx:bx + W * K] = 0; worst = max(worst, lost.max())
            P[(i, j)] = (Image.fromarray(np.round(q[by:by + H * K, bx:bx + W * K]).astype(np.uint8), "RGBA"), (bx - PAD, by - PAD)); P[(i, j)][0].save(os.path.join(OUT, "%s_%d%d.png" % (LETTER[name], i, j)))
    o = Image.new("RGBA", (w * K + 200, h * K + 200), (0, 0, 0, 0))
    for (i, j), (q, (x, y)) in sorted(P.items()): o.alpha_composite(q, (x + 100, y + 100))
    o = np.array(o).astype(int)[100:-100, 100:-100]; a = A.astype(int); on = a[..., 3] > 0
    print(name, len(P), "pieces | put together again: colour off by %d, see-through off by %d, cloth outside the outline %d pixels | cloth cut off by a window: %d of 255" % (np.abs(o - a)[on][:, :3].max(), np.abs(o - a)[on][:, 3].max(), ((o[..., 3] > 0) & ~on).sum(), worst))
for n in ("upper", "collar"): q = Image.open(os.path.join(ART, n + ".png")).convert("RGBA"); q.resize((q.width * K, q.height * K), Image.NEAREST).save(os.path.join(OUT, n + ".png")); print(n, q.size)
