# the notch in the robe while he kneels: close up, as it is / without the thigh pictures / which robe strips lie where
import os, sys
os.environ["SET"] = "DODGE_ON=false;" + os.environ.get("SET", "")
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
m = Living(3.0, own=1, name="Living melon"); start(); secs(2.5)
St()["phase"] = 2; St()["hp"] = 5; shot(40); L = []; I = []
for k in range(84):
    frame()
    if k in (1, 30, 60, 80):
        s = snap(); A = St()['A']; x, y = A['x'], A['y']
        I += [show(s, 460, 400, 620, x + .12, -.3, 'picture %d' % k), show([q for q in s if 'thigh' not in q[0]], 460, 400, 620, x + .12, -.3, 'without the thighs')]
        n = naked(s, x, y); ys, xs = np.nonzero(n[1]); print(k, round(n[0], 1), 'at', (round(xs.mean() / NPPM - 760 / NPPM / 2, 3), round((620 - .3 * NPPM - ys.mean()) / NPPM, 3)) if len(xs) else None, 'without thighs', round(naked([q for q in s if 'thigh' not in q[0]], x, y)[0], 1))
sheet(I, 4, sys.argv[1])
