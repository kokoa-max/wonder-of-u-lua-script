# the landing after a running jump, picture by picture: how much of the trousers shows, how low he is, how far the knees are bent. land.py  (env CHIP with J, SIDE, V = joystick, HOLD = seconds before the jump)
import os
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read()); import math
SD = int(os.environ.get('SIDE', 1)); start(); secs(1.6)
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
if float(os.environ.get('V', 1)) > .7: go('b7'); secs(.2)
stick(float(os.environ.get('V', 1)) * SD); secs(float(os.environ.get('HOLD', .7))); go('b5'); a0 = CLK['f']; out = []; up = False
for k in range(110):
    if k == int(os.environ.get('OFF', 75)): stick(0)
    frame(); it = snap(); A = St()['A']; v, m = naked(it, A['x'], A['y']); out.append((k, round(v, 1), it, A['x'], A['y']))
w = sorted(out, key=lambda r: -r[1])[:6]; print('side', SD, 'v', os.environ.get('V', 1), 'off', os.environ.get('OFF', 75), '| worst', [(r[0], r[1]) for r in w], '| more than 3:', sum(1 for r in out if r[1] > 3), 'pictures | errors', errors()[:1])
if os.environ.get('AT'):
    w = [r for r in out if r[0] in [int(v) for v in os.environ['AT'].split(',')]]
if os.environ.get('SHOW'):
    L = []
    for r in sorted(w[:5], key=lambda r: r[0]):
        L.append(show(r[2], 420, 470, 350, r[3] - .05 * SD, 0.12 - r[4], '%d: %.0f' % (r[0], r[1])))
    sheet(L, 5, os.environ['SHOW'])
