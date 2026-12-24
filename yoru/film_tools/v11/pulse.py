# does the light throb while its pictures melt into each other? pulse.py <textures folder> <rule>: 'two' = version 9/10 (two pictures, MELT), 'three' = three pictures whose shares always add up to the same
import sys, numpy as np
from PIL import Image
D, RULE = sys.argv[1], sys.argv[2]; STEPS, LONG, NARROW, PIX = 7, 1.7, .25, .0054; RISE = LONG / 14
P = [Image.open('%s/flow%d.png' % (D, i + 1)).convert('RGBA') for i in range(STEPS)]; W, H = P[0].size; BG = np.array([125, 123, 118], float)
def pre(im): a = np.asarray(im, np.float32).copy(); a[..., :3] *= a[..., 3:] / 255; return a          # (colour times cover, so nothing bleeds in when it is moved)
PRE = [pre(p) for p in P]; PRE += [p[:, ::-1] for p in PRE]
def moved(m, e):                                              # picture m, e steps past its own moment: higher and narrower
    a = PRE[m % 14]; k = np.exp(-NARROW * e * RISE); cx = (W - 1) / 2; up = e * RISE / PIX
    ys = np.arange(H) + up; xs = (np.arange(W) - cx) / k + cx
    y0 = np.floor(ys).astype(int); fy = (ys - y0)[:, None, None]; x0 = np.floor(xs).astype(int); fx = (xs - x0)[None, :, None]
    q = np.zeros((H + 2, W + 2, 4), np.float32); q[1:-1, 1:-1] = a; g = lambda y, x: q[np.clip(y + 1, 0, H + 1)][:, np.clip(x + 1, 0, W + 1)]
    return (g(y0, x0) * (1 - fx) + g(y0, x0 + 1) * fx) * (1 - fy) + (g(y0 + 1, x0) * (1 - fx) + g(y0 + 1, x0 + 1) * fx) * fy
def share(e):
    if RULE == 'two': w = np.cos(e * np.pi / 2) ** 2 if abs(e) < 1 else 0; return min(1, w * (1 + .8 * (1 - w)))
    return np.cos(e * np.pi / 3) ** 2 if abs(e) < 1.5 else 0
def seen(at):
    out = np.repeat(BG[None], H * W, 0).reshape(H, W, 3)
    n = int(np.floor(at)); L = sorted((((n + d) % 7), n + d) for d in (-1, 0, 1, 2))          # (drawn in the order of their pictures)
    for _, m in L:
        s = share(at - m)
        if s < .012: continue
        q = moved(m, at - m) * s; out = out * (1 - q[..., 3:] / 255) + q[..., :3]
    return out
if __name__ == '__main__':
    F = [seen(3 + i / 8) for i in range(0, 25)]; base = np.mean(F, 0); lum = lambda a: a @ np.array([.3, .59, .11])
    L = np.array([lum(f) for f in F]); d0 = lum(BG[None])[0]; M = L.mean(0) - d0
    # how bright all of the light is at each moment (against the map's grey), and the same only for the faint part
    faint = (M > 1.5) & (M < 22) & (L.std(0) < 12); T = (L - d0).sum((1, 2)); Q = (L - d0)[:, faint].sum(1)
    for n, v in (('all of the light', T), ('the faint shine', Q)): v = v / v.mean(); print('%-18s from %.3f to %.3f of the mean | at the eight phases %s' % (n, v.min(), v.max(), ' '.join('%.3f' % np.mean(v[i:24:8]) for i in range(8))))
