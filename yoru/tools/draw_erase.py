"""Draws the pictures of the WHITE CUT, my own.   usage: draw_erase.py <textures folder>
wcut  = one stroke of a huge brush, nothing but white: solid in the middle, at both sides it falls apart into long thin hairs, a few slits in it, a soft shine round it
night = the dark (and every other) colour that fills the screen: solid in its middle (320 x 160 pixels), and round that it is torn like ink that runs out into water. The script colours it
beam  = the bundle of light (draw_attacks.py draws it): the same picture, only stored 512 pixels high instead of 176. It looks the same everywhere, but it is also the pale world of the white
        cut, and like this it needs to be stretched only about 5 times for that instead of 20 (the real game is known to show 5.6 times)"""
import os, sys
import numpy as np
from PIL import Image
TEX = sys.argv[1]
def noise(w, h, fx, fy, seed, octaves=4, gain=.5):
    """soft noise, -1..1: fx, fy = how many bumps on its width and height"""
    r = np.random.default_rng(seed); o = np.zeros((h, w)); amp = 1.; tot = 0.
    for k in range(octaves):
        nx, ny = max(2, int(round(fx * 2 ** k)) + 3), max(2, int(round(fy * 2 ** k)) + 3); g = r.uniform(-1, 1, (ny, nx))
        X, Y = np.linspace(0, nx - 1.001, w), np.linspace(0, ny - 1.001, h); i, j = X.astype(int), Y.astype(int); u, v = X - i, Y - j; u, v = u * u * (3 - 2 * u), (v * v * (3 - 2 * v))[:, None]
        a, b, c, d = g[np.ix_(j, i)], g[np.ix_(j, i + 1)], g[np.ix_(j + 1, i)], g[np.ix_(j + 1, i + 1)]
        o += amp * ((a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v); tot += amp; amp *= gain
    return o / tot * 1.6
def smooth(v, a, b): v = np.clip((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v)
def save(name, rgb, a):
    o = np.zeros(a.shape + (4,)); o[..., :3] = rgb; o[..., 3] = np.clip(a, 0, 1) * 255; o[o[..., 3] < 3] = 0
    Image.fromarray((o + .5).clip(0, 255).astype('uint8'), 'RGBA').save(os.path.join(TEX, name + '.png'), optimize=True); print(name, a.shape[1], 'x', a.shape[0])
def small(a, k): h, w = a.shape; return a.reshape(h // k, k, w // k, k).mean((1, 3))
def brush():
    W, H, K = 512, 96, 4; w, h = W * K, H * K; x, y = np.meshgrid((np.arange(w) + .5) / K, (np.arange(h) + .5) / K)
    k = np.clip(1 - np.abs(x - W / 2) / (W / 2 - 3), 0, 1); half = 30 * np.minimum(1, k * 5) ** .6                          # half as thick as the stroke is, pointed at the ends
    bend = 1.6 * noise(w, h, 5, 0, 3, 2)
    d = (y - H / 2 - bend) / np.maximum(half, .01)                                                                         # -1..1 across the stroke
    hair = noise(w, h, 5, 34, 11, 3, .62); long = noise(w, h, 3, 9, 12, 2)                                                  # long thin hairs along it
    edge = .70 + .20 * long + .34 * hair                                                                                   # where it ends, for every hair another place
    a = smooth(edge - np.abs(d), -.03, .05)
    slit = noise(w, h, 6, 46, 21, 2, .5); a *= 1 - .85 * smooth(slit - .30 * (1 - np.abs(d)) , .52, .66) * smooth(np.abs(d), .10, .45)      # slits, hardly any in the very middle
    glow = .34 * np.exp(-np.maximum(0, np.abs(d) - .55) * 2.6) * np.minimum(1, k * 5) * smooth(H / 2 - np.abs(y - H / 2), 0, 9)
    save('wcut', 255, small(np.maximum(a, glow), K))
def ink():
    W, H, K = 512, 320, 2; w, h = W * K, H * K; x, y = np.meshgrid((np.arange(w) + .5) / K, (np.arange(h) + .5) / K)
    # how far outside of the solid middle (0 = its edge, 1 = the edge of the picture)
    ox, oy = (np.abs(x - W / 2) - 160) / 96, (np.abs(y - H / 2) - 80) / 80; q = np.maximum(ox, oy) + .10 * np.clip(np.minimum(ox, oy), 0, 1)
    wx, wy = noise(w, h, 6, 4, 5, 4), noise(w, h, 6, 4, 6, 4)                                                              # it is stirred
    def warp(a, sx, sy):
        i = np.clip((x + wx * sx) * K, 0, w - 1).astype(int); j = np.clip((y + wy * sy) * K, 0, h - 1).astype(int); return a[j, i]
    big, fine = warp(noise(w, h, 7, 5, 7, 3), 46, 40), warp(noise(w, h, 22, 14, 8, 3), 60, 30)
    e = np.maximum(.10 + .07 * fine, .52 + .40 * big + .16 * fine)                                                                                       # so far it reaches out here
    hard = smooth(e - q, -.02, .10); soft = smooth(e + .22 - q, -.05, .55) * .62                                            # torn, and a softer veil behind the torn edge
    a = np.where(q <= 0, 1, np.maximum(hard, soft)); a *= smooth(1 - q, 0, .12)
    save('night', 255, small(a, K))
def tall():
    p = os.path.join(TEX, 'beam.png'); im = Image.open(p).convert('RGBA')
    if im.height >= 512: return
    a = np.asarray(im).astype(float); a[..., :3] *= a[..., 3:] / 255                                                       # (mixed by how solid they are, so that no dark edge appears)
    b = np.stack([np.asarray(Image.fromarray(a[..., k].astype('float32'), 'F').resize((im.width, 512), Image.BICUBIC)) for k in range(4)], -1).clip(0, 255)
    save('beam', np.where(b[..., 3:] > 0, b[..., :3] * 255 / np.maximum(b[..., 3:], 1e-3), 0).clip(0, 255), b[..., 3] / 255)
if __name__ == '__main__': brush(); ink(); tall()
