"""Cuts the user's BURNING HORSE picture (36828) into the pieces the chip draws while the horse is sun powered, on the
very same joints as the dark horse (it is the same picture, 10 pixels further right and 12 lower), and makes the three
FIRE STREAKS (36829, 36830, 36831) level, so they can lie along the ground.
  s_body, s_neck (with the burning mane), s_tail, s_fup / s_flow (front leg), s_hup / s_hlow (hind leg)
  streak1, streak2, streak3
  h_fupB, h_flowB, h_hupB, h_hlowB: the dark horse's far legs, brightened; the chip tints them back to exactly the
  colours they had, and to glowing orange while the horse is sun powered (so they need no pictures of their own).
Every colour is the user's own; only the edges where two pieces meet are softened (each lies over the other there).
Usage: python cut_sun.py <uploads dir> <textures dir>"""
import json, os, sys
import numpy as np
from PIL import Image
U, OUT = sys.argv[1], sys.argv[2]
OX, OY = 10, 12
im = Image.open(os.path.join(U, "56cafd30-image.png")).convert("RGBA"); A = np.asarray(im).astype(float); H, W = A.shape[:2]
Y, X = np.mgrid[0:H, 0:W].astype(float); X, Y = X - OX, Y - OY                     # the dark horse's own pixels
def step(v, a, b):                                                                # 0 at a, 1 at b, soft between
    t = np.clip((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# the dark horse's back line: what burns above it, behind the neck, is the mane
D = np.asarray(Image.open(os.path.join(U, "fa5254e2-image.png")).convert("RGBA"))[:, :, 3] > 40
top = np.array([np.argmax(D[:, x]) if 0 <= x < D.shape[1] and D[:, x].any() else 999 for x in range(-OX, W - OX)], float)
TOP = np.tile(top, (H, 1))
NA, NB = (86.0, 33.0), (102.0, 68.0)                                              # the neck's line, from the withers to the chest
nl = ((X - NA[0]) * (NB[1] - NA[1]) - (Y - NA[1]) * (NB[0] - NA[0])) / np.hypot(NB[0] - NA[0], NB[1] - NA[1])     # > 0: the neck's side
mane = step(X, 53, 59) * step(TOP - Y, 0.0, 2.0) * (X < 101)
neck = np.maximum(step(nl, -1.0, 4.0) * step(74 - Y, 0, 6), mane)
under_neck = step(nl, 9.0, 13.0)                                                  # the body goes on this far under the neck
front = step(X, 79, 84) * step(108 - X, 0, 4) * step(Y, 61, 66.5)
gap = 22.6                                                                        # between the hanging tail and the hind leg
hind = step(X, gap - 1.6, gap - 0.4) * step(54 - X, 0, 5) * step(Y, 56, 61.5)
tail = np.where(Y < 50, step(28 - X, 0, 6), step(gap + 0.9 - np.clip((Y - 74) * 0.35, 0, 4) - X, 0, 1.2 + np.clip((Y - 74) * 0.2, 0, 3))) * step(Y, 40, 45) * step(94 - Y, 0, 6)
fr_cut = step(X, 80, 85) * step(107 - X, 0, 3) * step(Y, 68, 72)                  # below here the body leaves the legs to themselves
hi_cut = step(X, 20, 23) * step(53 - X, 0, 7) * step(Y, 64.5, 69)
ta_cut = step(gap + 0.4 - X, 0, 1.4) * step(Y, 46, 49)
under_mane = step(X, 57, 64) * step(TOP - Y, 3.0, 6.5) * (X < 101)                 # ...and a little way up under the mane
body = (1 - under_neck) * (1 - under_mane) * (1 - np.maximum(np.maximum(fr_cut, hi_cut), ta_cut)) * step(79 - Y, 0, 4)
P = {"s_body": body, "s_neck": neck, "s_tail": tail * (Y > 36),
     "s_fup": front * step(89.5 - Y, 0, 3), "s_flow": front * step(Y, 80.5, 84), "s_hup": hind * step(86.5 - Y, 0, 3), "s_hlow": hind * step(Y, 77.5, 81)}
# the joints, in the dark horse's pixels (the same ones the chip already uses)
J = {"s_body": (18 + 42.5, 31 + 18.5), "s_neck": (86 + 4, 14 + 36), "s_tail": (15 + 4.5, 47 + 2), "s_fup": (85 + 6.5, 62 + 3), "s_flow": (85 + 5.5, 83 + 1),
     "s_hup": (21 + 12, 57 + 3), "s_hlow": (21 + 5.5, 80 + 1)}
info = {}; pics = {}
for k, m in P.items():
    q = A.copy(); q[:, :, 3] = np.round(A[:, :, 3] * np.clip(m, 0, 1)); a = q[:, :, 3] > 2
    ys, xs = np.where(a); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    x1 += (x1 - x0) % 2; y1 += (y1 - y0) % 2; x1, y1 = min(x1, W), min(y1, H)
    p = Image.fromarray(q[y0:y1, x0:x1].astype(np.uint8), "RGBA"); p.save(os.path.join(OUT, k + ".png")); pics[k] = (q, (x0, y0, x1, y1))
    info[k] = {"size": p.size, "at": (round(float(J[k][0] + OX - x0), 1), round(float(J[k][1] + OY - y0), 1))}
    print("%-7s %-10s at %s" % (k, p.size, info[k]["at"]))
# put back together (in the chip's drawing order) it must be the user's picture again
acc = np.zeros((H, W, 4))
for k in ("s_tail", "s_body", "s_hup", "s_hlow", "s_fup", "s_flow", "s_neck"):
    q = pics[k][0]; a = q[:, :, 3:4] / 255; b = acc[:, :, 3:4]; out = a + b * (1 - a)
    acc[:, :, :3] = np.where(out > 0, (q[:, :, :3] * a + acc[:, :, :3] * b * (1 - a)) / np.maximum(out, 1e-6), 0); acc[:, :, 3:4] = out
g = 128.0; one = A[:, :, :3] * A[:, :, 3:4] / 255 + g * (1 - A[:, :, 3:4] / 255); two = acc[:, :, :3] * acc[:, :, 3:4] + g * (1 - acc[:, :, 3:4]); d = np.abs(one - two).max(axis=2)
print("put together again, over grey: mean difference %.2f of 255, %d of %d pixels off by more than 12, worst %d" % (d.mean(), (d > 12).sum(), (A[:, :, 3] > 8).sum(), d.max()))
Image.fromarray(np.clip(two, 0, 255).astype(np.uint8)).save("/tmp/claude-0/s/411227670288/scratchpad/sun/joined.png")
# ---- the three streaks, turned level about their own bright line, nothing else
for i, f in enumerate(("113f844d", "14061e7e", "cc861ef6"), 1):
    s = Image.open(os.path.join(U, f + "-image.png")).convert("RGBA"); a = np.asarray(s).astype(float); w = (a[:, :, 3] / 255) ** 2
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]; mx, my = (xx * w).sum() / w.sum(), (yy * w).sum() / w.sum()
    ang = 0.5 * np.arctan2(2 * (w * (xx - mx) * (yy - my)).sum(), (w * (xx - mx) ** 2).sum() - (w * (yy - my) ** 2).sum()); deg = np.degrees(ang)
    # (colours weighted by how solid they are, so no pale edge appears)
    pm = a.copy(); pm[:, :, :3] *= a[:, :, 3:4] / 255; pad = 60
    big = np.zeros((a.shape[0] + 2 * pad, a.shape[1] + 2 * pad, 4)); big[pad:-pad, pad:-pad] = pm
    ch = [np.asarray(Image.fromarray(big[:, :, c].astype(np.float32), "F").rotate(deg, resample=Image.BICUBIC, center=(mx + pad, my + pad))) for c in range(4)]
    r = np.stack(ch, axis=2); al = np.clip(r[:, :, 3], 0, 255); rgb = np.where(al[:, :, None] > 0.5, r[:, :, :3] / np.maximum(al[:, :, None] / 255, 1e-3), 0)
    o = np.dstack([np.clip(rgb, 0, 255), al]).round().astype(np.uint8); ys, xs = np.where(o[:, :, 3] > 5); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    # the cut-outs have a hard, stair-stepped edge on one side or both; turned level it would show as a row of dots, so
    # the outermost two or three pixels there fade out along a smooth line (the fire inside is not touched)
    al = o[:, :, 3].astype(float); hh, ww = al.shape; R = np.arange(hh)[:, None]
    def smooth(v, r=5): return np.array([np.nanmean(v[max(0, x - r):x + r + 1]) if np.isfinite(v[max(0, x - r):x + r + 1]).any() else np.nan for x in range(ww)])
    f = np.ones((hh, ww))
    for flip in (False, True):
        q = al[::-1] if flip else al
        has = (q > 8).any(axis=0); e = np.where(has, np.argmax(q > 8, axis=0), np.nan)
        # how hard the edge is here: how solid the fire is just inside it (a soft tip stays exactly as it is)
        h = np.array([q[int(e[x]):int(e[x]) + 4, x].max() if has[x] else 0.0 for x in range(ww)])
        h = np.clip((smooth(h, 8) - 60) / 90, 0, 1); e = np.where(np.isfinite(smooth(e)), smooth(e), -99)
        g = 1 - h * (1 - step(R - e, -0.6, 2.6)); f = np.minimum(f, g[::-1] if flip else g)
    o = o.copy(); o[:, :, 3] = np.round(al * f)
    p = Image.fromarray(o[y0:y1, x0:x1], "RGBA"); p.save(os.path.join(OUT, "streak%d.png" % i)); info["streak%d" % i] = {"size": p.size, "turned": round(float(deg), 1)}
    print("streak%d" % i, s.size, "was tilted %.1f degrees ->" % -deg, p.size)
# ---- the far legs: the dark pictures brightened (the chip tints them back down by the same amount)
L = {k: np.asarray(Image.open(os.path.join(OUT, k + ".png")).convert("RGBA")).astype(float) for k in ("h_fup", "h_flow", "h_hup", "h_hlow")}
mx = max(v[:, :, :3][v[:, :, 3] > 40].max() for v in L.values()); K = 255.0 / mx
for k, v in L.items():
    q = v.copy(); q[:, :, :3] = np.clip(np.round(v[:, :, :3] * K), 0, 255); Image.fromarray(q.astype(np.uint8), "RGBA").save(os.path.join(OUT, k + "B.png"))
    back = np.round(q[:, :, :3] * (0.58 / K)); was = np.round(v[:, :, :3] * 0.58); print(k + "B", "brightest was", mx, "| tinted back: worst difference", np.abs(back - was)[v[:, :, 3] > 0].max())
info["far_bright"] = round(float(K), 4); print("brightened by %.4f" % K)
json.dump(info, open(os.path.join(OUT, "..", "tools", "sun_info.json"), "w"), indent=1)
