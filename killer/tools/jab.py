"""The arms of the barrage: his forearm with the glove, the golden handle and the user's stiletto, stretched out level, torn off behind the elbow in black and white lines of speed.
The script shows it for a blink at each stab, at changing heights, so that he seems to have many arms at once.
usage: python jab.py <out.png>   (two of its pixels are one of his)"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import rig, hold, poses
Z = 2                                                                                    # its pixels for one of his
def picture():
    """-> picture, the place of his elbow in it (its pixels)"""
    p = hold.make(poses.STABS); W, H = 600, 200; at = (-40, 330); c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    o = rig.solve({k: v for k, v in p.items() if k in rig.ZERO}); e = o["fore"][0]; at = (130 - e[0] * Z, 92 - (e[1] + rig.J["hip"][1] - rig.S["ground"]) * Z)
    hold.show(c, p, at, Z, 3, order=["fore", "hand"]); a = np.array(c); on = a[..., 3] > 127; ex, ey = 130, 92; r = np.random.default_rng(11)
    out = np.zeros_like(a); out[on] = a[on]
    xs = np.nonzero(on.any(0))[0]; sx, tip = xs.min(), xs.max(); sleeve = [y for y in range(H) if on[y, sx + 12:sx + 34].any()]; y0, y1 = min(sleeve) // Z * Z, max(sleeve)
    for y in range(y0 - 2 * Z, y1 + 2 * Z, Z):                                            # behind the sleeve: torn lines, each one of its own length, black with a few white ones
        q = (y - y0) / max(1, y1 - y0); inside = 0 <= q <= 1; mid = max(0, 1 - abs(2 * q - 1) ** 2.2); n = int(16 + 74 * mid * (.35 + .65 * r.random()) + 10 * r.random()); v = r.random()
        col = (238, 240, 248) if v < .22 else (112, 118, 138) if v < .34 else (12, 13, 17) if v < .84 else (32, 35, 44)
        end = sx + 4 + int(r.integers(4, 40)) if inside else sx + int(r.integers(10, 60))
        if not inside: col = (236, 238, 248)
        out[y:y + Z, max(0, sx - n):end] = (*col, 255)
        if r.random() < .55: g = sx - n + int(r.integers(4, max(5, n - 4))); out[y:y + Z, max(0, g):g + int(r.integers(4, 12))] = 0      # a gap in it
    white = np.zeros((H, W), bool)                                                        # long white lines beside the glove and the blade: it is still flying
    by = int(np.median(np.nonzero(on[:, tip - 60:tip - 20])[0]))
    for dy, a0, a1 in ((-16, 190, 312), (-10, 256, 416), (9, 230, 350), (15, 270, 392), (21, 180, 246), (-23, 170, 234)):
        y = (by + dy) // Z * Z; white[y:y + Z, a0:a1] = True
        for g in range(int(r.integers(1, 3))): k = int(r.integers(a0 + 10, a1 - 14)); white[y:y + Z, k:k + int(r.integers(4, 10))] = False
    white &= ~on; out[white] = (236, 240, 250, 255)
    im = Image.fromarray(out, "RGBA"); b = im.getbbox(); b = (b[0] // Z * Z, b[1] // Z * Z, b[2], b[3]); return im.crop(b), (ex - b[0], ey - b[1])
if __name__ == "__main__":
    im, e = picture(); bg = Image.new("RGBA", im.size, (125, 123, 118, 255)); bg.alpha_composite(im); bg.resize((im.width * 3, im.height * 3), Image.NEAREST).convert("RGB").save(sys.argv[1]); print(im.size, e)
