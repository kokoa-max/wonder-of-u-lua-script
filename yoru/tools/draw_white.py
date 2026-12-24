"""Draws the picture of the WHITE CUT, my own: wcut = one thin white line, nothing but white
(his face and he all in white are put together from the user's own pixels: bake_copies.py).   usage: draw_white.py <textures folder>"""
import os, sys
import numpy as np
from PIL import Image
TEX = sys.argv[1]
W, H = 512, 64; x, y = np.meshgrid(np.arange(W) + .5, np.arange(H) + .5)
k = np.clip(1 - np.abs(x - W / 2) / (W / 2 - 4), 0, 1)                              # 1 in the middle, 0 at both ends
rng = np.random.default_rng(5); n = np.interp(x[0], np.linspace(0, W, 40), rng.uniform(-1, 1, 40))
half = (8.0 + .5 * n[None, :]) * np.minimum(1, k * 9) ** .55                       # half as thick as the line is (pixels): 16 for nearly all of it, pointed at the ends
d = np.abs(y - H / 2); core = np.clip(half - d + .5, 0, 1)
glow = .40 * np.exp(-np.maximum(0, d - half) / 4.2) * np.minimum(1, k * 6) * (1 - core) * np.clip((H / 2 - d) / 6, 0, 1)
a = np.clip(core + glow, 0, 1); o = np.full((H, W, 4), 255.0); o[..., 3] = a * 255; o[o[..., 3] < 3] = 0
Image.fromarray((o + .5).clip(0, 255).astype('uint8'), 'RGBA').save(os.path.join(TEX, 'wcut.png'), optimize=True)
print('wcut', (W, H))
