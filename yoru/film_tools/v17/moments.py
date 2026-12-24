# many moments of his clothes in the running pose, to choose one: moments.py <out.png> <how many> <pictures between> [columns] [ppm]
import os, sys
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
n, step, cols, P = int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]) if len(sys.argv) > 4 else 5, float(sys.argv[5]) if len(sys.argv) > 5 else 170
FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX"))); only = lambda k: k not in FXN
start(); secs(3.0); press('b7'); stick(1); secs(1.5); L = []
for i in range(n):
    L.append(show(snap(), int(1.95 * P), int(1.35 * P), P, St()['A']['x'] - .26, 0.06, '%d' % (i * step), bg=(125, 123, 118, 255), only=only)); frames(step)
sheet(L, cols, sys.argv[1]); print(errors()[:2])
