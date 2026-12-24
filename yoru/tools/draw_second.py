"""More pictures of Yoru's second phase, every one of them my own drawing (the bloodied head is the user's and is cut in cut_final.py, the golden fire is in draw_fire.py):
trail = the very fine red line his eye leaves behind; stain1..4 = see-through splashes of blood, painted on one part of him each and
clipped to it: the picture has just the size of that part's picture, so the script puts it exactly where the part is.   usage: draw_second.py <textures folder>"""
import os, sys
import numpy as np
from PIL import Image
TEX = sys.argv[1]; K = 3
def out(name, C, A):
    o = np.concatenate([np.clip(C, 0, 255), np.clip(A, 0, 1)[..., None] * 255], 2); o[A < .012] = 0
    Image.fromarray(o.astype(np.uint8), 'RGBA').save(os.path.join(TEX, name + '.png')); print(name, o.shape[1], 'x', o.shape[0], os.path.getsize(os.path.join(TEX, name + '.png')) // 1024, 'KB')
def blur(a, s):
    r = int(3 * s) + 1; k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum(); h, w = a.shape
    p = np.pad(a, ((r, r), (0, 0))); a = sum(k[j] * p[j:j + h] for j in range(2 * r + 1)); p = np.pad(a, ((0, 0), (r, r))); return sum(k[j] * p[:, j:j + w] for j in range(2 * r + 1))
mix = lambda a, b, k: a + (b - a) * k
col = lambda *c: np.array(c, float)

# ---------------------------------------------------------------- ITS TRAIL, from left (his eye) to right: one very fine red line. It starts exactly at the eye, runs out into a hair and swings a little, like a loose thread
W, H, Q = 512, 88, 4; END = 8; X = (np.arange(W * Q) + .5) / Q; Yq = (np.arange(H * Q) + .5) / Q - H / 2
z = np.clip((X - END) / (W - 2 * END), 0, 1); way = 30 * z ** 1.35 * np.sin(2 * np.pi * (1.30 * z + .02)); slope = np.gradient(way, X)
half = (.75 + 1.15 * (1 - z) ** .8); d = np.abs(Yq[:, None] - way[None, :]) / np.sqrt(1 + slope ** 2)[None, :]
q = lambda a: a.reshape(H, Q, W, Q).mean((1, 3))
line = q(np.clip((half[None, :] - d) * 1.6 + .5, 0, 1)); heart = q(np.clip((half[None, :] * .50 - d) * 1.6 + .5, 0, 1)); glow = q(np.exp(-(d / 2.7) ** 2))
zz = z.reshape(W, Q).mean(1); fade = np.clip((1 - zz) / .62, 0, 1) ** .8 * np.clip(((np.arange(W) + .5) - END + 2) / 5, 0, 1) * np.clip((W - END - np.arange(W)) / 6, 0, 1)
A = np.clip(line + glow * .16 * (1 - line), 0, 1) * fade[None, :]
C = mix(np.broadcast_to(col(214, 8, 24), (H, W, 3)), col(255, 46, 48), line[..., None]); C = mix(C, col(255, 132, 118), (heart * np.clip(1 - zz * 1.5, 0, 1)[None, :] * .75)[..., None])      # (red all the way, only its heart is lighter next to the eye)
out('trail', C, A)

# ---------------------------------------------------------------- THE BLOOD ON HIM. One pixel of it is one pixel of the user's pictures (two of the file)
def stain(name, part, spots, seed):
    """spots: { x, y (in the part's own pixels), size, which way the drops fly (degrees, 90 = down), how many fly, does it run down }. Round, wet and see-through: a splash with short fingers, no lines
    and corners (those looked like letters)"""
    im = np.array(Image.open(os.path.join(TEX, part + '.png')).convert('RGBA')); a = im[::2, ::2, 3] / 255.0; h, w = a.shape; rs = np.random.default_rng(seed); N = 6      # (N: finer inside, so that it stays round)
    yy, xx = np.mgrid[0:h * N, 0:w * N]; yy, xx = (yy + .5) / N, (xx + .5) / N; D = np.zeros(yy.shape)
    def drop(cx, cy, r, v, stretch=1.0, q=0.0):
        nonlocal D
        c_, s_ = np.cos(q), np.sin(q); u, t = (xx - cx) * c_ + (yy - cy) * s_, -(xx - cx) * s_ + (yy - cy) * c_; d = np.hypot(u / stretch, t) / r; D = np.maximum(D, v * np.clip(1.6 - d * 1.6, 0, 1) ** .6)
    for cx, cy, z, way, drops, runs in spots:
        way = np.radians(way); th = np.arctan2(yy - cy, xx - cx); d = np.hypot(xx - cx, yy - cy); ph = rs.uniform(0, 6.28, 4)
        r = z * (.74 + .12 * np.sin(2 * th + ph[0]) + .10 * np.sin(3 * th + ph[1]) + .07 * np.sin(5 * th + ph[2])); D = np.maximum(D, np.clip(1.55 - 1.45 * d / r, 0, 1) ** .5)
        for q in rs.uniform(0, 6.28, 5).tolist() + (way + rs.normal(0, .42, 4)).tolist():      # its fingers: they get thinner, and a drop hangs at the end
            L = z * rs.uniform(1.0, 1.7)
            for k in np.linspace(.45, 1, 9): drop(cx + L * k * np.cos(q), cy + L * k * np.sin(q), z * .20 * (1.25 - k) + .35, .95 - .25 * k)
            drop(cx + L * np.cos(q), cy + L * np.sin(q), rs.uniform(.7, 1.1), .8)
        for _ in range(drops):                                                                 # what flies on: long drops, smaller and smaller
            q = way + rs.normal(0, .55); L = z * rs.uniform(1.7, 3.6); drop(cx + L * np.cos(q), cy + L * np.sin(q), rs.uniform(.45, 1.15) * (1.2 - L / z / 6), rs.uniform(.55, .85), rs.uniform(1.1, 2.0), q)
        if runs:
            x0 = cx + rs.uniform(-.3, .3) * z; L = z * rs.uniform(1.3, 1.9)
            for k in np.linspace(0, 1, 26): drop(x0 + .5 * np.sin(k * 5 + cx), cy + L * k, .75 - .25 * k, .8 - .15 * k)
            drop(x0 + .5 * np.sin(5 + cx), cy + L, 1.0, .9)
    D = D.reshape(h, N, w, N).mean((1, 3)); grain = rs.random((h, w)); C = mix(np.broadcast_to(col(112, 4, 14), (h, w, 3)), col(206, 18, 26), np.clip((D - .35) / .5, 0, 1)[..., None]); C = np.where(((grain > .93) & (D > .8))[..., None], col(236, 70, 64), C)
    A = np.clip(D * 1.05, 0, 1) ** 1.2 * (.66 + .10 * (D > .85)) * np.clip(a * 1.2, 0, 1); C, A = C.repeat(2, 0).repeat(2, 1), A.repeat(2, 0).repeat(2, 1); out(name, C, A)
stain('stain1', 'body', [(27, 15, 6.0, 120, 10, True), (17, 33, 4.6, 60, 8, True), (33, 34, 3.0, 100, 6, False)], 3)
stain('stain2', 'uarm', [(11, 13, 4.8, 80, 9, True), (14, 31, 2.8, 100, 6, False)], 8)
stain('stain3', 'robe_44', [(12, 13, 4.8, 60, 9, True), (8, 30, 2.6, 100, 6, False)], 12)
stain('stain4', 'skirt_43', [(12, 12, 4.6, 80, 9, True), (14, 27, 2.4, 100, 6, False)], 21)
