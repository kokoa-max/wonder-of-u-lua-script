"""Draws the COAT OF FIRE of the sun form: long tapered strands of flame, painted like the burning mane of the user's own
picture (white-yellow heart, orange, dark red glow), that stream up and back off the whole outline of the horse. Two pictures
each for the body and for the neck and head (in the game they lick in turn), one for a leg (used four times), one for the tail.
Over the horse itself the strands are thin and see-through, so the user's burning horse stays the one you see.
  f_body1, f_body2, f_neck1, f_neck2, f_leg, f_tail        + coat_info.json (which pixel sits on which joint)
Usage: python draw_coat.py <uploads dir> <out dir>          (original art; the outline is the user's horse)"""
import json, os, sys
import numpy as np
from PIL import Image
U, OUT = sys.argv[1], sys.argv[2]
D = np.asarray(Image.open(os.path.join(U, "fa5254e2-image.png")).convert("RGBA"))[:, :, 3] > 60           # the horse, in its own pixels
SS = 3
PAL = [(0.00, 90, 18, 6, 0), (0.06, 104, 22, 8, 40), (0.16, 150, 38, 8, 130), (0.28, 214, 78, 10, 215), (0.42, 250, 132, 16, 245),
       (0.58, 255, 184, 34, 255), (0.74, 255, 232, 84, 255), (0.88, 255, 250, 150, 255), (1.00, 255, 255, 226, 255)]
def blur(a, r):
    k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / float(r)) ** 2); k /= k.sum()
    a = np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 0, a); return np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 1, a)
class Sheet:
    """heat, in cells of a third of a pixel; coordinates are the horse's own pixels (y down)"""
    def __init__(s, x0, y0, w, h): s.x0, s.y0, s.T, s.IN = x0, y0, np.zeros((h * SS, w * SS)), np.zeros((h * SS, w * SS))
    def strand(s, x, y, L, b, d0, d1, wob=2.0, ph=0.0, hot=1.0, end=0.22, grow=0.24, over=False, bend=1.2):
        # from (x, y), L long, b wide at its widest; sets off in direction d0 (90 = up, 180 = back), bends to d1
        T = s.IN if over else s.T; h, w = T.shape; n = int(L * SS * 1.6) + 4; t = np.linspace(0, 1, n)
        a = np.radians(d0 + (d1 - d0) * np.minimum(1, t * bend)); ds = L / (n - 1.0)
        px = x + np.cumsum(np.cos(a)) * ds; py = y - np.cumsum(np.sin(a)) * ds
        k = wob * np.sin(ph + 5.2 * t) * t; px, py = px - np.sin(a) * k, py - np.cos(a) * k
        px, py = (px - s.x0) * SS, (py - s.y0) * SS
        rise = np.clip(t / grow, 0, 1); rise = rise * rise * (3 - 2 * rise); fall = np.clip((1 - t) / (1 - grow), 0, 1)
        r = np.maximum(0.5, b * 0.5 * SS * (0.25 + 0.75 * rise) * fall ** 0.85)
        heat = hot * rise * (end + (1 - end) * fall ** 1.1)
        yy, xx = np.mgrid[0:h, 0:w]; Q = np.zeros((h, w))
        for i in range(n):
            R = r[i]; X0, X1 = int(max(0, px[i] - R - 1)), int(min(w, px[i] + R + 2)); Y0, Y1 = int(max(0, py[i] - R - 1)), int(min(h, py[i] + R + 2))
            if X1 <= X0 or Y1 <= Y0: continue
            d2 = ((xx[Y0:Y1, X0:X1] - px[i]) ** 2 + (yy[Y0:Y1, X0:X1] - py[i]) ** 2) / (R * R + 0.2)
            Q[Y0:Y1, X0:X1] = np.maximum(Q[Y0:Y1, X0:X1], np.where(d2 < 1, heat[i] * (1 - 0.72 * d2), 0))
        k = 0.55 * Q; T[:] = np.maximum(np.maximum(T, Q), T + k - T * k)              # (strands melt together where they touch)
    def clear(s, x, y, r):                                                        # keeps a place free (the eye)
        h, w = s.T.shape; yy, xx = np.mgrid[0:h, 0:w] / float(SS); k = np.clip((np.hypot(xx + s.x0 - x, yy + s.y0 - y) / r - 0.55) / 0.45, 0, 1); s.T *= k; s.IN *= k
    def picture(s, mask, over=0.42, glow=0.42, soft=4.0):
        """mask(x, y): how deep inside the horse a point is, in pixels (0 outside)"""
        h, w = s.T.shape; yy, xx = np.mgrid[0:h, 0:w]; deep = np.clip(mask(xx / float(SS) + s.x0, yy / float(SS) + s.y0) / soft, 0, 1)
        hs = [p[0] for p in PAL]; st = lambda v, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
        A = np.stack([np.interp(s.T, hs, [p[c + 1] for p in PAL]) for c in range(4)], 2)
        aT = (A[:, :, 3] / 255.0) * (1 - deep) + st(s.T, 0.50, 1.0) * over * deep                        # inside: only the light of it
        hot = np.array((255, 246, 150.0)); rgbT = A[:, :, :3] * (1 - deep[:, :, None]) + hot * deep[:, :, None]
        aI = st(s.IN, 0.35, 1.0) * over; g = np.clip(blur((s.T > 0.22).astype(float), 2 * SS) * 1.5, 0, 1) * glow * (1 - deep)
        al = g; pm = np.array((112, 24, 8.0)) * al[:, :, None]
        for rgb, a in ((np.broadcast_to(hot, A[:, :, :3].shape), aI), (rgbT, aT)):
            pm = rgb * a[:, :, None] + pm * (1 - a[:, :, None]); al = a + al * (1 - a)
        H, W = h // SS, w // SS
        pm = pm.reshape(H, SS, W, SS, 3).mean(axis=(1, 3)); al = al.reshape(H, SS, W, SS).mean(axis=(1, 3))
        rgb = np.where(al[:, :, None] > 0.004, pm / np.maximum(al[:, :, None], 1e-3), 0); al = np.where(al > 0.03, al * 255, 0)
        return np.clip(np.dstack([rgb, al]), 0, 255).round().astype(np.uint8)
def depth(M, lim=8):                                                             # how deep inside M each pixel is
    d = np.zeros(M.shape); c = M.copy()
    for k in range(lim):
        d += c; n = c.copy(); n[1:] &= c[:-1]; n[:-1] &= c[1:]; n[:, 1:] &= c[:, :-1]; n[:, :-1] &= c[:, 1:]; c = n
    return d
DP = depth(D)
def look(F, dx=0.0, dy=0.0):                                                     # reads F (the horse's pixels) at any point
    def f(x, y):
        x, y = np.clip(x + dx - 0.5, 0, F.shape[1] - 1.001), y + dy - 0.5; out = (y < 0) | (y > F.shape[0] - 1.001); y = np.clip(y, 0, F.shape[0] - 1.001)
        i, j = y.astype(int), x.astype(int); q, p = y - i, x - j
        v = (F[i, j] * (1 - p) + F[i, j + 1] * p) * (1 - q) + (F[i + 1, j] * (1 - p) + F[i + 1, j + 1] * p) * q; return np.where(out, 0, v)
    return f
top = lambda x: int(np.argmax(D[:, int(x)])) if D[:, int(x)].any() else 200
def low(x, lim=72):
    c = np.where(D[:lim, int(x)])[0]; return int(c.max()) if len(c) else 0
info = {}
def save(name, S, jx, jy, **kw):
    A = S.picture(**kw); ys, xs = np.where(A[:, :, 3] > 8); a, b, c, d = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    b += (b - a) % 2; d += (d - c) % 2; b, d = min(b, A.shape[1]), min(d, A.shape[0])
    im = Image.fromarray(A[c:d, a:b], "RGBA"); im.save(os.path.join(OUT, name + ".png"))
    info[name] = {"size": list(im.size), "at": [round(float(jx - S.x0 - a), 1), round(float(jy - S.y0 - c), 1)]}
    print("%-8s %-10s joint at %s" % (name, im.size, info[name]["at"]))
def body(seed):
    g = np.random.default_rng(seed); S = Sheet(-52, -34, 172, 124); u = g.uniform
    xs = np.arange(17, 90, 3.1); big = g.permutation(len(xs)) % 3
    for i, x in enumerate(xs):                                                    # along its back and over the croup
        x = min(max(x + u(-1.2, 1.2), 17), 89); saddle = 50 < x < 80
        L = (u(40, 56), u(26, 36), u(15, 23))[big[i]] * (0.72 if saddle else 1.0)
        S.strand(x + 3, top(x) + u(4, 7), L, (u(7.5, 10), u(5.5, 7.5), u(3.5, 5))[big[i]], u(112, 135), u(146, 166), u(1.5, 4), u(0, 6.3), hot=u(0.9, 1.0), end=u(0.12, 0.25))
    for y in (40, 46, 52, 58):                                                    # off its hindquarters
        S.strand(24, y + u(-2, 2), u(18, 30), u(4.5, 6.5), u(165, 185), u(135, 155), 2.0, u(0, 6.3), hot=0.95)
    for x in np.arange(30, 104, 4.6):                                             # under its belly and off its breast: round the edge and back
        x = x + u(-1.5, 1.5); S.strand(x + 3, low(min(x + 3, 104)) - u(2, 4), u(17, 30), u(3.6, 5.6), u(192, 206), u(150, 172), u(0.8, 2.0), u(0, 6.3), hot=u(0.85, 0.98))
    for y in (42, 49, 56, 63):
        c = np.where(D[int(y)])[0]; S.strand(min(c.max(), 104) - 3.5, y + u(-2, 2), u(11, 17), u(4, 5.5), u(35, 60), u(105, 130), 1.0, u(0, 6.3), hot=0.92)
    for _ in range(22):                                                           # and all over its flank, see-through
        x = u(30, 104); t, b = top(x), low(x)
        if b - t > 14: S.strand(x, u(t + 7, b - 2), u(18, 34), u(2.6, 4.6), u(165, 185), u(150, 172), u(0.8, 2.2), u(0, 6.3), hot=u(0.75, 1.0), over=True)
    return S
def neck(seed):
    g = np.random.default_rng(seed); S = Sheet(12, -58, 140, 140); u = g.uniform
    cx, cy = [84, 88, 92, 96, 100, 104, 108, 112], [36, 32, 28, 24, 20, 17, 15, 14]
    for i, x in enumerate(np.arange(84, 112, 1.9)):                               # the mane: the longest of all
        k = (i + seed) % 3; y = np.interp(x, cx, cy)
        S.strand(x + 2, y + u(3, 6), (u(46, 62), u(30, 42), u(18, 27))[k], (u(7.5, 10), u(5.5, 7.5), u(3.6, 5))[k], u(112, 136), u(152, 174), u(2, 4.5), u(0, 6.3), hot=u(0.93, 1.0), end=u(0.12, 0.25))
    for x, y, L in ((114, 17, 24), (118, 20, 21), (122, 22, 17), (127, 28, 13), (132, 34, 12)):       # its forehead and nose
        S.strand(x, y + 2, L * u(0.85, 1.2), u(3.6, 5.4), u(85, 108), u(140, 165), 1.4, u(0, 6.3), hot=0.95)
    for x, y in ((102, 60), (103, 53), (106, 46), (110, 42)):          # its throat and jaw
        S.strand(x, y - 2.5, u(16, 26), u(3.6, 5), u(188, 202), u(150, 168), 1.2, u(0, 6.3), hot=0.9)
    for _ in range(12):
        k = u(0.1, 0.95); S.strand(94 + 16 * k + u(-3, 5), 54 - 28 * k + u(-4, 4), u(18, 30), u(2.6, 4.4), u(140, 160), u(155, 172), 1.4, u(0, 6.3), hot=u(0.75, 1.0), over=True)
    S.clear(124.4, 24.6, 6.0); return S
def leg(seed):                                                                    # a lower leg: from (0, 0) down to its hoof at (2, 27)
    g = np.random.default_rng(seed); S = Sheet(-52, -40, 90, 84); u = g.uniform
    for y in np.arange(-6, 24, 3.2): S.strand(2.2 + 0.05 * y, y + u(-1, 1), u(15, 27), u(3.8, 5.6), u(140, 165), u(118, 138), 1.6, u(0, 6.3), hot=u(0.88, 1.0))
    for x, y, L, b in ((2, 24, 30, 6.0), (4.5, 25, 24, 5.0), (6, 25.5, 17, 4.2)): S.strand(x, y, L, b, u(138, 152), u(108, 124), 2.0, u(0, 6.3), hot=0.96)
    return S
def tail(seed):                                                                   # the tail: from (0, 0) down to (-1.5, 38)
    g = np.random.default_rng(seed); S = Sheet(-62, -46, 90, 110); u = g.uniform
    for i, y in enumerate(np.arange(-2, 38, 3.0)):
        S.strand(1.5 - 0.04 * y, y + u(-1, 1), u(28, 40) if i % 2 == 0 else u(16, 25), u(5, 7) if i % 2 == 0 else u(3.6, 5), u(150, 175), u(122, 146), 2.4, u(0, 6.3), hot=u(0.88, 1.0))
    return S
if __name__ == "__main__":
    save("f_body1", body(3), 60.5, 49.5, mask=look(DP)); save("f_body2", body(8), 60.5, 49.5, mask=look(DP))
    save("f_neck1", neck(4), 90, 50, mask=look(DP)); save("f_neck2", neck(8), 90, 50, mask=look(DP))
    L_ = D.copy(); L_[:70] = False; L_[:, :80] = False; T_ = D.copy(); T_[:, 23:] = False
    save("f_leg", leg(2), 0, 0, mask=look(depth(L_), 91.5, 84), soft=2.2); save("f_tail", tail(5), 0, 0, mask=look(depth(T_), 19.5, 49), soft=2.5)
    json.dump(info, open(os.path.join(OUT, "coat_info.json"), "w"), indent=1)
