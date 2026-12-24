# would anybody see it if a thigh were not drawn? every picture of a scene with and without it: thighs.py <scene> ...   (B = the far one, both)
import sys, json, os
os.environ.setdefault('CHIP', '/home/user/yoru/yoru.lua')
import re
import numpy as np
from PIL import Image
exec(open('yoru/draw.py').read())
o = [int(v) for v in re.findall(r'\{ "thigh[BF]", "\w+", (\d+) \}', open('/home/user/yoru/src/1_config.lua').read())]; OB, OF = min(o), max(o)
for sc in sys.argv[1:]:
    F = json.load(open('yoru/film/%s.json' % sc)); step = max(1, len(F) // 45); w1 = w2 = 0; a1 = a2 = -1; n1 = n2 = 0
    for i in range(0, len(F), step):
        s = [tuple(tuple(v) if isinstance(v, list) else v for v in q) for q in F[i]['s'] if not q[0].startswith('melon')]; leg = [q for q in s if q[8] == OB and (q[7] or 0) > .2]
        if not leg: continue
        x = leg[0][1]; A = np.array(show(s, 420, 420, 238, x, .3, '')).astype(int)
        for both in (0, 1):
            t = [q for q in s if not (q[8] == OB or (both and q[8] == OF))]; B = np.array(show(t, 420, 420, 238, x, .3, '')).astype(int)
            n = (np.abs(A - B).max(2) > 40).sum() / 4
            if both: n2 += n > 6; (w2, a2) = (n, i) if n > w2 else (w2, a2)
            else: n1 += n > 6; (w1, a1) = (n, i) if n > w1 else (w1, a1)
    print('%-9s %3d pictures looked at | without the far thigh: worst %5.1f picture pixels (picture %d), %d pictures over 6 | without both: worst %5.1f (picture %d), %d over 6' % (sc, len(range(0, len(F), step)), w1, a1, n1, w2, a2, n2))
