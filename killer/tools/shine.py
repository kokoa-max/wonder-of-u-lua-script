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
        if l[0] == "cone":                                                          # a round cone: light and dark bands that run together at its point
            yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx = xx / SS + origin[0]; yy = yy / SS + origin[1]; half = np.interp(xx, [q[0] for q in l[1]], [q[1] for q in l[1]]) + .01; u = yy / half; on_ = (xx > l[1][0][0]) & (np.abs(u) < 1); st = np.repeat(noise((H, 40), 5, seed + 21)[:, :1], 1, 1)
            for u0, wide, k in ((-.62, .13, .44), (-.30, .05, .16), (.02, .04, .10), (.34, .06, .16), (.70, .05, .14), (-.86, .04, .12)): I = I + np.exp(-((u - u0) / wide) ** 2) * k * on_ * np.clip(.55 + .9 * noise((H, W), SS * 13, seed + int(u0 * 50) + 60), 0, 1.2)
        if l[0] == "ridge":                                                         # a sharp ridge along the middle of a blade: the upper half in the light, the lower one in the dark
            _, x0, x1, y0 = l; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx = xx / SS + origin[0]; yy = yy / SS + origin[1]; on_ = (xx > x0) & (xx < x1); I = np.where(on_ & (yy < y0), I * .55 + .17, np.where(on_, I * .75 + .02, I)); I = I + np.exp(-((yy - y0 + .3) / .42) ** 2) * .34 * on_ * np.clip(noise((H, W), SS * 9, seed + 31) * 1.6 - .1, .1, 1)
        if l[0] == "strokes":                                                       # strokes of a dry brush along the blade
            h_, w_ = H // (SS * 1) + 2, W // (SS * 16) + 2; g = cv2.resize(np.random.default_rng(seed + 40).random((h_, w_)).astype(np.float32), (W, H), interpolation=cv2.INTER_LINEAR); I = I + np.clip((g - .60) / .40, 0, 1) * l[1] * 2.1 * np.clip(D / 2, 0, 1)
        if l[0] == "bands":                                                         # bands of steel round a block: each lies a little higher, with a light upper edge; between them it is dark
            yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx = xx / SS + origin[0]; yy = yy / SS + origin[1]; on_ = (xx > l[2] - 1) & (xx < l[3] + 1); I = np.where(on_, I * .62, I)
            for y0, y1 in l[1]: I = I + on_ * ((yy > y0) & (yy < y1)) * (.10 + .10 * noise((H, W), SS * 9, seed + 51)); I = I + on_ * np.exp(-((yy - y0 - .6) / .55) ** 2) * .34; I = np.where(on_ & (np.abs(yy - y1 - .3) < .6), .05, I)
            I = I + np.exp(-((xx - l[2] - 2.6) / .8) ** 2) * .26 * (np.abs(yy) < 40)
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
    for l in lines:
        if l[0] != "rim": continue                                                  # the sharp edge of a straight blade: the lowest pixel of every column, in stretches of white and light grey
        bright = noise((8, on.shape[1] * 4), 34, seed + 5)[0, ::4]; W1 = on.shape[1]
        for x in range(max(0, int(l[1] - origin[0])), min(W1, int(l[2] - origin[0]))):
            y = np.nonzero(on[:, x])[0]
            if len(y) > 1: o[y[-1], x] = TONE[7 if bright[x] > .46 else 6] + (255,)
    if sharp is not None:
        e = down((np.asarray(sharp) > 127).astype(np.float32) * B, np.mean); o[on & (e > .30)] = TONE[5] + (255,); o[on & (e > .52)] = TONE[6] + (255,)
        ys, xs = np.nonzero(on & (e > .52)); hot = np.roll(noise((on.shape[0] * SS, on.shape[1] * SS), SS * 11, seed + 3), int(flow * SS * 1.6), 1)[SS // 2::SS, SS // 2::SS][:on.shape[0], :on.shape[1]] > .56
        for y, x in zip(ys, xs):
            if hot[y, x]: o[y, x] = TONE[7] + (255,)
    return o
