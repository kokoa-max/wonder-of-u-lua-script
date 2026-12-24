"""The soft glow round the flame head (textures/halo.png): white-gold in the middle, then light orange, fading to
nothing (light colours, so that it brightens what is behind it, like light does).
It is drawn just behind the flame picture, which itself stays exactly as it was given.  Usage: python draw_halo.py <textures dir>"""
import os, sys
import numpy as np
from PIL import Image
S = 128
y, x = np.mgrid[0:S, 0:S]; r = np.hypot(x - (S - 1) / 2, y - (S - 1) / 2) / (S / 2 - 1)
def mix(stops):                                             # colour by distance from the middle
    d = [s[0] for s in stops]; return np.stack([np.interp(r, d, [s[1][i] for s in stops]) for i in range(3)], axis=2)
col = mix([(0.0, (255, 226, 160)), (0.30, (255, 180, 88)), (0.60, (255, 132, 46)), (1.0, (240, 92, 28))])
edge = np.clip((1 - r) / 0.45, 0, 1); edge = edge * edge * (3 - 2 * edge)      # (no visible rim)
a = 0.86 * np.exp(-(r / 0.46) ** 2) * edge
rng = np.random.default_rng(5); a = np.where(a > 0.004, a + rng.uniform(-0.5, 0.5, a.shape) / 255, 0)     # (no rings where it fades)
Image.fromarray(np.dstack([col, np.clip(a, 0, 1) * 255]).round().astype(np.uint8), "RGBA").save(os.path.join(sys.argv[1], "halo.png"))
print("halo", S)
