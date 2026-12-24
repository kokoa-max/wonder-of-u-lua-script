"""THE SPHERE OF SLASHES, my own drawing: ball1, ball2 .png. Each is a transparent ball made of nothing but thin white slashes: cuts that run along its surface in every direction (those on the far side fainter), and
straight ones right through it, all with fine tips and a pale blue glow. The script shows the two in turns, each for a few pictures only and every time turned and mirrored at random: hundreds of slashes
all around him. In white for his last attack, tinted blue and small for AIR CUTS.   usage: draw_balls.py <textures folder>"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
N, S, R = 512, 3, 238.0                                     # the picture, how much finer it is drawn, the ball's radius (its own pixels)
FAR, NEAR, THROUGH = 16, 34, 28                             # how many slashes on its far side, on its near side, straight through it
def blur(a, s):
    f = np.fft.fftfreq(a.shape[0])[:, None], np.fft.rfftfreq(a.shape[1])[None]; return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (np.pi * s) ** 2 * (f[0] ** 2 + f[1] ** 2)), a.shape)
def stroke(im, P, width, light, sharp=1.9):                 # a cut: thick in its middle, both ends run out into long, razor-thin tips
    P = np.asarray(P) * S; n = len(P); t = np.linspace(0, 1, n); w = width * S * np.sin(np.pi * t ** 1.25) ** sharp / 2 + .25; d = np.gradient(P, axis=0); d /= np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)[:, None]
    q = np.stack([-d[:, 1], d[:, 0]], 1) * w[:, None]; one = Image.new('L', im.size, 0); ImageDraw.Draw(one).polygon([tuple(v) for v in np.concatenate([P + q, (P - q)[::-1]])], fill=int(255 * light)); return one
def ball(seed):
    r = np.random.default_rng(seed); im = Image.new('L', (N * S, N * S), 0); core = np.zeros((N * S, N * S), 'float32'); c = N / 2
    def add(P, width, light, sharp=1.9):
        nonlocal core; core = np.maximum(core, np.asarray(stroke(im, P, width, light, sharp), 'float32'))
    for side, many in ((-1, FAR), (1, NEAR)):
        k = 0
        while k < many:                                     # a piece of a circle on the ball: a random axis, a little off its middle
            a = r.normal(size=3); a /= np.linalg.norm(a); u = np.cross(a, [0, 0, 1.0] if abs(a[2]) < .9 else [1.0, 0, 0]); u /= np.linalg.norm(u); v = np.cross(a, u)
            off = r.uniform(-.55, .55); rr = math.sqrt(1 - off * off); t0, long = r.uniform(0, 2 * np.pi), r.uniform(.75, 1.75); t = t0 + np.linspace(0, long, 60)[:, None]
            q = (u * np.cos(t) + v * np.sin(t)) * rr + a * off
            v2 = np.hypot(np.diff(q[:, 0]), np.diff(q[:, 1]))
            if q[:, 2].mean() * side < .12 or v2.min() < .42 * v2.max(): continue           # (not one that turns back on itself: seen from the side it would end like a loop of wool)
            add(np.stack([c + R * q[:, 0], c - R * q[:, 1]], 1), (r.uniform(11, 17) if k % 4 == 0 else r.uniform(3.2, 7)) if side > 0 else r.uniform(2.6, 5), r.uniform(.92, 1) if side > 0 else r.uniform(.40, .62), 2.7); k += 1
    for k in range(THROUGH):                                # straight through it, past its middle at some distance
        a, d = (k + r.uniform(0, .8)) / THROUGH * np.pi, r.uniform(-.62, .62) * R; h = math.sqrt(R * R - d * d) * r.uniform(.80, 1.0); s = np.linspace(-h, h * r.uniform(.8, 1), 40) * r.choice([-1, 1])
        add(np.stack([c + math.cos(a) * s - math.sin(a) * d, c + math.sin(a) * s + math.cos(a) * d], 1), r.uniform(8, 12) if k % 7 == 0 else r.uniform(2.4, 5), r.uniform(.85, 1), 2.4)
    core = core.reshape(N, S, N, S).mean((1, 3)) / 255; glow = np.clip(.55 * blur(core, 2.2) + .75 * blur(core, 6.5) + .35 * blur(core, 15), 0, 1); al = 1 - (1 - np.clip(core * 1.1, 0, 1)) * (1 - np.clip(glow, 0, .75))
    white = np.clip(core * 1.35 / np.maximum(al, 1e-3), 0, 1)[..., None]; out = np.zeros((N, N, 4)); out[..., :3] = np.array([150, 200, 255]) * (1 - white) + 255 * white
    X, Y = np.meshgrid(np.arange(N) + .5 - c, np.arange(N) + .5 - c); al = al * np.clip((N / 2 - np.hypot(X, Y)) / 9, 0, 1); out[..., 3] = al * 255
    return Image.fromarray(np.clip(out + .5, 0, 255).astype('uint8'), 'RGBA')
if __name__ == '__main__':
    for i, seed in enumerate((3, 8)): b = ball(seed); b.save(os.path.join(sys.argv[1], 'ball%d.png' % (i + 1))); print('ball%d' % (i + 1), b.size, 'covered %.2f' % (np.asarray(b)[..., 3] / 255.0).mean())
