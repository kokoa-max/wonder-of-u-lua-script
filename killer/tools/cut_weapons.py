"""The user's own seven weapons: all on one picture, each one in two pieces (the small part behind the handle, and the weapon itself). Cuts them out and lays the two pieces of each so far
apart that the golden handle fits between them with GAP pixels of space on both sides. Nothing of the drawing is changed.
usage: python cut_weapons.py <the user's picture> <folder for weapon_<n>.png and weapons.json>"""
import json, os, sys
import numpy as np
from PIL import Image
GAP, HANDLE = 1, 19                                         # pixels of space; how long his handle is (in his pixels)
# number: the box of the part behind the handle, the box of the weapon (left, top, right, bottom), the column where the weapon itself begins, the row of its middle line
W = {1: ((180, 307, 237, 333), (257, 300, 432, 340), 257, 320),        # lance
     2: ((223, 132, 249, 140), (266, 123, 339, 166), 266, 136),        # hatchet
     3: ((183, 639, 217, 646), (218, 639, 358, 658), 234, 643),        # stiletto (its long claw reaches back under the handle)
     4: ((175, 509, 193, 521), (228, 501, 360, 529), 228, 515),        # bastard sword
     5: ((193, 582, 214, 591), (239, 564, 369, 611), 239, 587),        # rapier
     7: ((187, 223, 216, 237), (242, 198, 474, 265), 242, 230),        # greatsword
     9: ((145, 384, 280, 412), (296, 368, 507, 547), 296, 400)}        # scythe
NOT = {9: (296, 480, 380, 547)}                              # (the end of the bastard sword lies in the scythe's box)
def main(src, out):
    im = np.array(Image.open(src).convert("RGBA")); used = np.zeros(im.shape[:2], int); table = {}
    for n, (r, f, x0, y0) in W.items():
        my = im.copy()
        if n in NOT: u = NOT[n]; my[u[1]:u[3], u[0]:u[2]] = 0
        for u in (r, f): used[u[1]:u[3], u[0]:u[2]] += my[u[1]:u[3], u[0]:u[2], 3] > 0
        a, b = my[r[1]:r[3], r[0]:r[2]], my[f[1]:f[3], f[0]:f[2]]
        # in the coordinates of the weapon: x = 0 is the opening of the handle, y = 0 its middle line
        ax, ay, bx, by = -HANDLE - GAP - a.shape[1], r[1] - y0, GAP + f[0] - x0, f[1] - y0
        ox, oy = min(ax, bx), min(ay, by); o = np.zeros((max(ay + a.shape[0], by + b.shape[0]) - oy, max(ax + a.shape[1], bx + b.shape[1]) - ox, 4), np.uint8)
        for p, x, y in ((a, ax - ox, ay - oy), (b, bx - ox, by - oy)): q = o[y:y + p.shape[0], x:x + p.shape[1]]; q[p[..., 3] > 0] = p[p[..., 3] > 0]
        assert (o[..., 3] > 0).sum() == (a[..., 3] > 0).sum() + (b[..., 3] > 0).sum(), n
        Image.fromarray(o, "RGBA").save(os.path.join(out, "weapon_%d.png" % n)); table[n] = dict(hold=[-ox, -oy])
        print(n, o.shape[1], "x", o.shape[0], "opening of the handle at", table[n]["hold"])
    assert (used == (im[..., 3] > 0)).all(), "every pixel of the picture belongs to exactly one weapon"
    json.dump(table, open(os.path.join(out, "weapons.json"), "w"))
if __name__ == "__main__": main(*sys.argv[1:3])
