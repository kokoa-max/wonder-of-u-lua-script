import math, sys
import numpy as np
LEN, FRONT, REAR = 1.517, .50, 1.016
def sim(P, T=2.6, dt=1/60):
    w1, z1, w2, z2, g1, g2, pf, pr, kr, wait, every = P
    a = b = va = vb = 0; v = 4.2; nxt = 0; kick = None; out = []; t = 0
    while t < T:
        tgt = 10 if t < 1.6 else (0 if t < 1.95 else -10)
        nv = v + (tgt - v) * (1 - (1 - .16) ** (dt * 60)) if not (1.6 < t < 1.95) else max(0, v - 60 * dt)
        dv = nv - v; v = nv; a -= dv * g1; b -= dv * g2
        if t >= nxt and t < 1.55: nxt = t + every; va += pf; vb -= pr; kick = t + wait
        if kick is not None and t >= kick: kick = None; vb += kr
        for _ in range(2):
            h = dt / 2
            va += (-w1 * w1 * a - 2 * z1 * w1 * va) * h; a += va * h
            vb += (-w2 * w2 * b - 2 * z2 * w2 * vb) * h; b += vb * h
        k = 1 + (a - b) / LEN; out.append((t, a, b, k, v)); t += dt
    return np.array(out)
SETS = {'A': (26, .55, 17, .45, .012, .040, 5.0, 2.2, 3.2, .09, .36), 'B': (24, .5, 15, .5, .012, .045, 6.5, 3.2, 4.2, .10, .38), 'C': (28, .6, 18, .4, .010, .040, 8.0, 4.0, 5.0, .08, .34)}
from PIL import Image, ImageDraw
im = Image.new('RGB', (1500, 340 * len(SETS)), (250, 250, 250)); d = ImageDraw.Draw(im)
for n, (name, P) in enumerate(SETS.items()):
    o = sim(P); y0 = 340 * n + 200
    for lv in (.7, .8, .9, 1, 1.1, 1.2, 1.3, 1.4, 1.5): Y = y0 - (lv - 1) * 260; d.line((0, Y, 1500, Y), fill=(200, 200, 200) if lv != 1 else (120, 120, 120)); d.text((4, Y - 10), '%.1f' % lv, fill=(90, 90, 90))
    X = lambda t: 40 + t * 540
    for q in range(len(o) - 1):
        d.line((X(o[q, 0]), y0 - (o[q, 3] - 1) * 260, X(o[q + 1, 0]), y0 - (o[q + 1, 3] - 1) * 260), fill=(200, 30, 30), width=3)
        d.line((X(o[q, 0]), y0 - o[q, 1] * 260, X(o[q + 1, 0]), y0 - o[q + 1, 1] * 260), fill=(30, 120, 30), width=1); d.line((X(o[q, 0]), y0 - o[q, 2] * 260, X(o[q + 1, 0]), y0 - o[q + 1, 2] * 260), fill=(30, 30, 200), width=1)
    d.text((60, 340 * n + 8), '%s  stretch (red), front (green), rear (blue) | most %.2f least %.2f | in the steady run %.2f - %.2f' % (name, o[:, 3].max(), o[:, 3].min(), o[40:92, 3].min(), o[40:92, 3].max()), fill=(0, 0, 0))
    print(name, 'k in the steady run %.2f .. %.2f, start most %.2f, stop least %.2f, turn most %.2f | front %.2f..%.2f rear %.2f..%.2f' % (o[40:92, 3].min(), o[40:92, 3].max(), o[:20, 3].max(), o[96:115, 3].min(), o[117:, 3].max(), o[:, 1].min(), o[:, 1].max(), o[:, 2].min(), o[:, 2].max()))
im.save('/tmp/claude-0/s/411227670288/scratchpad/yoru/v17/spring.png')
