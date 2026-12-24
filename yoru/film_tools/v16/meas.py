# how high his feet are above the ground in every picture of a piece of the user's video (metres; his height is the measure: 1.73 m)
import sys, os, numpy as np
from PIL import Image
D = sys.argv[1]; t0 = float(sys.argv[2]); x0, x1 = (int(v) for v in sys.argv[3].split(',')) if len(sys.argv) > 3 else (330, 1130)
for n in sorted(os.listdir(D)):
    a = np.asarray(Image.open(D + '/' + n).convert('RGB')).astype(int); g = a[..., :3].mean(-1); c = a[:, x0:x1]
    # the ground: the row where the picture gets dark (about 50) all over the width
    col = np.median(g[:, 400:1100], axis=1); r = [y for y in range(200, 718) if col[y] < 62 and col[y - 3] > 80]; gy = r[0] if r else -1
    # he: the white robe and the dark blue coat: pixels far from the grey of the map
    q = (np.abs(c - np.median(c[60:max(61, gy - 40)], axis=(0, 1))).sum(-1) > 90); q[max(0, gy - 2):] = False; q[:30] = False
    white = (c.min(-1) > 170) & (np.ptp(c, axis=-1) < 60); white[max(0, gy - 2):] = False; white[:40] = False
    cols = np.nonzero(white.sum(0) > 14)[0]
    if not len(cols): print(n, 'ground', gy, 'no robe'); continue
    m = int(np.median(cols)); w = white[:, max(0, m - 45):m + 45]; rows = np.nonzero(w.sum(1) > 5)[0]; print('%s  %.3f  ground %d  robe %d to %d  x %d  -> lowest white %d px above the ground' % (n[:3], t0 + (int(n[:3]) - 1) / 30, gy, rows.min(), rows.max(), m + x0, gy - rows.max()))
