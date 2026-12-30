"""The user's own nine weapons, all on one picture: each one in two pieces (the weapon itself and the small part for the other end of the handle), the whip in four (the rod at the handle, the link
that is used again and again, the tip, the small part). Cuts them out and lays the pieces of each so far apart that the golden handle fits between them with GAP pixels of space on both sides.
All nine are made smaller by the same amount, so they keep the sizes they have beside each other in the drawing; nothing else is changed. The whip gets two pictures: hanging, and stretched out.
usage: python cut_weapons.py <the user's picture> <folder for weapon_<n>.png and weapons.json>"""
import json, math, os, sys
import cv2, numpy as np
from PIL import Image
GAP, HANDLE, MOST = 1, 19, 508                              # pixels of space; how long his handle is (both in his pixels); a picture of the game may not be longer than 512
SIZE = 2.2                                                  # so many pixels of the drawing are one of his pixels
# number: the box of the part behind the handle, the box of the weapon (left, top, right, bottom), its middle line (up and down in the drawing: x; the scythe lies: y), where the handle begins,
# and the side of the sharp edge or of the claws, which is the side of his knuckles (1 = right, -1 = left; the scythe: up)
W = {1: ((85, 617, 134, 684), (41, 56, 177, 548), 109, 547, 1),          # lance
     2: ((610, 234, 622, 277), (576, 30, 682, 168), 615.5, 167, 1),      # hatchet
     3: ((381, 541, 393, 584), (348, 198, 394, 524), 386.5, 473, -1),    # stiletto (its claws reach back under the handle)
     4: ((463, 480, 485, 516), (453, 135, 495, 416), 473.5, 415, 1),     # bastard sword
     5: ((537, 376, 583, 432), (502, 10, 618, 309), 559.5, 308, 1),      # rapier
     6: ((403, 330, 434, 461), (301, 25, 535, 257), 418.5, 256, 1),      # hammer
     7: ((254, 545, 282, 603), (182, 17, 352, 473), 267, 472, 1),        # greatsword
     9: ((206, 597, 554, 672), (623, 290, 989, 737), 647.5, 623, -1)}    # scythe (it lies in the drawing, its blade up)
# the whip: rod = from the handle to its ring; link: ring below, point above; tip: ring below; end = the part behind the handle. ring, point = the places that lie on each other
ROD, LINK, TIP, END = (713, 374, 760, 470), (667, 121, 714, 273), (703, 40, 739, 126), (721, 535, 751, 597)
RING, POINT, TIPRING, FOOT = (690.5, 251), (685.5, 128), (723.5, 115.5), (734, 469); RODRING = (736, 368)
HANG = (12, 38, 6, -44, -20, 24)                            # the directions of its links as it hangs behind his hand, the last one is its tip (degrees, + = down)
LASH = (1.5, -2.5, 3, -1.5, -3, 1)                          # ...and stretched out as it strikes
def over(o, p):
    """p on top of o (both with straight colours)"""
    a, b = p[..., 3:] / 255, o[..., 3:] / 255; c = a + b * (1 - a); o[..., :3] = np.where(c > 0, (p[..., :3] * a + o[..., :3] * b * (1 - a)) / np.maximum(c, 1e-6), 0); o[..., 3:] = c * 255
class Board:
    """a weapon in his pixels: x = 0 is the opening of the handle, + x away from his hand, + y the side of his knuckles; fine = so many pixels of the picture are one of his"""
    def __init__(s, box, fine): s.x0, s.y0, s.fine = box[0], box[1], fine; s.a = np.zeros((math.ceil((box[3] - box[1]) * fine), math.ceil((box[2] - box[0]) * fine), 4), np.float32)
    def put(s, piece, M):
        """piece: from the drawing; M = 2 x 3: a place of the drawing (in the piece) -> his pixels"""
        k = 4 if s.fine < SIZE else 1; F = s.fine * k; T = np.array([[M[0][0] * F, M[0][1] * F, (M[0][2] - s.x0) * F], [M[1][0] * F, M[1][1] * F, (M[1][2] - s.y0) * F]], np.float64)
        T[:, 2] += T[:, 0] * .5 + T[:, 1] * .5 - .5                                       # (the middle of the first pixel lies half a pixel inside)
        p = piece.astype(np.float32); p[..., :3] *= p[..., 3:] / 255; q = cv2.warpAffine(p, T, (s.a.shape[1] * k, s.a.shape[0] * k), flags=cv2.INTER_LINEAR if k > 1 else cv2.INTER_NEAREST)
        if k > 1: q = cv2.resize(q, (s.a.shape[1], s.a.shape[0]), interpolation=cv2.INTER_AREA)
        q[..., :3] = np.where(q[..., 3:] > 1, q[..., :3] * 255 / np.maximum(q[..., 3:], 1), 0); over(s.a, q)
    def done(s):
        a = np.clip(np.round(s.a), 0, 255).astype(np.uint8); a[a[..., 3] < 10] = 0; ys, xs = np.nonzero(a[..., 3]); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        return a[y0:y1, x0:x1], (s.x0 + x0 / s.fine, s.y0 + y0 / s.fine)
def lying(box, mid, foot, side, at):
    """how a piece that stands in the drawing (its point up) comes to lie: up -> along the weapon, the sharp side -> down. foot = the row that comes to lie at `at` (his pixels)"""
    k = 1 / SIZE; return [[0, -k, (foot - box[1]) * k + at], [side * k, 0, side * (box[0] - mid) * k]]
def main(src, out):
    im = np.array(Image.open(src).convert("RGBA")); seen = (im[..., 3] > 0).astype(np.uint8); n_, lab, st, _ = cv2.connectedComponentsWithStats(seen, connectivity=8); crumbs = [i for i in range(1, n_) if st[i][4] < 20]
    print("left out:", [(tuple(int(v) for v in st[i][:4]), im[lab == i][0].tolist()) for i in crumbs], "(crumbs that belong to nothing)"); im[np.isin(lab, crumbs)] = 0
    used = np.zeros(im.shape[:2], int); table = {}
    def cut(b):
        """the one piece this box is for (corners of its neighbours that lie in the box too are left out)"""
        l = lab[b[1]:b[3], b[0]:b[2]]; i = np.bincount(l[l > 0]).argmax(); on = l == i; used[b[1]:b[3], b[0]:b[2]] += on; return im[b[1]:b[3], b[0]:b[2]] * on[..., None]
    def save(name, B, reach):
        a, c = B.done(); Image.fromarray(a, "RGBA").save(os.path.join(out, "weapon_%s.png" % name)); table[name] = dict(corner=[round(v, 3) for v in c], fine=round(B.fine, 4)); print(name, a.shape[1], "x", a.shape[0], "corner %.1f, %.1f" % c, "reaches %.0f of his pixels, edge %.0f, %.2f pixels for one of his" % (a.shape[1] / B.fine + c[0], a.shape[0] / B.fine + c[1], B.fine))
        assert max(a.shape[:2]) <= 512 and abs(a.shape[1] / B.fine + c[0] - reach) < 1.5, (a.shape, reach)
    k = 1 / SIZE
    for n, (r, f, mid, foot, side) in W.items():
        a, b = cut(r), cut(f); lay = n == 9
        # (the row or column where the piece behind the handle ends)
        rows = np.nonzero(a[..., 3].max(1) > 40)[0]; cols = np.nonzero(a[..., 3].max(0) > 40)[0]
        if lay:
            Mf = [[k, 0, (f[0] - foot) * k + GAP], [0, -k, (mid - f[1]) * k]]; Mr = [[k, 0, (r[0] - r[0] - cols[-1] - 1) * k - HANDLE - GAP], [0, -k, (mid - 2.5 - r[1]) * k]]
            box = [-HANDLE - GAP - (r[2] - r[0]) * k - 2, (mid - f[3]) * k - 3, (f[2] - foot) * k + GAP + 3, (mid - f[1]) * k + 3]
        else:
            Mf, Mr = lying(f, mid, foot, side, GAP), lying(r, mid, r[1] + int(rows[0]), side, -HANDLE - GAP)
            box = [min(-HANDLE - GAP - (r[3] - r[1]) * k, (foot - f[3]) * k) - 2, min(side * (f[0] - mid), side * (f[2] - mid)) * k - 3, (foot - f[1]) * k + GAP + 3, max(side * (f[0] - mid), side * (f[2] - mid)) * k + 3]
        fine = min(SIZE, MOST / (box[2] - box[0] - 5)); B = Board(box, fine); B.put(a, Mr); B.put(b, Mf); save(str(n), B, ((f[2] - foot) if lay else (foot - f[1])) * k + GAP - .5)
    # the whip
    rod, link, tip, end = cut(ROD), cut(LINK), cut(TIP), cut(END); rows = np.nonzero(end[..., 3].max(1) > 40)[0]
    step = math.hypot(RING[0] - POINT[0], RING[1] - POINT[1]) * k; tilt = math.degrees(math.atan2(POINT[0] - RING[0], RING[1] - POINT[1]))      # (the link leans a little in the drawing)
    def turned(box, hub, at, deg):
        """a piece that stands in the drawing, its point up: hub (in the drawing) comes to lie at `at`, and it points deg degrees below the line of the weapon"""
        c, s = math.cos(math.radians(deg)) * k, math.sin(math.radians(deg)) * k; ex, ey = (-s, c), (-c, -s); dx, dy = box[0] - hub[0], box[1] - hub[1]
        return [[ex[0], ey[0], at[0] + ex[0] * dx + ey[0] * dy], [ex[1], ey[1], at[1] + ex[1] * dx + ey[1] * dy]]
    for name, way in (("8", HANG), ("8e", LASH)):
        q = (GAP + (FOOT[1] - RODRING[1]) * k, 0.0); P = [q]
        for d in way[:-1]: q = (q[0] + step * math.cos(math.radians(d)), q[1] + step * math.sin(math.radians(d))); P.append(q)
        L = (TIPRING[1] - TIP[1]) * k; e = (q[0] + L * math.cos(math.radians(way[-1])), q[1] + L * math.sin(math.radians(way[-1]))); X, Y = [p[0] for p in P] + [e[0]], [p[1] for p in P] + [e[1]]
        box = [-HANDLE - GAP - (END[3] - END[1]) * k - 2, min(Y) - 14, max(X) + 14, max(Y) + 14]; fine = min(SIZE, MOST / (box[2] - box[0] - 12)); B = Board(box, fine)
        B.put(end, lying(END, 736, END[1] + int(rows[0]), 1, -HANDLE - GAP)); B.put(tip, turned(TIP, TIPRING, P[-1], way[-1]))
        for p, d in list(zip(P, way[:-1]))[::-1]: B.put(link, turned(LINK, RING, p, d - tilt))      # (from the tip to his hand: the point of each link lies on the ring of the next one)
        B.put(rod, lying(ROD, FOOT[0], FOOT[1], 1, GAP)); save(name, B, B.done()[0].shape[1] / fine + B.done()[1][0])
    on = im[..., 3] > 0; left = on & (used == 0); left[238:374, 713:760] = False           # (the upper half of the first piece of the whip is the link once more: the ring and the rod above it)
    print("not used:", int(left.sum()), "pixels"); assert not left.any()
    json.dump(table, open(os.path.join(out, "weapons.json"), "w"))
if __name__ == "__main__": main(*sys.argv[1:3])
