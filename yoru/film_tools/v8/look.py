# the aura as it is: p8_look.py <out.png> [walk|stand] [pictures...]
import os, sys
os.environ['SET'] = ('START_PHASE2=true;' + os.environ.get('SET', '')).strip(';')
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
start(); secs(2.5); case = sys.argv[2]
if case == 'walk': stick(1); secs(1.5)
if case == 'run': G["__BTN"]["b7"] = True; frames(2); G["__BTN"]["b7"] = False; stick(1); secs(1.5)
L = []; k = 0; P = float(os.environ.get('PP', 260)); dark = os.environ.get('DARK')
for n in [int(v) for v in sys.argv[3:]]:
    while k < n: frame(); k += 1
    L.append(show(snap(), 470, 680, P, St()['A']['x'], .18, 'picture %d' % n))
sheet(L, int(os.environ.get('COLS', 4)), sys.argv[1]); print(errors()[:2])
