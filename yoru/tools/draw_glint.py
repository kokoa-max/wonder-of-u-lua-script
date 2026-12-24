"""Draws Yoru's glint of light (spark.png), the shape after the user's example (37960.png), the colours of the slashes: a white-hot heart, four long thin rays that go
from white through cyan to blue and run out into nothing, one short slanting ray, fine streaks beside the level one, and a soft glow round it all.
Its heart is exactly in the middle of the picture.   usage: draw_glint.py <textures folder>"""
import os, sys
import numpy as np
from PIL import Image
OUT = sys.argv[1]; W, H, S = 384, 480, 3
y, x = np.mgrid[0:H * S, 0:W * S]; x = (x + .5) / S - W / 2; y = H / 2 - (y + .5) / S; r = np.hypot(x, y)
RGB = np.zeros((H * S, W * S, 3)); A = np.zeros((H * S, W * S))
def over(c, a):                                                    # (lays a colour on what is there already)
    global RGB, A
    a = np.clip(a, 0, 1); n = a + A * (1 - a)
    RGB = np.where(n[..., None] > 1e-6, (np.asarray(c, float) * a[..., None] + RGB * (A * (1 - a))[..., None]) / np.maximum(n, 1e-6)[..., None], RGB); A = n
def ramp(t, stops):                                                # (a colour that changes along a ray)
    p = [q[0] for q in stops]; return np.stack([np.interp(t, p, [q[1][k] for q in stops]) for k in range(3)], -1)
BLUE = [(0, (120, 226, 255)), (.35, (74, 178, 255)), (.75, (52, 122, 250)), (1, (44, 92, 232))]
BODY = [(0, (255, 255, 255)), (.16, (214, 250, 255)), (.42, (122, 226, 255)), (.75, (78, 164, 255)), (1, (58, 116, 248))]
def ray(ang, long, wide, bend=0., most=1., power=1.25, off=0., start=0., glow=1.):
    """one ray from the heart: ang in degrees, long and wide (half of it, at the heart) in pixels; bend: its middle swings out so far, like a blade; off: it runs so far beside the heart"""
    c, s = np.cos(np.radians(ang)), np.sin(np.radians(ang)); u, v = x * c + y * s, -x * s + y * c
    t = np.clip((u - start) / (long - start), 0, 1); on = np.clip((u - start) / 3 + .5, 0, 1) * np.clip((long - u) / 3, 0, 1)
    d = np.abs(v - off - bend * np.sin(np.pi * t)); hw = wide * (1 - t) ** power + .35; fade = (1 - t) ** .75
    if glow > 0: over(ramp(t, BLUE), on * fade * glow * (.62 * np.exp(-(np.maximum(d - hw * .6, 0) / (1.5 + hw * .55)) ** 1.5) + .16 * np.exp(-(d / (6 + hw * 1.6)) ** 2)))
    over(ramp(t, BODY), on * fade * most * np.clip((hw - d) / 1.1 + .5, 0, 1))
    over((255, 255, 255), on * most * np.clip(1 - t * 1.25, 0, 1) ** .8 * np.clip((hw * .46 - d) / 1.0 + .5, 0, 1))
# the glow: wide and blue, then closer and lighter; and the light that is drawn out level and upright, as in a lens
over((58, 132, 255), .20 * np.exp(-(r / 104) ** 2)); over((82, 186, 255), .40 * np.exp(-(r / 52) ** 2))
over((96, 200, 255), .34 * np.exp(-(y / 7) ** 2 - (x / 112) ** 2)); over((96, 200, 255), .30 * np.exp(-(x / 7) ** 2 - (y / 128) ** 2))
# the short slanting ray lies behind, then the streaks, the level rays, the upright ones
ray(50, 96, 7.8, 2.0, .86, 1.05); ray(236, 64, 7.0, -1.5, .80, 1.05)
ray(1.6, 150, 1.5, .8, .8, 1, 5.0, 18, .5); ray(1.0, 118, 1.3, -.8, .7, 1, -5.4, 30, .5); ray(180.6, 132, 1.5, .8, .75, 1, 5.2, 22, .5); ray(181.6, 104, 1.2, 0, .65, 1, -5.0, 34, .5)
ray(1.8, 186, 6.7, .8); ray(181.2, 180, 6.7, -.8)
ray(91.2, 212, 7.8, -1.0); ray(271.6, 235, 7.8, 1.0)
# the heart
over((178, 242, 255), np.exp(-(r / 18) ** 2.4)); over((255, 255, 255), np.clip((10.5 - r) / 6 + .5, 0, 1))
over((255, 255, 255), .9 * np.exp(-(r / 13) ** 2))
edge = np.clip(np.minimum(W / 2 - np.abs(x), H / 2 - np.abs(y)) / 14, 0, 1); A = A * edge
a = A.reshape(H, S, W, S).mean((1, 3)); c = (RGB * A[..., None]).reshape(H, S, W, S, 3).mean((1, 3)) / np.maximum(a, 1e-6)[..., None]
o = np.dstack([np.where(a[..., None] > .004, c, 255), np.where(a > .004, a * 255, 0)]); im = Image.fromarray(np.clip(o + .5, 0, 255).astype('uint8'), 'RGBA')
im.save(os.path.join(OUT, 'spark.png'), optimize=True); print('spark', im.size, im.getchannel('A').getbbox(), os.path.getsize(os.path.join(OUT, 'spark.png')) // 1024, 'KB')
