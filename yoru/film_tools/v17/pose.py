# how he looks in the run: pose.py <out.png> [phase 1|2] [pictures between two shots] [how many] [columns] [pixels a metre]
import os, sys
two = len(sys.argv) > 2 and sys.argv[2] == '2'
os.environ['SET'] = ('START_PHASE2=%s;' % ('true' if two else 'false') + os.environ.get('SET', '')).strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
out = sys.argv[1]; step, n, cols, P = (int(sys.argv[i]) if len(sys.argv) > i else d for i, d in ((3, 6), (4, 6), (5, 3), (6, 260)))
FXN = set(re.findall(r'\{ "\w+",\s*"(\w+)",\s*\d+, \d+ \}', sec("FX")))
only = (lambda k: k not in FXN) if os.environ.get('BARE', '1') == '1' else None
start(); secs(3.0 if not two else 4.5); press('b7'); stick(1); secs(float(os.environ.get('T0', 1.5)))
L = []
for i in range(n):
    L.append(show(snap(), int(2.6 * P), int(1.9 * P), P, St()['A']['x'] - .15, 0.12, '%d' % (i * step), bg=(125, 123, 118, 255), only=only)); frames(step)
sheet(L, cols, out); print(out, L[0].size, 'speed %.2f' % (St()['vx'] or 0), errors()[:2])
