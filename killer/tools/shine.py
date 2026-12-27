"""Gives a black shape the look of a wet liquid, in his pixels: a rounded surface, one long shine near the back, a thin reflex near the edge."""
import numpy as np, cv2
from PIL import Image
from weapons import TONE, SS
def down(a, how): h, w = a.shape[0] // SS, a.shape[1] // SS; b = a[:h * SS, :w * SS].reshape(h, SS, w, SS); return how(how(b, 3), 1)
def noise(shape, cell, seed):
    r = np.random.default_rng(seed); g = r.random((shape[0] // cell + 3, shape[1] // cell + 3)).astype(np.float32); return cv2.resize(g, (g.shape[1] * cell, g.shape[0] * cell), interpolation=cv2.INTER_CUBIC)[:shape[0], :shape[1]]
def wet(body, sharp=None, lines=(), origin=(0, 0), seed=1, light=(-.25, -.97), calm=0.0, flow=0.0):
    """body, sharp: pictures 8 times as large as his pixels (0-255). Returns the finished picture in his pixels (RGBA array)"""
    B = (np.asarray(body) > 127).astype(np.uint8); H, W = B.shape; D = cv2.distanceTransform(B, cv2.DIST_L2, 5) / SS                 # how deep inside, in his pixels
    cov = down(B.astype(np.float32), np.mean); on = cov >= .5
    R = 4.5; dome = np.sqrt(np.clip(1 - (1 - np.minimum(D, R) / R) ** 2, 0, 1)) * R; dome = cv2.GaussianBlur(dome.astype(np.float32), (0, 0), SS * .8)
    n1, n2 = (np.roll(noise((H, W), SS * c, k), int(flow * SS), 1) for c, k in ((9, seed), (5, seed + 7))); dome = dome + (n1 - .5) * 1.6 * (1 - calm) * np.minimum(D / 3, 1)      # slow waves on the surface
    gy, gx = np.gradient(dome, 1 / SS); nz = 1 / np.sqrt(1 + gx * gx + gy * gy); nx, ny = -gx * nz, -gy * nz
    lam = nx * light[0] + ny * light[1]                                             # + = turned to the light
    I = .10 + .16 * np.clip(lam, 0, 1) + .05 * (n2 - .5)
    band = np.exp(-((lam - .52) / .15) ** 2) * (D > .8); I += band * (.50 + .55 * np.clip((n1 - .42) * 3, 0, 1))        # the long wet shine near the back, stronger and weaker along the blade
    low = np.exp(-((lam + .62) / .16) ** 2) * (D > .8); I += low * .20                # a weak reflex on the lower side
    for l in lines:
        if l[0] == "twist":
            _, x0, x1, step, wide, k = l; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx = xx / SS + origin[0]; yy = yy / SS + origin[1]; half = wide * np.clip(1 - (xx - 14) / 166, .02, 1) + .4; a = np.arcsin(np.clip(yy / half, -1, 1)); ph = np.mod(xx / step + a / np.pi * .55, 1)
            g = np.exp(-((ph - .5) / .13) ** 2) * (xx > x0) * (xx < x1); I = I * (1 - .55 * np.exp(-((ph - .72) / .12) ** 2) * (xx > x0) * (xx < x1)) + g * k * (yy < half * .75)
        if l[0] == "flow":                                                          # a soft streak inside the liquid, thick in the middle, thin at both ends
            from weapons import curve; _, P, w, k = l; C = curve(P, 24); m = np.zeros((H, W), np.float32)
            for i, q in enumerate(C): u = i / (len(C) - 1); cv2.circle(m, (int((q[0] - origin[0]) * SS), int((q[1] - origin[1]) * SS)), max(1, int(w * SS / 2 * np.sin(np.pi * min(1, .12 + u * .88)))), 1.0, -1)
            I = I + cv2.GaussianBlur(m, (0, 0), SS * .35) * k * np.clip((n1 - .30) * 3.2, .25, 1)
    I = down(I * B, np.sum) / np.maximum(down(B.astype(np.float32), np.sum), 1)
    t = np.digitize(I, [.085, .15, .235, .36, .52, .72, .93])
    for _ in range(2):                                                              # no single lost pixels
        for y in range(t.shape[0]):
            for x in range(t.shape[1]):
                if not on[y, x]: continue
                q = [t[y + j, x + i] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= y + j < t.shape[0] and 0 <= x + i < t.shape[1] and on[y + j, x + i]]
                if q and t[y, x] > max(q) + 1: t[y, x] = max(q) + 1
                elif q and t[y, x] < min(q): t[y, x] = min(q)
    o = np.zeros(on.shape + (4,), np.uint8); o[..., :3] = np.array(TONE, np.uint8)[t]; o[on, 3] = 255
    if sharp is not None:
        e = down((np.asarray(sharp) > 127).astype(np.float32) * B, np.mean); o[on & (e > .30)] = TONE[5] + (255,); o[on & (e > .52)] = TONE[6] + (255,)
        ys, xs = np.nonzero(on & (e > .52)); hot = np.roll(noise((on.shape[0] * SS, on.shape[1] * SS), SS * 11, seed + 3), int(flow * SS * 1.6), 1)[SS // 2::SS, SS // 2::SS][:on.shape[0], :on.shape[1]] > .56
        for y, x in zip(ys, xs):
            if hot[y, x]: o[y, x] = TONE[7] + (255,)
    return o
